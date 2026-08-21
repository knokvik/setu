import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../localization/language_switcher.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/presentation/sign_in_screen.dart';
import '../../sync/presentation/sync_status_screen.dart';
import '../../triage/presentation/providers.dart';
import '../../voice/data/model_pack_manager.dart';
import '../../voice/domain/voice_models.dart';
import '../../voice/presentation/voice_pack_settings_screen.dart';

/// One worker-facing settings surface. Model files remain external; this page
/// only stores and validates their directory path.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final identity = ref.watch(workerIdentityProvider);
    final session = ref.watch(currentSessionProvider);
    final manager = ref.watch(modelPackManagerProvider);
    final voice = ref.watch(modelPackStateProvider).valueOrNull ?? manager.state;
    final pending = ref.watch(pendingSyncCountProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          const OfflineBadge(),
          const SizedBox(height: 18),
          Text(
            'Device and app settings',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          const Text(
            'Setu works offline. Voice inference is optional and never blocks manual entry.',
            style: TextStyle(color: Colors.black54, height: 1.35),
          ),
          const SizedBox(height: 18),
          _SettingsCard(
            icon: Icons.person_outline_rounded,
            title: 'Profile settings',
            subtitle: '${identity.workerName} · ${identity.workerCode}',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(height: 20),
                _InfoLine(label: 'Worker', value: identity.workerName),
                _InfoLine(label: 'Worker code', value: identity.workerCode),
                if (session?.email != null) _InfoLine(label: 'Email', value: session!.email!),
                if (session?.role != null) _InfoLine(label: 'Role', value: session!.role),
                if (session?.facilityName != null) _InfoLine(label: 'Facility', value: session!.facilityName!),
                _InfoLine(label: 'Device ID', value: identity.deviceId),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    session == null ? Icons.cloud_off_rounded : Icons.cloud_done_rounded,
                    color: session == null ? AppTheme.yellow : AppTheme.green,
                  ),
                  title: Text(session == null ? 'Not connected to server' : 'Signed in'),
                  subtitle: const Text('Optional sync account; local triage still works offline.'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SignInScreen()),
                  ),
                ),
                if (session != null)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await ref.read(authControllerProvider).signOut();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Signed out. Local triage remains available offline.')),
                          );
                        }
                      },
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Sign out'),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            icon: Icons.record_voice_over_rounded,
            title: 'Voice settings',
            subtitle: _voiceSummary(voice),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(height: 20),
                _VoiceStatusLine(state: voice),
                const SizedBox(height: 12),
                const Text(
                  'Choose a downloaded IndicConformer folder. The files stay outside the APK and are used offline.',
                  style: TextStyle(color: Colors.black54, height: 1.35),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _chooseFolder(context, manager),
                        icon: const Icon(Icons.folder_open_rounded),
                        label: const Text('Set model folder'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      tooltip: 'Open full voice settings',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const VoicePackSettingsScreen()),
                      ),
                      icon: const Icon(Icons.open_in_new_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: voice.status == ModelPackStatus.downloading ? null : manager.install,
                    icon: Icon(voice.status == ModelPackStatus.failed
                        ? Icons.refresh_rounded
                        : Icons.download_rounded),
                    label: Text(voice.status == ModelPackStatus.failed
                        ? 'Retry voice pack download'
                        : 'Download voice pack'),
                  ),
                ),
                if (voice.packPath != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    voice.packPath!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            icon: Icons.cloud_queue_rounded,
            title: 'Data & sync',
            subtitle: pending.when(
              data: (count) => count == 0 ? 'No pending records' : '$count record(s) waiting to sync',
              loading: () => 'Checking local queue…',
              error: (_, __) => 'Local queue available offline',
            ),
            child: Column(
              children: [
                const Divider(height: 20),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.lock_outline_rounded, color: AppTheme.green),
                  title: Text('Local clinical data is encrypted'),
                  subtitle: Text('Records remain on this device until sync is available.'),
                ),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SyncStatusScreen()),
                    ),
                    icon: const Icon(Icons.sync_rounded),
                    label: const Text('Open sync status'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            icon: Icons.language_rounded,
            title: 'Language',
            subtitle: 'Choose the app display language from the menu below',
            child: const Padding(
              padding: EdgeInsets.only(top: 14),
              child: Align(alignment: Alignment.centerLeft, child: LanguageSwitcher()),
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            icon: Icons.info_outline_rounded,
            title: 'About Setu',
            subtitle: 'Version ${AppConstants.appVersion}',
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Divider(height: 20),
                Text(
                  'Offline-first ASHA tele-triage support. Voice transcription creates drafts only; the Human Gate and core triage rules remain the final authority.',
                  style: TextStyle(height: 1.4),
                ),
                SizedBox(height: 12),
                DisclaimerBanner(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _voiceSummary(ModelPackState state) => switch (state.status) {
    ModelPackStatus.ready => 'Ready for offline inference',
    ModelPackStatus.downloading => 'Checking or downloading model files',
    ModelPackStatus.failed => 'Model unavailable · manual entry available',
    ModelPackStatus.notInstalled => 'Not set · manual entry available',
  };

  static Future<void> _chooseFolder(BuildContext context, ModelPackManager manager) async {
    try {
      final selected = await FilePicker.platform.getDirectoryPath(
        dialogTitle: 'Choose IndicConformer model folder',
      );
      if (selected == null || !context.mounted) return;
      final valid = await manager.setExternalPackPath(selected);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(valid
              ? 'Voice model ready for offline use.'
              : 'Model folder is incomplete. Manual entry remains available.'),
        ),
      );
    } on Object catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Folder picker unavailable: $error')),
      );
    }
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.icon, required this.title, required this.subtitle, required this.child});

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: const Color(0xFFE7F4EF),
              foregroundColor: AppTheme.teal,
              child: Icon(icon),
            ),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(subtitle),
          ),
          child,
        ],
      ),
    ),
  );
}

class _VoiceStatusLine extends StatelessWidget {
  const _VoiceStatusLine({required this.state});
  final ModelPackState state;

  @override
  Widget build(BuildContext context) {
    final (label, icon, color) = switch (state.status) {
      ModelPackStatus.ready => ('READY · offline inference available', Icons.check_circle_rounded, AppTheme.green),
      ModelPackStatus.downloading => ('DOWNLOADING · please wait', Icons.downloading_rounded, AppTheme.teal),
      ModelPackStatus.failed => ('INVALID / ERROR · manual entry available', Icons.error_outline_rounded, AppTheme.red),
      ModelPackStatus.notInstalled => ('NOT SET · manual entry available', Icons.help_outline_rounded, AppTheme.yellow),
    };
    return Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w800))),
      ],
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 92, child: Text(label, style: const TextStyle(color: Colors.black54))),
        Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600))),
      ],
    ),
  );
}
