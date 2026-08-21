import 'dart:async';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class AudioRecorderService {
  AudioRecorderService({AudioRecorder? recorder}) : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;
  StreamSubscription<Amplitude>? _amplitudeSubscription;
  final _amplitudeController = StreamController<double>.broadcast();

  Stream<double> get amplitudeStream => _amplitudeController.stream;

  Future<String> start() async {
    final directory = await getTemporaryDirectory();
    final filePath = path.join(directory.path, 'setu_${DateTime.now().millisecondsSinceEpoch}.wav');
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.wav, sampleRate: 16000, numChannels: 1),
      path: filePath,
    );
    await _amplitudeSubscription?.cancel();
    _amplitudeSubscription = _recorder.onAmplitudeChanged(const Duration(milliseconds: 120)).listen((amplitude) {
      final normalized = ((amplitude.current + 60) / 60).clamp(0.05, 1.0);
      _amplitudeController.add(normalized);
    });
    return filePath;
  }

  Future<String?> stop() async {
    await _amplitudeSubscription?.cancel();
    _amplitudeSubscription = null;
    return _recorder.stop();
  }

  Future<void> cancel() async {
    await _amplitudeSubscription?.cancel();
    _amplitudeSubscription = null;
    await _recorder.cancel();
  }

  Future<bool> isRecording() => _recorder.isRecording();

  Future<void> dispose() async {
    await _amplitudeSubscription?.cancel();
    await _amplitudeController.close();
    await _recorder.dispose();
  }
}
