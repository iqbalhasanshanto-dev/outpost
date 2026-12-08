import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:outpost/core/constants/triage_enums.dart';
import 'package:outpost/data/db/app_database.dart';
import 'package:outpost/data/repositories/case_repository.dart';
import 'package:outpost/data/repositories/guideline_repository.dart';
import 'package:outpost/domain/entities/triage_models.dart';
import 'package:outpost/domain/triage/follow_up_flow.dart';
import 'package:outpost/domain/triage/triage_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WHO Guidelines FTS5 Seeding & Retrieval', () {
    late AppDatabase db;
    late GuidelineRepository guidelineRepo;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      guidelineRepo = GuidelineRepository(database: db);
    });

    tearDown(() async {
      await db.close();
    });

    test('seeds who_guidelines.json into Drift + FTS5 and is idempotent',
        () async {
      final firstSeed = await guidelineRepo.seedIfEmpty();
      expect(firstSeed.isSuccess, isTrue);
      expect(firstSeed.valueOrNull, greaterThanOrEqualTo(25));
      expect(firstSeed.valueOrNull, lessThanOrEqualTo(30));

      // Second call should be a no-op returning 0
      final secondSeed = await guidelineRepo.seedIfEmpty();
      expect(secondSeed.isSuccess, isTrue);
      expect(secondSeed.valueOrNull, 0);
    });

    test('bundled WHO guidelines contain zero medication names or doses',
        () async {
      await guidelineRepo.seedIfEmpty();
      final all = await db.select(db.guidelineChunks).get();
      expect(all, isNotEmpty);

      const forbiddenTerms = <String>[
        'paracetamol',
        'ibuprofen',
        'amoxicillin',
        'azithromycin',
        'antibiotic',
        'mg',
        'tablet',
        'syrup',
      ];

      for (final chunk in all) {
        final lower = chunk.chunkText.toLowerCase();
        for (final term in forbiddenTerms) {
          expect(
            RegExp('\\b$term\\b').hasMatch(lower),
            isFalse,
            reason: 'Chunk ${chunk.id} contained forbidden term "$term"',
          );
        }
      }
    });

    test('FTS5 retrieves relevant WHO chunks for pediatric dyspnea/cough',
        () async {
      await guidelineRepo.seedIfEmpty();

      final searchRes = await guidelineRepo.searchForSymptoms(
        forWhom: ForWhom.child,
        symptoms: const <String>{'cough', 'breathing'},
      );

      expect(searchRes.isSuccess, isTrue);
      final chunks = searchRes.valueOrNull!;
      expect(chunks, isNotEmpty);
      expect(
        chunks.any((c) => c.source.contains('IMCI') || c.source.contains('ETAT')),
        isTrue,
      );
    });
  });

  group('TriageEngine with FTS5, Uncertainty Escalation & Persistence', () {
    late AppDatabase db;
    late GuidelineRepository guidelineRepo;
    late CaseRepository caseRepo;
    const engine = TriageEngine();

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      guidelineRepo = GuidelineRepository(database: db);
      caseRepo = CaseRepository(database: db);
      await guidelineRepo.seedIfEmpty();
    });

    tearDown(() async {
      await db.close();
    });

    test('attaches real FTS5 WHO citation to non-red-flag triage result',
        () async {
      final result = await engine.evaluateWithGuidelines(
        forWhom: ForWhom.myself,
        symptoms: const <String>{'headache'},
        answers: const FollowUpAnswers(
          duration: SymptomDuration.today,
          severity: SymptomSeverity.mild,
        ),
        guidelineRepository: guidelineRepo,
      );

      expect(result.level, TriageLevel.homeCare);
      expect(result.guidelineSource, contains('WHO'));
      expect(result.sectionCitation, isNotEmpty);
      expect(result.needsClinicianReview, isFalse);
    });

    test('RedFlagEngine runs first and cannot be downgraded by FTS5', () async {
      final result = await engine.evaluateWithGuidelines(
        forWhom: ForWhom.pregnant,
        symptoms: const <String>{'bleeding'},
        answers: const FollowUpAnswers(
          duration: SymptomDuration.today,
          severity: SymptomSeverity.mild,
          dangerSigns: <String>{'pregnancy_severe_abdominal_pain_or_bleeding'},
        ),
        guidelineRepository: guidelineRepo,
      );

      expect(result.level, TriageLevel.emergency);
      expect(result.guidelineSource, contains('MCPC'));
      expect(result.needsClinicianReview, isTrue);
    });

    test('uncertainty ("I am not sure") escalates mild homeCare to seeClinicianToday',
        () async {
      final result = await engine.evaluateWithGuidelines(
        forWhom: ForWhom.myself,
        symptoms: const <String>{'fever'},
        answers: const FollowUpAnswers(
          duration: SymptomDuration.today,
          severity: SymptomSeverity.mild,
          dangerSigns: <String>{FollowUpFlow.unsureDangerSignKey},
        ),
        guidelineRepository: guidelineRepo,
      );

      expect(result.level, TriageLevel.seeClinicianToday);
      expect(result.needsClinicianReview, isTrue);
    });

    test('uncertainty escalates moderate/prolonged seeClinicianToday to emergency',
        () async {
      final result = await engine.evaluateWithGuidelines(
        forWhom: ForWhom.myself,
        symptoms: const <String>{'fever'},
        answers: const FollowUpAnswers(
          duration: SymptomDuration.threePlusDays,
          severity: SymptomSeverity.moderate,
          dangerSigns: <String>{FollowUpFlow.unsureDangerSignKey},
        ),
        guidelineRepository: guidelineRepo,
      );

      expect(result.level, TriageLevel.emergency);
      expect(result.needsClinicianReview, isTrue);
    });

    test('unclear "other"-only symptom escalates one level up and flags review',
        () async {
      final result = engine.evaluate(
        forWhom: ForWhom.myself,
        symptoms: const <String>{FollowUpFlow.otherSymptomKey},
        answers: const FollowUpAnswers(
          duration: SymptomDuration.today,
          severity: SymptomSeverity.mild,
        ),
      );

      expect(result.level, TriageLevel.seeClinicianToday);
      expect(result.needsClinicianReview, isTrue);
    });

    test('persists completed uncertain/emergency case with syncStatus pending',
        () async {
      final result = await engine.evaluateWithGuidelines(
        forWhom: ForWhom.child,
        symptoms: const <String>{'fever'},
        answers: const FollowUpAnswers(
          duration: SymptomDuration.today,
          severity: SymptomSeverity.mild,
          dangerSigns: <String>{FollowUpFlow.unsureDangerSignKey},
        ),
        guidelineRepository: guidelineRepo,
      );

      final savedRes = await caseRepo.saveCase(
        forWhom: ForWhom.child,
        symptoms: const <String>['fever'],
        answers: const FollowUpAnswers(
          duration: SymptomDuration.today,
          severity: SymptomSeverity.mild,
          dangerSigns: <String>{FollowUpFlow.unsureDangerSignKey},
        ),
        redFlags: const <String>[],
        triageResult: result,
        isBangla: false,
      );

      expect(savedRes.isSuccess, isTrue);
      final saved = savedRes.valueOrNull!;
      expect(saved.syncStatus, SyncStatus.pending.key);
      expect(saved.needsReview, isTrue);
      expect(await db.syncQueueDao.pendingCount(), 1);
    });
  });
}
