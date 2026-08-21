import 'package:core_triage/core_triage.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../localization/language_switcher.dart';
import 'human_gate_screen.dart';
import '../domain/assessment_flow.dart';
import 'providers.dart';
import '../../../services/asr_service.dart';
import '../../../services/model_repository.dart';
import '../../voice/domain/voice_models.dart';

class VoiceRecordingScreen extends ConsumerStatefulWidget {
  const VoiceRecordingScreen({super.key});

  @override
  ConsumerState<VoiceRecordingScreen> createState() =>
      _VoiceRecordingScreenState();
}

class _VoiceRecordingScreenState extends ConsumerState<VoiceRecordingScreen> {
  bool _recording = false;
  bool _processing = false;
  String? _recordedPath;
  String _language = 'hi';
  Duration _duration = Duration.zero;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<bool> _ensurePermission() async {
    final l10n = AppLocalizations.of(context);
    final status = await ref
        .read(permissionServiceProvider)
        .requestMicrophone();
    if (status == PermissionStatus.granted) return true;
    if (!mounted) return false;
    if (status == PermissionStatus.permanentlyDenied ||
        status == PermissionStatus.restricted) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.microphonePermissionNeeded),
          content: Text(l10n.microphonePermissionDescription),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                ref.read(permissionServiceProvider).openSettings();
              },
              child: Text(l10n.openSettings),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.microphoneDenied)));
    }
    return false;
  }

  Future<void> _toggleRecording() async {
    if (_recording) {
      await ref.read(formVoiceControllerProvider).stop();
      final state = ref.read(formVoiceControllerProvider).state;
      _timer?.cancel();
      setState(() {
        _recording = false;
        _recordedPath = state.audioPath;
      });
      return;
    }
    if (!await _ensurePermission()) return;
    final formController = ref.read(formVoiceControllerProvider);
    await formController.start(language: _language);
    final formState = formController.state;
    if (formState.status == MicStatus.error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(formState.error ?? 'Microphone could not start.')),
        );
      }
      return;
    }
    setState(() {
      _recording = true;
      _duration = Duration.zero;
      _recordedPath = formState.audioPath;
    });
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => mounted
          ? setState(() => _duration += const Duration(seconds: 1))
          : null,
    );
  }

  Future<void> _cancelRecording() async {
    await ref.read(formVoiceControllerProvider).cancel();
    _timer?.cancel();
    if (mounted) {
      setState(() {
        _recording = false;
        _recordedPath = null;
        _duration = Duration.zero;
      });
    }
  }

  /// Routes a failed transcription to manual entry.
  ///
  /// One toast, then straight to the Human Gate with the form open and empty.
  /// Deliberately no silent retry: a second attempt on a device that is out of
  /// memory or missing the pack fails the same way, and the worker is left
  /// staring at a spinner during a clinical assessment. The recording is kept
  /// and the reason is recorded on the assessment for traceability.
  void _fallBackToManualEntry(String reason, {required String toast}) {
    final session = ref.read(assessmentSessionProvider.notifier);
    if (mounted) setState(() => _processing = false);
    session.send(TranscriptionFailed(reason));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(toast),
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
        ),
      );
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const HumanGateScreen()));
  }

  /// What the worker is told. Every branch ends the same way -- type it in --
  /// because that is the only action available to them; the difference is
  /// whether it is worth retrying later, and whether someone should look at the
  /// device.
  static String _toastForError(AsrErrorCode error) => switch (error) {
    AsrErrorCode.modelNotReady ||
    AsrErrorCode.unavailable =>
      'Voice model is not installed. Please type the details instead.',
    AsrErrorCode.lowMemory =>
      'Not enough free memory for voice right now. Please type the details instead.',
    AsrErrorCode.unsupportedLanguage =>
      'This language is not in the voice pack. Please type the details instead.',
    AsrErrorCode.noSpeechDetected =>
      'Could not hear any speech. Please type the details instead.',
    AsrErrorCode.tooLong =>
      'That recording was too long for the voice model. Please type the details instead.',
    AsrErrorCode.corruptAudio =>
      'The recording could not be read. Please type the details instead.',
    AsrErrorCode.timeout =>
      'Voice is taking too long. Please type the details instead.',
    AsrErrorCode.inferenceFailed =>
      'Voice could not be processed. Please type the details instead.',
  };

  Future<void> _processAndContinue() async {
    final session = ref.read(assessmentSessionProvider.notifier);

    if (ref.read(assessmentSessionProvider) is PatientSelected) {
      session.send(const BeginAssessment());
      session.send(const ChooseVoice());
    }

    if (_recordedPath == null) {
      // No audio: fall straight through to the manual path. The voice layer is
      // never on the critical path (SI-8, Phase 3 DoD).
      session.send(const TranscriptionFailed('no audio recorded'));
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const HumanGateScreen()));
      return;
    }

    setState(() => _processing = true);
    session.send(RecordingFinished(_recordedPath!));

    final transcription = ref.read(formVoiceControllerProvider).state.transcription;

    // Any engine error routes to manual entry with a specific toast. The form
    // is never blocked and the failure is never retried behind the worker's
    // back.
    final error = transcription?.error;
    if (error != null) {
      _fallBackToManualEntry(
        'asr_error:${error.wireName}',
        toast: _toastForError(error),
      );
      return;
    }
    if (transcription == null || !transcription.isUsable) {
      _fallBackToManualEntry(
        'asr_low_confidence',
        toast: 'Voice result was not clear enough. Please type the details instead.',
      );
      return;
    }
    final transcript = transcription.text;

    // Extraction is deterministic and local (§9.1). A failure to load the
    // lexicon must not block the assessment, so it degrades to no drafts --
    // the transcript still reaches the Human Gate for the worker to read.
    Map<String, SourcedValue> drafted = const {};
    try {
      final extractor = await ref.read(extractorProvider.future);
      drafted = extractor.extract(transcript).toFieldMap();
    } on Object {
      drafted = const {};
    }

    if (!mounted) return;
    setState(() => _processing = false);

    // Extracted values enter as drafts only; the human gate decides (SI-5).
    session.send(TranscriptionSucceeded(
      fields: drafted,
      transcript: transcript,
      confidence: transcription.confidence,
    ));
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const HumanGateScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.voiceNote),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: LanguageSwitcher(),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            children: [
              const ProgressHeader(current: 5, total: 6),
              const SizedBox(height: 28),
              SectionTitle(
                l10n.speakSymptoms,
                subtitle: l10n.speakSymptomsSubtitle,
              ),
              const SizedBox(height: 12),
              _ModelPackHint(state: ref.watch(modelRepositoryStateProvider).valueOrNull),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _language,
                decoration: InputDecoration(labelText: l10n.voiceLanguage),
                items: [
                  DropdownMenuItem(value: 'hi', child: Text(l10n.hindi)),
                  DropdownMenuItem(value: 'mr', child: Text(l10n.marathi)),
                ],
                onChanged: _recording
                    ? null
                    : (value) => setState(() => _language = value ?? 'hi'),
              ),
              const SizedBox(height: 20),
              StreamBuilder<double>(
                stream: ref.read(audioRecorderProvider).amplitudeStream,
                initialData: .15,
                builder: (context, snapshot) => _Waveform(
                  active: _recording,
                  amplitude: snapshot.data ?? .15,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _formatDuration(_duration),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navy,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _formStateLabel(ref.watch(formVoiceControllerProvider).state.status),
                style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 22),
              GestureDetector(
                onTap: _processing ? null : _toggleRecording,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 138,
                  height: 138,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _recording ? AppTheme.red : AppTheme.teal,
                    boxShadow: [
                      BoxShadow(
                        color: (_recording ? AppTheme.red : AppTheme.teal)
                            .withValues(alpha: .25),
                        blurRadius: 0,
                        spreadRadius: 14,
                      ),
                    ],
                  ),
                  child: Icon(
                    _recording ? Icons.stop_rounded : Icons.mic_rounded,
                    color: Colors.white,
                    size: 64,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                _recording ? l10n.tapToStop : l10n.tapToRecord,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 20),
              if (_recording)
                OutlinedButton.icon(
                  onPressed: _cancelRecording,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.cancelRecording),
                )
              else
                PrimaryAction(
                  label: _processing
                      ? l10n.processingVoice
                      : l10n.continueReview,
                  icon: _processing
                      ? Icons.hourglass_top_rounded
                      : Icons.arrow_forward_rounded,
                  onPressed: _processing ? null : _processAndContinue,
                ),
              const SizedBox(height: 12),
              if (!_recording && !_processing)
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const HumanGateScreen()),
                  ),
                  child: Text(l10n.skipVoice),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatDuration(Duration duration) =>
      '${duration.inMinutes.toString().padLeft(2, '0')}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';

  static String _formStateLabel(MicStatus status) => switch (status) {
    MicStatus.ready => 'Ready',
    MicStatus.listening => 'Listening',
    MicStatus.processing => 'Processing',
    MicStatus.error => 'Error',
    MicStatus.manualFallback => 'Manual fallback',
  };
}

