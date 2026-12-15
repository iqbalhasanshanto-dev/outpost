import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:outpost/core/constants/triage_enums.dart';
import 'package:outpost/core/errors/result.dart';
import 'package:outpost/data/db/app_database.dart';
import 'package:outpost/data/repositories/case_repository.dart';
import 'package:outpost/data/sync/sync_service.dart';
import 'package:outpost/domain/entities/triage_models.dart';

/// Minimal mock [HttpClientAdapter] for testing [SyncService] with [Dio].
class _MockHttpClientAdapter implements HttpClientAdapter {
  _MockHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('SyncService with mocked Dio', () {
    late AppDatabase db;
    late CaseRepository caseRepo;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      caseRepo = CaseRepository(database: db);
    });

    tearDown(() async {
      await db.close();
    });

    Future<Case> createPendingCase() async {
      final res = await caseRepo.saveCase(
        forWhom: ForWhom.child,
        symptoms: const <String>['fever', 'cough'],
        answers: const FollowUpAnswers(
          duration: SymptomDuration.threePlusDays,
          severity: SymptomSeverity.moderate,
        ),
        redFlags: const <String>[],
        triageResult: const TriageResult(
          level: TriageLevel.seeClinicianToday,
          reasonBn: 'শিশুর দীর্ঘস্থায়ী জ্বর ও কাশি।',
          reasonEn: 'Persistent fever and cough in child.',
          guidelineSource: 'WHO IMCI Chart Booklet',
          sectionCitation: 'Cough or Difficult Breathing',
          needsClinicianReview: true,
        ),
        isBangla: false,
      );
      return res.valueOrNull!;
    }

    test('uploads pending cases, marks synced, and applies clinician override',
        () async {
      final saved = await createPendingCase();
      expect(await db.syncQueueDao.pendingCount(), 1);

      final dio = SyncService.createDefaultDio(baseUrl: 'http://localhost:8000');
      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        expect(options.path, '/sync');
        final body = options.data as Map<String, dynamic>;
        final casesList = body['cases'] as List<dynamic>;
        expect(casesList.length, 1);

        final responsePayload = jsonEncode(<String, Object?>{
          'synced_ids': <String>[saved.id],
          'decisions': <Map<String, Object?>>[
            <String, Object?>{
              'case_id': saved.id,
              'level': 'emergency',
              'clinician_decision': 'overridden',
              'clinician_note': 'Escalate immediately for pediatric assessment.',
            },
          ],
        });
        return ResponseBody.fromString(
          responsePayload,
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>[Headers.jsonContentType],
          },
        );
      });

      final service = SyncService(
        database: db,
        caseRepository: caseRepo,
        dio: dio,
      );

      final syncRes = await service.syncPendingCases(force: true);
      expect(syncRes.isSuccess, isTrue);
      expect(syncRes.valueOrNull!.uploadedCount, 1);
      expect(syncRes.valueOrNull!.decisionsUpdatedCount, 1);
      expect(await db.syncQueueDao.pendingCount(), 0);

      final updated = await db.caseDao.getCaseById(saved.id);
      expect(updated, isNotNull);
      expect(updated!.syncStatus, SyncStatus.synced.key);
      expect(updated.level, TriageLevel.emergency.name);
      expect(updated.clinicianDecision, 'overridden');
      expect(
        updated.clinicianNote,
        'Escalate immediately for pediatric assessment.',
      );
      expect(updated.needsReview, isFalse);
    });

    test('network failure preserves local case and increments attempts',
        () async {
      final saved = await createPendingCase();

      final dio = SyncService.createDefaultDio(baseUrl: 'http://localhost:8000');
      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'No internet connection',
        );
      });

      final service = SyncService(
        database: db,
        caseRepository: caseRepo,
        dio: dio,
      );

      final syncRes = await service.syncPendingCases(force: true);
      expect(syncRes.isFailure, isTrue);
      expect(syncRes.failureOrNull, isA<NetworkFailure>());

      // Local case must still exist and remain untouched in content
      final localCase = await db.caseDao.getCaseById(saved.id);
      expect(localCase, isNotNull);
      expect(localCase!.reason, saved.reason);
      expect(localCase.syncStatus, SyncStatus.failed.key);

      final queueItems = await db.syncQueueDao.getPendingItems();
      expect(queueItems.length, 1);
      expect(queueItems.first.attempts, 1);
      expect(queueItems.first.lastError, isNotNull);
    });

    test('backoff skips automatic retry until window passes, force retries immediately',
        () async {
      final saved = await createPendingCase();
      var callCount = 0;

      final dio = SyncService.createDefaultDio(baseUrl: 'http://localhost:8000');
      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        callCount++;
        if (callCount == 1) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'Offline',
          );
        }
        return ResponseBody.fromString(
          jsonEncode(<String, Object?>{
            'synced_ids': <String>[saved.id],
            'decisions': <Object>[],
          }),
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>[Headers.jsonContentType],
          },
        );
      });

      final service = SyncService(
        database: db,
        caseRepository: caseRepo,
        dio: dio,
      );

      // Attempt 1 fails -> attempts = 1 (15s backoff)
      final first = await service.syncPendingCases(force: false);
      expect(first.isFailure, isTrue);
      expect(callCount, 1);

      // Immediate automatic retry (within 15s) should skip due to backoff
      final skipped = await service.syncPendingCases(
        force: false,
        now: DateTime.now().toUtc().add(const Duration(seconds: 5)),
      );
      expect(skipped.isSuccess, isTrue);
      expect(skipped.valueOrNull!.skippedDueToBackoff, isTrue);
      expect(skipped.valueOrNull!.uploadedCount, 0);
      expect(callCount, 1);

      // Manual Sync Now (force: true) bypasses backoff and succeeds
      final forced = await service.syncPendingCases(force: true);
      expect(forced.isSuccess, isTrue);
      expect(forced.valueOrNull!.uploadedCount, 1);
      expect(callCount, 2);
    });

    test('sends X-Device-Token and chunks 250 synced case IDs across 3 /sync requests',
        () async {
      for (var i = 0; i < 250; i++) {
        final saved = await createPendingCase();
        await db.caseDao.updateSyncStatus(saved.id, SyncStatus.synced);
        await db.syncQueueDao.removeItem(saved.id);
      }

      final requestIdCounts = <int>[];
      final seenTokens = <String>{};

      final dio = SyncService.createDefaultDio(baseUrl: 'http://localhost:8000');
      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        final token = options.headers['X-Device-Token'] as String?;
        expect(token, isNotNull);
        expect(token!.length, greaterThanOrEqualTo(32));
        seenTokens.add(token);

        final body = options.data as Map<String, dynamic>;
        final syncedIds = (body['synced_case_ids'] as List<dynamic>).cast<String>();
        expect(syncedIds.length, lessThanOrEqualTo(100));
        requestIdCounts.add(syncedIds.length);

        return ResponseBody.fromString(
          jsonEncode(<String, Object?>{
            'synced_ids': <String>[],
            'decisions': <Object>[],
          }),
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>[Headers.jsonContentType],
          },
        );
      });

      final service = SyncService(
        database: db,
        caseRepository: caseRepo,
        dio: dio,
      );

      final syncRes = await service.syncPendingCases(force: true);
      expect(syncRes.isSuccess, isTrue);
      expect(requestIdCounts, <int>[100, 100, 50]);
      expect(seenTokens.length, 1);
    });
  });
}
