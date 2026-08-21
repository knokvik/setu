import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/theme/app_theme.dart';
import '../../triage/data/services/permission_service.dart';
import '../../triage/presentation/providers.dart';
import '../domain/voice_models.dart';

/// Optional short-answer mic for a form field. It only fills the field text;
/// the existing field validation and Human Gate remain authoritative.
class FormMicButton extends ConsumerWidget {
  const FormMicButton({required this.language, required this.onTranscript, super.key});

  final String language;
  final ValueChanged<String> onTranscript;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(formVoiceControllerProvider);
    final state = controller.state;
    final listening = state.status == MicStatus.listening;
    final processing = state.status == MicStatus.processing;
    return OutlinedButton.icon(
      onPressed: processing
          ? null
          : () async {
              if (listening) {
                await controller.stop();
                final result = controller.state.transcription;
                if (result?.isUsable == true) onTranscript(result!.text);
                return;
              }
              final permission = await PermissionService().requestMicrophone();
              if (permission != PermissionStatus.granted) return;
              await controller.start(language: language);
            },
      icon: Icon(listening ? Icons.stop_rounded : Icons.mic_none_rounded),
      label: Text(
        processing
            ? 'Processing voice…'
            : listening
                ? 'Stop and use answer'
                : 'Answer by voice',
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: listening ? AppTheme.red : AppTheme.teal,
        minimumSize: const Size.fromHeight(52),
      ),
    );
  }
}
