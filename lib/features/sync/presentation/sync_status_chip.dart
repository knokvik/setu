import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../application/sync_controller.dart';
import 'sync_providers.dart';
import 'sync_status_screen.dart';

/// §6.4 / §12.6 — always visible, never an error state.
///
/// Offline is the normal condition in the field, so this reads as a count of
/// work waiting rather than a warning. Tapping opens the per-item list.
class SyncStatusChip extends ConsumerWidget {
  const SyncStatusChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(syncStatusProvider).valueOrNull ?? const SyncIdle(pending: 0);

    final (label, icon, colour) = switch (status) {
      SyncRunning(:final done, :final total) => (
        l10n.syncRunning(done, total),
        Icons.sync_rounded,
        AppTheme.teal,
      ),
      SyncIdle(needsAttention: final attention) when attention > 0 => (
        l10n.syncNeedsAttention(attention),
        Icons.error_outline_rounded,
        AppTheme.yellow,
      ),
      SyncIdle(pending: final pending) when pending > 0 => (
        '${l10n.offline} · ${l10n.pendingToSync(pending)}',
        Icons.cloud_off_rounded,
        AppTheme.green,
      ),
      SyncIdle() => (l10n.syncAllSynced, Icons.cloud_done_rounded, AppTheme.green),
    };

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const SyncStatusScreen()),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: colour.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon + text, never colour alone (§6.4).
            Icon(icon, size: 16, color: colour),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: colour, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
