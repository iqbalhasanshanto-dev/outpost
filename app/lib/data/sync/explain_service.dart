import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/constants/api_config.dart';
import '../../core/constants/triage_enums.dart';
import '../../core/errors/result.dart';

/// Retrieval-constrained WHO explanation returned by FastAPI `POST /explain`.
class AiExplanation {
  /// Creates an [AiExplanation].
  const AiExplanation({
    required this.triageLevel,
    required this.explanation,
    required this.citations,
    required this.usedLlm,
    required this.escalated,
  });

  /// Server-verified urgency level (must never downgrade local Emergency).
  final TriageLevel triageLevel;

  /// Plain-language explanation grounded strictly in retrieved WHO passages.
  final String explanation;

  /// List of WHO source/section citations returned by FAISS RAG.
  final List<({String id, String source, String section})> citations;

  /// Whether an external LLM rewrote the retrieved text (vs deterministic fallback).
  final bool usedLlm;

  /// Whether empty retrieval triggered a safety escalation notice.
  final bool escalated;
}

/// Service calling `POST /explain` when online to enrich triage results with
/// a retrieval-constrained plain-language WHO explanation.
class ExplainService {
  /// Creates an [ExplainService] with an optional injectable [Dio] client.
  ExplainService({
    Dio? dio,
    String baseUrl = ApiConfig.defaultBaseUrl,
    this.deviceTokenProvider,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl,
                connectTimeout: ApiConfig.connectTimeout,
                receiveTimeout: ApiConfig.aiReceiveTimeout,
                headers: const <String, String>{
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            );

  final Dio _dio;
  final Future<String> Function()? deviceTokenProvider;

  /// Requests a grounded plain-language explanation from `POST /explain`.
  ///
  /// Never throws; returns [NetworkFailure] if offline or unreachable so the
  /// UI continues displaying the deterministic offline result seamlessly.
  Future<Result<AiExplanation, Failure>> fetchExplanation({
    required ForWhom forWhom,
    required Set<String> symptoms,
    required Set<String> redFlags,
    required TriageLevel localLevel,
    required AppLanguage language,
  }) async {
    try {
      final tokenProvider = deviceTokenProvider;
      final token = tokenProvider != null ? await tokenProvider() : null;
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConfig.explainEndpoint,
        options: token != null && token.isNotEmpty
            ? Options(headers: <String, String>{'X-Device-Token': token})
            : null,
        data: <String, Object?>{
          'for_whom': forWhom.name,
          'symptoms': symptoms.toList(),
          'red_flags': redFlags.toList(),
          'triage_level': localLevel.name,
          'language': language.code,
        },
      );

      final data = response.data;
      if (data == null) {
        return const Result<AiExplanation, Failure>.failure(
          NetworkFailure(message: 'Empty response from /explain.'),
        );
      }

      final rawExplanation = (data['explanation'] as String?)?.trim() ?? '';
      if (rawExplanation.isEmpty) {
        return const Result<AiExplanation, Failure>.failure(
          NetworkFailure(message: 'Empty explanation returned by /explain.'),
        );
      }

      final rawCitations =
          data['citations'] as List<dynamic>? ?? const <dynamic>[];
      final citations = <({String id, String source, String section})>[];
      for (final item in rawCitations) {
        if (item is Map<String, dynamic>) {
          citations.add((
            id: (item['id'] as String?) ?? '',
            source: (item['source'] as String?) ?? '',
            section: (item['section'] as String?) ?? '',
          ));
        }
      }

      // Enforce client-side safety invariant: never downgrade local Emergency.
      final returnedLevel = TriageLevel.fromStorage(
        data['triage_level'] as String?,
      );
      final safeLevel = localLevel == TriageLevel.emergency
          ? TriageLevel.emergency
          : returnedLevel;

      return Result<AiExplanation, Failure>.success(
        AiExplanation(
          triageLevel: safeLevel,
          explanation: rawExplanation,
          citations: citations,
          usedLlm: data['used_llm'] as bool? ?? false,
          escalated: data['escalated'] as bool? ?? false,
        ),
      );
    } on DioException catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('[ExplainService] /explain skipped: ${error.message}');
      }
      return Result<AiExplanation, Failure>.failure(
        NetworkFailure(
          message: 'Online explanation unavailable.',
          statusCode: error.response?.statusCode,
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    } on Object catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('[ExplainService] Unexpected error: $error\n$stackTrace');
      }
      return Result<AiExplanation, Failure>.failure(
        UnknownFailure(
          message: 'Could not load online explanation.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}
