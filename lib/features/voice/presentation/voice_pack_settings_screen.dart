import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../services/debug_model_picker.dart';
import '../../../services/model_repository.dart';
import '../../triage/presentation/providers.dart';

class VoicePackSettingsScreen extends ConsumerWidget {
  const VoicePackSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(modelRepositoryProvider);
    final state = ref.watch(modelRepositoryStateProvider).valueOrNull ?? repository.state;
    final status = _statusLabel(state.status);
    final isBusy = state.isBusy;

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
                      onPressed: isBusy
                          ? null
                          : () => repository.downloadModel(
                              IndicConformerManifest.defaultBaseUrl,
                            ),
                      icon: Icon(state.status == ModelRepositoryStatus.failed
                          ? Icons.refresh_rounded
                          : Icons.download_rounded),
                      label: Text(state.status == ModelRepositoryStatus.failed
                          ? 'Retry download'
                          : 'Download voice pack'),
                    ),
                  ),
                  // Debug-only shortcut: copy an already-downloaded pack off
                  // local storage instead of pulling 700 MB again. Compiled out
                  // of profile and release builds — `DebugModelPicker.isAvailable`
                  // is `kDebugMode`, a compile-time constant, so the tree shaker
                  // drops both this branch and the picker itself.
                  if (DebugModelPicker.isAvailable) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: isBusy ? null : () => _pickLocalPack(context, repository),
                        icon: const Icon(Icons.folder_open_rounded),
                        label: const Text('DEBUG · load pack from a folder'),
                      ),
                    ),
                  ],
                  if (state.path != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      state.path!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    TextButton.icon(
                      onPressed: isBusy ? null : repository.deleteModel,
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Remove installed pack'),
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

  /// Debug-only. The chosen folder is consumed once, by
  /// [ModelRepository.installFromDirectory], which copies and verifies it into
  /// the fixed internal path; the path itself is never stored and never reaches
  /// an inference engine.
  static Future<void> _pickLocalPack(
    BuildContext context,
    ModelRepository repository,
  ) async {
    final outcome = await DebugModelPicker.pickAndInstall(repository);
    if (!context.mounted || outcome.status == DebugPickStatus.cancelled) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(outcome.message)));
  }

  static String _statusLabel(ModelRepositoryStatus status) => switch (status) {
    ModelRepositoryStatus.notInstalled ||
    ModelRepositoryStatus.unknown => 'Not installed',
    ModelRepositoryStatus.downloading => 'Downloading',
    ModelRepositoryStatus.ready => 'Ready for offline use',
    ModelRepositoryStatus.failed => 'Download failed',
  };

  static IconData _statusIcon(ModelRepositoryStatus status) => switch (status) {
    ModelRepositoryStatus.notInstalled ||
    ModelRepositoryStatus.unknown => Icons.cloud_download_outlined,
    ModelRepositoryStatus.downloading => Icons.downloading_rounded,
    ModelRepositoryStatus.ready => Icons.check_circle_rounded,
    ModelRepositoryStatus.failed => Icons.error_outline_rounded,
  };

  static Color _statusColor(ModelRepositoryStatus status) => switch (status) {
    ModelRepositoryStatus.notInstalled ||
    ModelRepositoryStatus.unknown => AppTheme.yellow,
    ModelRepositoryStatus.downloading => AppTheme.teal,
    ModelRepositoryStatus.ready => AppTheme.green,
    ModelRepositoryStatus.failed => AppTheme.red,
  };
}
