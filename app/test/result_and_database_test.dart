import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:outpost/core/constants/triage_enums.dart';
import 'package:outpost/core/errors/result.dart';
import 'package:outpost/data/db/app_database.dart';
import 'package:outpost/data/repositories/case_repository.dart';
import 'package:outpost/domain/entities/triage_models.dart';

void main() {
  group('Result & Failure', () {
    test('Success exposes value, fold, and map', () {
      const result = Result<int, Failure>.success(42);

      expect(result.isSuccess, isTrue);
      expect(result.isFailure, isFalse);
      expect(result.valueOrNull, 42);
      expect(result.failureOrNull, isNull);

      final mapped = result.map((v) => v.toString());
      expect(mapped.valueOrNull, '42');

      final folded = result.fold(
        onSuccess: (v) => 'ok:$v',
        onFailure: (f) => 'err:${f.message}',
      );
      expect(folded, 'ok:42');
    });

    test('Err exposes typed Failure variants', () {
      const dbErr = Result<int, Failure>.failure(
        DatabaseFailure(message: 'disk full'),
      );
      const netErr = Result<int, Failure>.failure(
        NetworkFailure(message: 'timeout', statusCode: 504),
      );
      const valErr = Result<int, Failure>.failure(
        ValidationFailure(message: 'missing field', field: 'symptoms'),
      );
      const unkErr = Result<int, Failure>.failure(
        UnknownFailure(message: 'unexpected'),
      );

      expect(dbErr.isFailure, isTrue);
      expect(dbErr.failureOrNull, isA<DatabaseFailure>());
      expect((netErr.failureOrNull! as NetworkFailure).statusCode, 504);
      expect((valErr.failureOrNull! as ValidationFailure).field, 'symptoms');
      expect(unkErr.failureOrNull, isA<UnknownFailure>());
    });
  });

  group('AppDatabase & CaseRepository', () {
    late AppDatabase db;
    late CaseRepository repo;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      repo = CaseRepository(database: db);
    });

    tearDown(() async {
      await db.close();
    });

    test('saveCase persists case, enqueues sync item, and marks synced',
        () async {
      const triageResult = TriageResult(
        level: TriageLevel.emergency,
        reasonBn: 'শ্বাসকষ্ট এবং বুকে ব্যথা পাওয়া গেছে।',
        reasonEn: 'Shortness of breath and chest pain detected.',
        guidelineSource: 'WHO Primary Care Guide',
        sectionCitation: 'Section 3.1 Emergency Signs',
        needsClinicianReview: true,
      );

      final saveRes = await repo.saveCase(
        forWhom: ForWhom.myself,
        symptoms: const <String>['chest_pain', 'breathing_difficulty'],
        answers: const FollowUpAnswers(
          duration: SymptomDuration.today,
          severity: SymptomSeverity.severe,
          dangerSigns: <String>{'chest_pain'},
        ),
        redFlags: const <String>['chest_pain'],
        triageResult: triageResult,
        isBangla: false,
      );

      expect(saveRes.isSuccess, isTrue);
      final saved = saveRes.valueOrNull!;
      expect(saved.syncStatus, SyncStatus.pending.key);
      expect(saved.level, TriageLevel.emergency.name);
      expect(saved.needsReview, isTrue);

      final pendingRes = await repo.getPendingSyncCases();
      expect(pendingRes.valueOrNull?.length, 1);
      expect(await db.syncQueueDao.pendingCount(), 1);

      final markRes = await repo.markCaseSynced(saved.id);
      expect(markRes.isSuccess, isTrue);
      expect(await db.syncQueueDao.pendingCount(), 0);

      final fetched = await repo.getCaseById(saved.id);
      expect(fetched.valueOrNull?.syncStatus, SyncStatus.synced.key);
    });

    test('saveCase returns ValidationFailure when symptoms and redFlags empty',
        () async {
      const triageResult = TriageResult(
        level: TriageLevel.seeClinicianToday,
        reasonBn: 'মূল্যায়ন প্রয়োজন।',
        reasonEn: 'Evaluation needed.',
        guidelineSource: 'WHO IMCI',
        sectionCitation: 'General Assessment',
      );

      final res = await repo.saveCase(
        forWhom: ForWhom.child,
        symptoms: const <String>[],
        answers: const FollowUpAnswers(),
        redFlags: const <String>[],
        triageResult: triageResult,
      );

      expect(res.isFailure, isTrue);
      expect(res.failureOrNull, isA<ValidationFailure>());
    });

    test('GuidelineDao FTS5 search returns relevant chunks ranked by BM25',
        () async {
      await db.guidelineDao.upsertChunks(<GuidelineChunksCompanion>[
        GuidelineChunksCompanion.insert(
          id: 'imci_1',
          source: 'WHO IMCI Chart Booklet 2024',
          section: 'Fast Breathing & Pneumonia',
          chunkText:
              'A child with fast breathing or chest indrawing needs urgent assessment.',
          tags: 'tachypnea dyspnea pneumonia child cough fever',
        ),
        GuidelineChunksCompanion.insert(
          id: 'maternal_1',
          source: 'WHO Maternal Danger Signs',
          section: 'Obstetric Hemorrhage',
          chunkText:
              'Severe vaginal bleeding during pregnancy is an obstetric emergency.',
          tags: 'hemorrhage bleeding pregnancy maternal emergency',
        ),
      ]);

      expect(await db.guidelineDao.countChunks(), 2);

      final hits = await db.guidelineDao.searchByKeywords('pneumonia tachypnea');
      expect(hits, isNotEmpty);
      expect(hits.first.id, 'imci_1');

      final emptyHits = await db.guidelineDao.searchByKeywords('??? ***');
      expect(emptyHits, isEmpty);
    });
  });
}
