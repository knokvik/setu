import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import 'human_gate_screen.dart';
import 'providers.dart';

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
    final status = await ref
        .read(permissionServiceProvider)
        .requestMicrophone();
    if (status.isGranted) return true;
    if (!mounted) return false;
    if (status.isPermanentlyDenied || status.isRestricted) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Microphone permission needed'),
          content: const Text(
            'Please allow microphone access in Settings to record a voice note.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                ref.read(permissionServiceProvider).openSettings();
              },
              child: const Text('Open settings'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Microphone permission was not granted.')),
      );
    }
    return false;
  }

  Future<void> _toggleRecording() async {
    if (_recording) {
      final path = await ref.read(audioRecorderProvider).stop();
      _timer?.cancel();
      setState(() {
        _recording = false;
        _recordedPath = path;
      });
      return;
    }
    if (!await _ensurePermission()) return;
    final path = await ref.read(audioRecorderProvider).start();
    setState(() {
      _recording = true;
      _duration = Duration.zero;
      _recordedPath = path;
    });
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => mounted
          ? setState(() => _duration += const Duration(seconds: 1))
          : null,
    );
  }

  Future<void> _cancelRecording() async {
    await ref.read(audioRecorderProvider).cancel();
    _timer?.cancel();
    if (mounted) {
      setState(() {
        _recording = false;
        _recordedPath = null;
        _duration = Duration.zero;
      });
    }
  }

  Future<void> _processAndContinue() async {
    if (_recordedPath == null) {
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const HumanGateScreen()));
      return;
    }
    setState(() => _processing = true);
    final transcript = await ref
        .read(speechToTextProvider)
        .transcribe(_recordedPath!, language: _language);
    ref
        .read(draftProvider.notifier)
        .setAudio(path: _recordedPath, transcript: transcript);
    if (mounted) {
      setState(() => _processing = false);
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const HumanGateScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Voice note / आवाज नोंद')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            children: [
              const ProgressHeader(current: 5, total: 6),
              const SizedBox(height: 28),
              const SectionTitle(
                'Speak the symptoms',
                subtitle: 'लक्षणे हिंदी किंवा मराठीत बोला',
              ),
              const SizedBox(height: 12),
              const Text(
                'This starter uses mock transcription. The saved WAV file is ready for an offline ONNX model.',
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _language,
                decoration: const InputDecoration(
                  labelText: 'Voice language / आवाज भाषा',
                ),
                items: const [
                  DropdownMenuItem(value: 'hi', child: Text('Hindi / हिंदी')),
                  DropdownMenuItem(value: 'mr', child: Text('Marathi / मराठी')),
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
                _recording
                    ? 'Tap to stop / थांबवा'
                    : 'Tap to record / रेकॉर्ड करा',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 20),
              if (_recording)
                OutlinedButton.icon(
                  onPressed: _cancelRecording,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Cancel recording / रद्द करा'),
                )
              else
                PrimaryAction(
                  label: _processing
                      ? 'Processing voice…'
                      : 'Continue to review / तपासा',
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
                  child: const Text('Skip voice note / आवाज वगळा'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatDuration(Duration duration) =>
      '${duration.inMinutes.toString().padLeft(2, '0')}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';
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
