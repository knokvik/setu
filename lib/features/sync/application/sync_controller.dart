import 'dart:async';

import '../../triage/data/sync/followup_puller.dart';
import '../../triage/data/sync/outbox_drain.dart';
import '../../triage/domain/records.dart';
import '../../triage/domain/repositories.dart';

/// What the §12.6 chip is showing right now.
sealed class SyncStatus {
  const SyncStatus();
}

/// Offline is a normal state, not an error (§12.1).
class SyncIdle extends SyncStatus {
  const SyncIdle({required this.pending, this.lastSuccessAt, this.needsAttention = 0});
  final int pending;
  final DateTime? lastSuccessAt;
  final int needsAttention;

  bool get allSynced => pending == 0 && needsAttention == 0;
}

class SyncRunning extends SyncStatus {
  const SyncRunning({required this.done, required this.total});
  final int done;
  final int total;
}

/// Drives sync. Nothing here blocks the assessment flow (§12.6) and nothing
/// surfaces a transport failure as an error dialog (§12.1).
class SyncController {
  SyncController({
    required this.store,
    required this.drainFactory,
    this.pullerFactory,
    Stream<bool>? connectivity,
    this.heartbeat = const Duration(minutes: 15),
  }) {
    _status = SyncIdle(pending: 0);
    if (connectivity != null) {
      // §12.2 — connectivity-triggered foreground drain is the primary path.
      _connectivitySubscription = connectivity.listen((online) {
        if (online) unawaited(sync());
      });
    }
    _timer = Timer.periodic(heartbeat, (_) => unawaited(sync()));
  }

  final ClinicalStore store;
  final OutboxDrain Function() drainFactory;

  /// Optional: absent when no server is configured.
  final FollowupPuller Function()? pullerFactory;
  /// Fallback for devices whose connectivity events are unreliable.
  final Duration heartbeat;

  StreamSubscription<bool>? _connectivitySubscription;
  Timer? _timer;
  bool _running = false;

  final _statusController = StreamController<SyncStatus>.broadcast();
  late SyncStatus _status;

  SyncStatus get status => _status;
  Stream<SyncStatus> get statusStream => _statusController.stream;

  /// Runs one drain pass. Safe to call concurrently: overlapping calls collapse
  /// into the one already in flight.
  Future<DrainReport> sync() async {
    if (_running) return const DrainReport();
    _running = true;

    try {
      final due = await store.outbox.due(DateTime.now());
      if (due.isEmpty) {
        // Nothing to push, but the doctor may have sent something down.
        await _pull();
        await _emitIdle();
        return const DrainReport();
      }

      _emit(SyncRunning(done: 0, total: due.length));
      final report = await drainFactory().drain();
      // Push first: the case reaching the doctor matters more than the device
      // learning about a follow-up.
      await _pull();
      await _emitIdle();
      return report;
    } finally {
      _running = false;
    }
  }

  /// The manual "Retry now" from §12.6. Clears the backoff so a worker who
  /// knows they have signal does not have to wait out a 6-hour timer.
  Future<DrainReport> retryNow() async {
    final now = DateTime.now();
    for (final entry in await store.outbox.watchAll().first) {
      if (entry.state != OutboxState.pending) continue;
      if (!entry.nextAttemptAt.isAfter(now)) continue;
      await store.outbox.markFailed(
        id: entry.id,
        error: entry.lastError ?? 'manual retry',
        nextAttemptAt: now,
      );
    }
    return sync();
  }

  /// §12.4 — pull failures are silent by design. The device simply tries again
  /// on the next pass with the same cursor.
  Future<void> _pull() async {
    final puller = pullerFactory?.call();
    if (puller == null) return;
    try {
      await puller.pull();
    } on Object {
      // Never surfaced: a failed pull is not something a health worker can act
      // on, and it must not interrupt the assessment flow (§12.1).
    }
  }

  Future<void> _emitIdle() async {
    final pending = await store.assessments.watchPendingCount().first;
    final attention = (await store.outbox.watchNeedsAttention().first).length;
    final lastSuccess = await store.syncState.lastSuccessAt();
    _emit(SyncIdle(pending: pending, lastSuccessAt: lastSuccess, needsAttention: attention));
  }

  void _emit(SyncStatus status) {
    _status = status;
    if (!_statusController.isClosed) _statusController.add(status);
  }

  void dispose() {
    _timer?.cancel();
    unawaited(_connectivitySubscription?.cancel());
    unawaited(_statusController.close());
  }
}
