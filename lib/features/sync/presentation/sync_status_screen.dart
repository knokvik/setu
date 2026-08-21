import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../triage/domain/records.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/presentation/sign_in_screen.dart';
import '../../triage/presentation/providers.dart';
import 'sync_providers.dart';

/// §12.6 — per-item state, the last error in plain language, and a manual
/// retry. No blocking spinner anywhere.
class SyncStatusScreen extends ConsumerWidget {
  const SyncStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final entries = ref.watch(outboxEntriesProvider);
    final controller = ref.watch(syncControllerProvider);
    final session = ref.watch(currentSessionProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncStatusTitle)),
      body: SafeArea(
        child: entries.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('$error')),
          data: (items) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              // Connecting to a server is optional; the queue simply waits
              // until the device is signed in (SI-8).
              Card(
                child: ListTile(
                  leading: Icon(
                    session == null ? Icons.cloud_off_rounded : Icons.verified_user_rounded,
                    color: session == null ? AppTheme.yellow : AppTheme.green,
                  ),
                  title: Text(session == null
                      ? l10n.notConnected
                      : l10n.signedInAs(session.workerCode ?? session.workerId)),
                  trailing: const Icon(Icons.arrow_forward_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SignInScreen()),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (controller != null)
                PrimaryAction(
                  label: l10n.syncRetryNow,
                  icon: Icons.refresh_rounded,
                  onPressed: () => controller.retryNow(),
                ),
              const SizedBox(height: 16),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Text(l10n.syncQueueEmpty, textAlign: TextAlign.center),
                ),
              ...items.map((entry) => _OutboxTile(entry: entry)),
              const SizedBox(height: 16),
              const DisclaimerBanner(),
            ],
          ),
        ),
      ),
    );
  }
}

class _OutboxTile extends StatelessWidget {
  const _OutboxTile({required this.entry});

  final OutboxEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final (label, icon, colour) = switch (entry.state) {
      OutboxState.pending => (l10n.syncItemPending, Icons.schedule_rounded, AppTheme.teal),
      OutboxState.inFlight => (l10n.syncItemInFlight, Icons.upload_rounded, AppTheme.teal),
      OutboxState.sent => (l10n.syncItemSent, Icons.check_circle_outline_rounded, AppTheme.green),
      OutboxState.failedPermanent => (
        l10n.syncItemFailed,
        Icons.error_outline_rounded,
        AppTheme.red,
      ),
    };

    return Card(
      child: ListTile(
        leading: Icon(icon, color: colour),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${entry.entityType.wireName} · ${entry.entityId}'),
            if (entry.attemptCount > 0) Text(l10n.syncAttempts(entry.attemptCount)),
            // Plain language, not a stack trace (§12.6).
            if (entry.lastError != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  entry.lastError!,
                  style: const TextStyle(color: Colors.black54),
                ),
              ),
          ],
        ),
        isThreeLine: entry.lastError != null,
      ),
    );
  }
}
