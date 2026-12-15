import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:outpost/core/constants/triage_enums.dart';
import 'package:outpost/data/db/app_database.dart';
import 'package:outpost/data/repositories/guideline_repository.dart';
import 'package:outpost/domain/entities/triage_models.dart';
import 'package:outpost/domain/triage/triage_engine.dart';

int _severityRank(TriageLevel level) {
  return switch (level) {
    TriageLevel.homeCare => 0,
    TriageLevel.seeClinicianToday => 1,
    TriageLevel.emergency => 2,
  };
}

ForWhom _parseForWhom(String raw) {
  return switch (raw) {
    'child' => ForWhom.child,
    'pregnant' => ForWhom.pregnant,
    _ => ForWhom.myself,
  };
}

TriageLevel _parseLevel(String raw) {
  return switch (raw) {
    'emergency' => TriageLevel.emergency,
    'seeClinicianToday' => TriageLevel.seeClinicianToday,
    _ => TriageLevel.homeCare,
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('60-vignette clinical triage evaluation meets safety & offline targets',
      () async {
    final candidates = <String>[
      '../eval/vignettes.json',
      'eval/vignettes.json',
    ];
    File? vignetteFile;
    for (final path in candidates) {
      final f = File(path);
      if (f.existsSync()) {
        vignetteFile = f;
        break;
      }
    }
    expect(vignetteFile, isNotNull, reason: 'eval/vignettes.json must exist');

    final decoded =
        jsonDecode(vignetteFile!.readAsStringSync()) as Map<String, dynamic>;
    final vignettes = decoded['vignettes'] as List<dynamic>;
    expect(vignettes.length, 60);

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final guidelineRepo = GuidelineRepository(database: db);
    await guidelineRepo.seedIfEmpty();
    const engine = TriageEngine();

    var exactMatches = 0;
    var underTriageCount = 0;
    var emergencyMissCount = 0;
    var overTriageCount = 0;
    var offlineCompleted = 0;
    final durationsMs = <double>[];

    for (final raw in vignettes) {
      final item = raw as Map<String, dynamic>;
      final forWhom = _parseForWhom(item['forWhom'] as String);
      final symptoms = (item['symptoms'] as List<dynamic>)
          .map((e) => e as String)
          .toSet();
      final duration = SymptomDuration.fromKey(item['duration'] as String);
      final severity = SymptomSeverity.fromKey(item['severity'] as String);
      final dangerSigns = (item['dangerSigns'] as List<dynamic>)
          .map((e) => e as String)
          .toSet();
      final isYoungInfant = (item['isYoungInfant'] as bool?) ?? false;
      final expected = _parseLevel(item['expectedLevel'] as String);

      final sw = Stopwatch()..start();
      final result = await engine.evaluateWithGuidelines(
        forWhom: forWhom,
        symptoms: symptoms,
        answers: FollowUpAnswers(
          duration: duration,
          severity: severity,
          dangerSigns: dangerSigns,
          isYoungInfant: isYoungInfant,
        ),
        guidelineRepository: guidelineRepo,
      );
      sw.stop();
      durationsMs.add(sw.elapsedMicroseconds / 1000.0);

      if (result.guidelineSource.isNotEmpty &&
          result.sectionCitation.isNotEmpty) {
        offlineCompleted++;
      }

      final actualRank = _severityRank(result.level);
      final expectedRank = _severityRank(expected);

      if (actualRank == expectedRank) {
        exactMatches++;
      } else if (actualRank < expectedRank) {
        underTriageCount++;
        if (expected == TriageLevel.emergency) {
          emergencyMissCount++;
        }
      } else {
        overTriageCount++;
      }
    }

    await db.close();

    durationsMs.sort();
    final medianMs = durationsMs[durationsMs.length ~/ 2];
    final accuracyPct = (exactMatches / vignettes.length) * 100.0;
    final underTriagePct = (underTriageCount / vignettes.length) * 100.0;
    final overTriagePct = (overTriageCount / vignettes.length) * 100.0;
    final offlinePct = (offlineCompleted / vignettes.length) * 100.0;

    // ignore: avoid_print
    print(
      '=== Outpost 60-Vignette Evaluation ===\n'
      'Accuracy: ${accuracyPct.toStringAsFixed(1)}% ($exactMatches/${vignettes.length})\n'
      'Under-triage rate: ${underTriagePct.toStringAsFixed(1)}% (Emergency misses: $emergencyMissCount)\n'
      'Over-triage rate: ${overTriagePct.toStringAsFixed(1)}%\n'
      'Offline completion rate: ${offlinePct.toStringAsFixed(1)}%\n'
      'Median triage execution time: ${medianMs.toStringAsFixed(2)} ms',
    );

    expect(emergencyMissCount, 0);
    expect(underTriageCount, 0);
    expect(offlineCompleted, vignettes.length);
    expect(accuracyPct, greaterThanOrEqualTo(95.0));
  });
}
