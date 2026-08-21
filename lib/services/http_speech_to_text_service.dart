import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'asr_service.dart';

/// Development bridge to a FastAPI host running the same IndicConformer graph.
///
/// This exists so the Dart and native pipelines can be diffed against a
/// reference implementation on a workstation — same audio in, transcripts
/// compared. It is **not** a cloud fallback and must never be selected by a
/// release build; `AsrServiceFactory` enforces that.
///
/// Contract (`POST {baseUrl}/transcribe`, multipart):
///   file:     the WAV recording
///   language: primary subtag, e.g. `hi`
/// Response (JSON): `{ text, confidence, language, error?, duration_ms?,
/// model_version? }`
class HttpSpeechToTextService implements AsrService {
  HttpSpeechToTextService({
    required this.baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 30),
  }) : _client = client ?? http.Client();

  /// Origin of the dev bridge, e.g. `http://10.0.2.2:8000` from an emulator.
  final String baseUrl;

  final Duration timeout;
  final http.Client _client;

  @override
  Future<AsrResult> transcribe(String audioPath, {required String language}) async {
    final resolved = normaliseAsrLanguage(language);
    final started = DateTime.now();
    try {
      final file = File(audioPath);
      if (!await file.exists()) {
        return AsrResult.failure(error: AsrErrorCode.corruptAudio, language: resolved);
      }

      final endpoint = Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/transcribe');
      final request = http.MultipartRequest('POST', endpoint)
        ..fields['language'] = resolved
        ..files.add(await http.MultipartFile.fromPath('file', audioPath));

      final streamed = await _client.send(request).timeout(timeout);
      final response = await http.Response.fromStream(streamed);
      final elapsed = DateTime.now().difference(started).inMilliseconds;

      if (response.statusCode != 200) {
        return AsrResult.failure(
          error: AsrErrorCode.inferenceFailed,
          language: resolved,
          durationMs: elapsed,
          modelVersion: 'http-bridge',
        );
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        return AsrResult.failure(
          error: AsrErrorCode.inferenceFailed,
          language: resolved,
          durationMs: elapsed,
        );
      }
      final result = AsrResult.fromWire(decoded, requestedLanguage: resolved);
      return result.durationMs == 0 ? result.copyWith(durationMs: elapsed) : result;
    } on SocketException {
      return AsrResult.failure(error: AsrErrorCode.unavailable, language: resolved);
    } on http.ClientException {
      return AsrResult.failure(error: AsrErrorCode.unavailable, language: resolved);
    } on Object {
      // Includes TimeoutException and any malformed-payload decoding failure.
      return AsrResult.failure(error: AsrErrorCode.timeout, language: resolved);
    }
  }

  void dispose() => _client.close();
}
