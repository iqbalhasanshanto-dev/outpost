import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/constants/api_config.dart';
import '../../core/errors/result.dart';
import '../db/app_database.dart';
import '../repositories/case_repository.dart';

/// Outcome summary of a completed store-and-forward sync cycle.
class SyncSummary {
  /// Creates a [SyncSummary].
  const SyncSummary({
    required this.uploadedCount,
    required this.decisionsUpdatedCount,
    this.skippedDueToBackoff = false,
  });

  /// Number of pending cases uploaded and marked `synced`.
  final int uploadedCount;

  /// Number of local cases updated with clinician review decisions/notes.
  final int decisionsUpdatedCount;

  /// Whether some pending items were skipped because their backoff window is active.
  final bool skippedDueToBackoff;
}

/// Store-and-forward synchronization service between Drift SQLite and FastAPI.
///
/// Guarantees that a failed sync never deletes or corrupts local cases,
/// records retry attempts with exponential backoff, authenticates each device
/// with a persistent `X-Device-Token`, chunks large sync payloads safely below
/// backend Pydantic limits (50 cases / 100 IDs per request), and returns typed
/// [Result<SyncSummary, Failure>] outcomes.
class SyncService {
  /// Creates a [SyncService] with an injectable [Dio] client for testing.
  SyncService({
    required AppDatabase database,
    required CaseRepository caseRepository,
    Dio? dio,
    String baseUrl = ApiConfig.defaultBaseUrl,
  })  : _db = database,
        _caseRepo = caseRepository,
        _dio = dio ?? createDefaultDio(baseUrl: baseUrl);

  /// Max pending cases uploaded per `/sync` request (backend cap: 100).
  static const int maxCasesPerBatch = 50;

  /// Max synced case IDs polled per `/sync` request (backend cap: 200).
  static const int maxSyncedIdsPerBatch = 100;

  final AppDatabase _db;
  final CaseRepository _caseRepo;
  final Dio _dio;

  /// Builds a [Dio] instance configured with short timeouts per `ApiConfig`.
  static Dio createDefaultDio({
    String baseUrl = ApiConfig.defaultBaseUrl,
  }) {
    return Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        headers: const <String, String>{
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );
  }

  /// Computes exponential backoff duration for a given retry [attempts] count.
  ///
  /// Starts at 15s and caps at 300s (5 minutes).
  static Duration backoffForAttempts(int attempts) {
    if (attempts <= 0) return Duration.zero;
    final seconds = math.min(300, 15 * (1 << math.min(attempts - 1, 4)));
    return Duration(seconds: seconds);
  }

  /// Splits [items] into consecutive chunks of at most [chunkSize] elements.
  static List<List<T>> chunkList<T>(List<T> items, int chunkSize) {
    if (items.isEmpty) return const [];
    final chunks = <List<T>>[];
    for (var i = 0; i < items.length; i += chunkSize) {
      final end = math.min(i + chunkSize, items.length);
      chunks.add(items.sublist(i, end));
    }
    return chunks;
  }

