import 'dart:convert';

import 'package:core_triage/core_triage.dart';

import '../../domain/records.dart';
import '../../domain/repositories.dart';
import 'sync_backoff.dart';
import 'sync_client.dart';

/// Result of one drain pass, for the sync-status UI (§12.6).
class DrainReport {
  const DrainReport({
    this.sent = 0,
    this.failedPermanent = 0,
    this.retryScheduled = 0,
    this.unreachable = false,
  });

  final int sent;
  final int failedPermanent;
  final int retryScheduled;
  final bool unreachable;

  bool get didAnything => sent > 0 || failedPermanent > 0 || retryScheduled > 0;
}

/// §12.2 outbox drain.
///
/// Everything about this is designed around transport failure being *normal*:
/// nothing here surfaces an error dialog, nothing is dropped, and a row that
/// can never succeed ends up on a visible "Needs attention" list rather than
/// disappearing (§12.4).
class OutboxDrain {
  OutboxDrain({
    required this.store,
    required this.client,
    required this.deviceId,
    this.backoff = const SyncBackoff(),
    this.batchSize = 25,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ClinicalStore store;
  final SyncClient client;
  final String deviceId;
  final SyncBackoff backoff;
  final int batchSize;
  final DateTime Function() _clock;

  Future<DrainReport> drain() async {
    final now = _clock();
    final due = await store.outbox.due(now);
    if (due.isEmpty) return const DrainReport();

    final batch = due.take(batchSize).toList(growable: false);
    for (final entry in batch) {
      await store.outbox.markInFlight(entry.id);
    }

    final outcome = await client.pushBatch(
      deviceId: deviceId,
      items: batch.map(_toItem).toList(growable: false),
    );

    return switch (outcome) {
      SyncBatchAccepted(:final results) => await _applyResults(batch, results),
      // A whole-batch rejection is the client's fault and will not fix itself.
      SyncBatchRejected(:final code, :final detail) => await _failAll(batch, '$code: $detail'),
      SyncBatchUnreachable(:final reason) => await _rescheduleAll(batch, reason),
      // Not signed in, or the refresh window lapsed. Nothing is wrong with the
      // records, so they wait rather than failing.
      SyncBatchUnauthenticated() => await _rescheduleAll(batch, 'waiting for sign-in'),
    };
  }

  Future<DrainReport> _applyResults(List<OutboxEntry> batch, List<SyncItemResult> results) async {
    final byId = {for (final result in results) result.id: result};
    var sent = 0;
    var failed = 0;
    var retried = 0;

    for (final entry in batch) {
      final result = byId[entry.id];

      if (result == null) {
        // The server said nothing about this row. Treat silence as retryable
        // rather than assuming success.
        await _reschedule(entry, 'no result returned for this item');
        retried++;
        continue;
      }
      if (result.accepted) {
        // A duplicate is a success: §12.3 exists so retry-after-timeout is safe.
        await store.outbox.markSent(entry.id);
        sent++;
        continue;
      }
      if (!result.retryable) {
        await store.outbox.markFailedPermanent(
          id: entry.id,
          error: '${result.errorCode}: ${result.errorDetail}',
        );
        failed++;
        continue;
      }
      await _reschedule(entry, '${result.errorCode}: ${result.errorDetail}');
      retried++;
    }

    return DrainReport(sent: sent, failedPermanent: failed, retryScheduled: retried);
  }

  Future<DrainReport> _failAll(List<OutboxEntry> batch, String error) async {
    for (final entry in batch) {
      await store.outbox.markFailedPermanent(id: entry.id, error: error);
    }
    return DrainReport(failedPermanent: batch.length);
  }

  Future<DrainReport> _rescheduleAll(List<OutboxEntry> batch, String reason) async {
    for (final entry in batch) {
      await _reschedule(entry, reason);
    }
    return DrainReport(retryScheduled: batch.length, unreachable: true);
  }

  Future<void> _reschedule(OutboxEntry entry, String error) => store.outbox.markFailed(
    id: entry.id,
    error: error,
    nextAttemptAt: backoff.nextAttemptAt(entry.attemptCount, _clock()),
  );

  JsonMap _toItem(OutboxEntry entry) {
    final payload = jsonDecode(entry.payloadJson);
    return switch (entry.entityType) {
      OutboxEntityType.assessment => {
        'type': 'ASSESSMENT',
        'id': entry.entityId,
        ...(payload as Map).cast<String, dynamic>().map(
          (key, value) => MapEntry(key == 'assessment' ? 'payload' : key, value),
        ),
      },
      OutboxEntityType.patient => {
        'type': 'PATIENT',
        'id': entry.entityId,
        'payload': payload,
      },
      OutboxEntityType.followupAck => {
        'type': 'FOLLOWUP_ACK',
        'id': entry.id,
        ...(payload as Map).cast<String, dynamic>(),
      },
    };
  }
}
