import '../../domain/records.dart';
import '../../domain/repositories.dart';
import 'sync_client.dart';

/// Applies `GET /sync/pull` results to the local store (§12.4).
///
/// Follow-ups are server-owned: the device only mirrors them, and never
/// reopens one it has already completed locally.
class FollowupPuller {
  const FollowupPuller({required this.store, required this.client});

  static const cursorKey = 'pull_cursor';

  final ClinicalStore store;
  final SyncClient client;

  Future<int> pull() async {
    final cursor = await store.syncState.read(cursorKey);
    final outcome = await client.pull(cursor: cursor);

    // §12.1 — a failed pull is normal. Nothing is logged as an error and the
    // cursor is left untouched, so the next attempt covers the same window.
    if (outcome is! SyncPullSucceeded) return 0;

    final followups = outcome.page.followups
        .map(_toRecord)
        .whereType<FollowupRecord>()
        .toList(growable: false);

    if (followups.isNotEmpty) await store.followups.upsertAll(followups);

    // Only advance once the page is safely written: a crash between the two
    // must re-deliver, not skip.
    final next = outcome.page.nextCursor;
    if (next != null && next.isNotEmpty && next != cursor) {
      await store.syncState.write(cursorKey, next);
    }
    return followups.length;
  }

  static FollowupRecord? _toRecord(Map<String, dynamic> json) {
    final id = json['id'] as String?;
    final patientId = json['patient_id'] as String?;
    final dueBy = DateTime.tryParse(json['due_by'] as String? ?? '');
    if (id == null || patientId == null || dueBy == null) return null;

    return FollowupRecord(
      id: id,
      patientId: patientId,
      sourceAssessmentId: json['source_assessment_id'] as String? ?? '',
      priority: json['priority'] as String? ?? 'NORMAL',
      instruction: json['instruction'] as String? ?? '',
      dueBy: dueBy.toLocal(),
      status: FollowupStatusX.fromWire(json['status']),
      completedByAssessmentId: json['completed_by_assessment_id'] as String?,
    );
  }
}