  /// Uploads pending cases and pulls updated clinician decisions via `POST /sync`.
  ///
  /// When [force] is `false` (automatic background/connectivity sync), items
  /// whose exponential backoff window has not elapsed are skipped. Manual
  /// `Sync Now` passes `force: true` to retry immediately.
  Future<Result<SyncSummary, Failure>> syncPendingCases({
    bool force = false,
    DateTime? now,
  }) async {
    final currentTime = (now ?? DateTime.now()).toUtc();
    List<Case> attemptedPending = const <Case>[];

    try {
      final queueItems = await _db.syncQueueDao.getPendingItems();
      final queueById = <String, SyncQueueItem>{
        for (final item in queueItems) item.caseId: item,
      };

      final allPending = await _db.caseDao.getPendingCases();
      final eligiblePending = <Case>[];
      var skippedBackoff = false;

      for (final c in allPending) {
        final queueItem = queueById[c.id];
        if (!force && queueItem != null && queueItem.attempts > 0) {
          final elapsed = currentTime.difference(queueItem.updatedAt.toUtc());
          final requiredWait = backoffForAttempts(queueItem.attempts);
          if (elapsed < requiredWait) {
            skippedBackoff = true;
            continue;
          }
        }
        eligiblePending.add(c);
      }

      attemptedPending = eligiblePending;
      final syncedIdsToPoll = await _db.caseDao.getSyncedCaseIds();

      // Nothing to upload and nothing to poll.
      if (eligiblePending.isEmpty && syncedIdsToPoll.isEmpty) {
        return Result<SyncSummary, Failure>.success(
          SyncSummary(
            uploadedCount: 0,
            decisionsUpdatedCount: 0,
            skippedDueToBackoff: skippedBackoff,
          ),
        );
      }

      final deviceToken = await _db.getOrCreateDeviceSyncToken();
      final caseChunks = chunkList(eligiblePending, maxCasesPerBatch);
      final idChunks = chunkList(syncedIdsToPoll, maxSyncedIdsPerBatch);
      final batchCount = math.max(caseChunks.length, idChunks.length);

      var uploadedCount = 0;
      var decisionsCount = 0;

      for (var i = 0; i < batchCount; i++) {
        final casesBatch = i < caseChunks.length ? caseChunks[i] : const <Case>[];
        final idsBatch = i < idChunks.length ? idChunks[i] : const <String>[];

        final requestBody = <String, Object?>{
          'cases': casesBatch
              .map(
                (c) => <String, Object?>{
                  'id': c.id,
                  'created_at': c.createdAt.toUtc().toIso8601String(),
                  'for_whom': c.forWhom,
                  'symptoms_json': c.symptomsJson,
                  'answers_json': c.answersJson,
                  'red_flags_json': c.redFlagsJson,
                  'level': c.level,
                  'reason': c.reason,
                  'citation': c.citation,
                  'needs_review': c.needsReview,
                },
              )
              .toList(),
          'synced_case_ids': idsBatch,
        };

        final response = await _dio.post<Map<String, dynamic>>(
          ApiConfig.syncEndpoint,
          data: requestBody,
          options: Options(
            headers: <String, String>{
              'X-Device-Token': deviceToken,
            },
          ),
        );

        final data = response.data;
        if (data == null) {
          throw const FormatException('Empty response body from /sync.');
        }

        final syncedRaw =
            data['synced_ids'] as List<dynamic>? ?? const <dynamic>[];
        for (final rawId in syncedRaw) {
          if (rawId is String && rawId.isNotEmpty) {
            final markRes = await _caseRepo.markCaseSynced(rawId);
            if (markRes.isSuccess) {
              uploadedCount++;
            }
          }
        }

        final decisionsRaw =
            data['decisions'] as List<dynamic>? ?? const <dynamic>[];
        for (final rawDecision in decisionsRaw) {
          if (rawDecision is! Map<String, dynamic>) continue;
          final caseId = rawDecision['case_id'] as String?;
          final decision = rawDecision['clinician_decision'] as String?;
          final note = rawDecision['clinician_note'] as String?;
          final level = rawDecision['level'] as String?;

          if (caseId == null || decision == null) continue;
          final applyRes = await _caseRepo.applyClinicianDecision(
            caseId: caseId,
            decision: decision,
            note: note,
            level: level,
          );
          if (applyRes.isSuccess) {
            decisionsCount++;
          }
        }
      }

      return Result<SyncSummary, Failure>.success(
        SyncSummary(
          uploadedCount: uploadedCount,
          decisionsUpdatedCount: decisionsCount,
          skippedDueToBackoff: skippedBackoff,
        ),
      );
    } on DioException catch (error, stackTrace) {
      _logDebugError('Network sync failed', error, stackTrace);
      final errorText = error.message ?? 'Network connection unavailable';

      // Never delete or corrupt local cases; record failure with backoff.
      for (final c in attemptedPending) {
        await _caseRepo.recordSyncFailure(
          caseId: c.id,
          errorMessage: errorText,
        );
      }

      return Result<SyncSummary, Failure>.failure(
        NetworkFailure(
          message: 'Saved locally, will sync when online.',
          statusCode: error.response?.statusCode,
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    } on Object catch (error, stackTrace) {
      _logDebugError('Unexpected sync error', error, stackTrace);
      for (final c in attemptedPending) {
        await _caseRepo.recordSyncFailure(
          caseId: c.id,
          errorMessage: error.toString(),
        );
      }

      return Result<SyncSummary, Failure>.failure(
        UnknownFailure(
          message: 'Saved locally, will sync later.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Logs technical error details only in debug builds per `rules.md`.
  void _logDebugError(String context, Object error, StackTrace stackTrace) {
    if (kDebugMode) {
      debugPrint('[SyncService] $context: $error\n$stackTrace');
    }
  }
}
