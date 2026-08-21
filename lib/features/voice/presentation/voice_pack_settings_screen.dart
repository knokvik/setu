import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../triage/presentation/providers.dart';
import '../data/model_pack_manager.dart';
import '../domain/voice_models.dart';

class VoicePackSettingsScreen extends ConsumerWidget {
  const VoicePackSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final manager = ref.watch(modelPackManagerProvider);
    final state = ref.watch(modelPackStateProvider).valueOrNull ?? manager.state;
    final status = _statusLabel(state.status);
    final isBusy = state.status == ModelPackStatus.downloading;

    return Scaffold(
      appBar: AppBar(title: const Text('Voice pack')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          const Icon(Icons.record_voice_over_rounded, size: 64, color: AppTheme.teal),
          const SizedBox(height: 12),
          const Text(
            'IndicConformer Hindi',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppTheme.navy),
          ),
          const SizedBox(height: 8),
          Text(
            'The voice pack is downloaded into private app storage and is never bundled into the APK.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.35),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(_statusIcon(state.status), color: _statusColor(state.status)),
                      const SizedBox(width: 10),
                      Text(status, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  if (isBusy) ...[
                    const SizedBox(height: 14),
                    LinearProgressIndicator(value: state.progress),
                    const SizedBox(height: 8),
                    Text('${state.completedFiles}/${state.totalFiles} files'),
                  ],
                  if (state.error != null) ...[
                    const SizedBox(height: 12),
                    Text(state.error!, style: const TextStyle(color: AppTheme.red)),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: isBusy ? null : manager.install,
                      icon: Icon(state.status == ModelPackStatus.failed
                          ? Icons.refresh_rounded
                          : Icons.download_rounded),
                      label: Text(state.status == ModelPackStatus.failed ? 'Retry download' : 'Download voice pack'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: isBusy ? null : () => _chooseExternalFolder(context, manager),
                      icon: const Icon(Icons.folder_open_rounded),
                      label: const Text('Choose external model folder'),
                    ),
                  ),
                  if (state.packPath != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      state.packPath!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    TextButton.icon(
                      onPressed: isBusy ? null : manager.clearExternalPackPath,
                      icon: const Icon(Icons.clear_rounded),
                      label: const Text('Clear selected folder'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'If the pack is missing, still use manual entry. Talk and form flows never submit an ASR result directly to the triage engine.',
            style: TextStyle(color: Colors.black54, height: 1.35),
          ),
        ],
      ),
    );
  }

  static Future<void> _chooseExternalFolder(
    BuildContext context,
    ModelPackManager manager,
  ) async {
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
              ? 'Voice model is ready for offline use.'
              : 'Model folder is incomplete or invalid. Manual entry remains available.'),
        ),
      );
    } on Object catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not choose model folder: $error')),
      );
    }
  }

  static String _statusLabel(ModelPackStatus status) => switch (status) {
    ModelPackStatus.notInstalled => 'Not installed',
    ModelPackStatus.downloading => 'Downloading',
    ModelPackStatus.ready => 'Ready for offline use',
    ModelPackStatus.failed => 'Download failed',
  };

  static IconData _statusIcon(ModelPackStatus status) => switch (status) {
    ModelPackStatus.notInstalled => Icons.cloud_download_outlined,
    ModelPackStatus.downloading => Icons.downloading_rounded,
    ModelPackStatus.ready => Icons.check_circle_rounded,
    ModelPackStatus.failed => Icons.error_outline_rounded,
  };

  static Color _statusColor(ModelPackStatus status) => switch (status) {
    ModelPackStatus.notInstalled => AppTheme.yellow,
    ModelPackStatus.downloading => AppTheme.teal,
    ModelPackStatus.ready => AppTheme.green,
    ModelPackStatus.failed => AppTheme.red,
  };
}