class _ModelPackHint extends StatelessWidget {
  const _ModelPackHint({required this.state});

  final ModelRepositoryState? state;

  @override
  Widget build(BuildContext context) {
    final text = switch (state?.status) {
      ModelRepositoryStatus.ready => 'Voice pack ready · offline transcription',
      ModelRepositoryStatus.downloading =>
        'Voice pack downloading · manual entry remains available',
      ModelRepositoryStatus.failed =>
        'Voice pack error · use manual entry or retry in settings',
      _ => 'Voice pack not installed · manual entry remains available',
    };
    return Text(text, style: const TextStyle(color: Colors.black54));
  }
}

class _Waveform extends StatelessWidget {
  const _Waveform({required this.active, required this.amplitude});
  final bool active;
  final double amplitude;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 70,
    width: double.infinity,
    child: CustomPaint(
      painter: _WaveformPainter(active: active, amplitude: amplitude),
    ),
  );
}

class _WaveformPainter extends CustomPainter {
  const _WaveformPainter({required this.active, required this.amplitude});
  final bool active;
  final double amplitude;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = active ? AppTheme.teal : Colors.black26
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4;
    final center = size.height / 2;
    for (var i = 0; i < 32; i++) {
      final x = (i + .5) * size.width / 32;
      final factor = active ? ((i % 5) + 1) / 5 : .35;
      final height = 8 + size.height * .42 * factor * amplitude;
      canvas.drawLine(
        Offset(x, center - height / 2),
        Offset(x, center + height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) =>
      oldDelegate.active != active || oldDelegate.amplitude != amplitude;
}
