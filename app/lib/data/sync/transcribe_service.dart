import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/constants/api_config.dart';
import '../../core/constants/triage_enums.dart';
import '../../core/errors/result.dart';

/// Response returned by FastAPI `POST /transcribe` for audio symptom intake.
class TranscriptionOutcome {
  /// Creates a [TranscriptionOutcome].
  const TranscriptionOutcome({
    required this.transcript,
    required this.language,
    required this.matchedSymptoms,
    required this.usedWhisper,
  });

  /// Spoken transcript returned by Whisper or fallback.
  final String transcript;

  /// Language code (`bn` or `en`).
  final String language;

  /// Symptom IDs extracted by the backend keyword mapper.
  final Set<String> matchedSymptoms;

  /// Whether OpenAI Whisper API produced the transcript.
  final bool usedWhisper;
}

/// Client service calling `POST /transcribe` for optional online Whisper
/// audio-to-symptom transcription when audio bytes are available.
class TranscribeService {
  /// Creates a [TranscribeService] with an injectable [Dio] client.
  TranscribeService({
    Dio? dio,
    String baseUrl = ApiConfig.defaultBaseUrl,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl,
                connectTimeout: ApiConfig.connectTimeout,
                receiveTimeout: ApiConfig.aiReceiveTimeout,
              ),
            );

  final Dio _dio;

  /// Uploads [audioBytes] to `POST /transcribe` and returns extracted symptoms.
  Future<Result<TranscriptionOutcome, Failure>> transcribeAudio({
    required List<int> audioBytes,
    required AppLanguage language,
    String filename = 'intake.wav',
  }) async {
    if (audioBytes.isEmpty) {
      return const Result<TranscriptionOutcome, Failure>.failure(
        ValidationFailure(
          message: 'Audio payload cannot be empty.',
          field: 'audioBytes',
        ),
      );
    }

    try {
      final formData = FormData.fromMap(<String, Object?>{
        'file': MultipartFile.fromBytes(audioBytes, filename: filename),
        'language': language.code,
      });

      final response = await _dio.post<Map<String, dynamic>>(
        ApiConfig.transcribeEndpoint,
        data: formData,
      );
      final data = response.data;
      if (data == null) {
        return const Result<TranscriptionOutcome, Failure>.failure(
          NetworkFailure(message: 'Empty response from /transcribe.'),
        );
      }

      final symptomsRaw =
          data['matched_symptoms'] as List<dynamic>? ?? const <dynamic>[];
      return Result<TranscriptionOutcome, Failure>.success(
        TranscriptionOutcome(
          transcript: (data['transcript'] as String?) ?? '',
          language: (data['language'] as String?) ?? language.code,
          matchedSymptoms: symptomsRaw.whereType<String>().toSet(),
          usedWhisper: data['used_whisper'] as bool? ?? false,
        ),
      );
    } on DioException catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('[TranscribeService] /transcribe failed: ${error.message}');
      }
      return Result<TranscriptionOutcome, Failure>.failure(
        NetworkFailure(
          message: 'Online transcription unavailable.',
          statusCode: error.response?.statusCode,
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    } on Object catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('[TranscribeService] Unexpected error: $error\n$stackTrace');
      }
      return Result<TranscriptionOutcome, Failure>.failure(
        UnknownFailure(
          message: 'Could not transcribe audio.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}
