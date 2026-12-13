import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:outpost/core/constants/triage_enums.dart';
import 'package:outpost/data/db/app_database.dart';
import 'package:outpost/data/repositories/case_repository.dart';
import 'package:outpost/data/repositories/facility_repository.dart';
import 'package:outpost/data/repositories/guideline_repository.dart';
import 'package:outpost/domain/entities/triage_models.dart';
import 'package:outpost/l10n/app_strings.dart';

class _MemoryAssetBundle extends CachingAssetBundle {
  _MemoryAssetBundle(this.assets);
  final Map<String, String> assets;

  @override
  Future<ByteData> load(String key) async {
    final value = assets[key];
    if (value == null) throw StateError('Missing asset: $key');
    final bytes = utf8.encode(value);
    return ByteData.view(Uint8List.fromList(bytes).buffer);
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final value = assets[key];
    if (value == null) throw StateError('Missing asset: $key');
    return value;
  }
}

void main() {
  group('Root-cause regression tests', () {
    test('TriageLevel.fromStorage parses all known values safely', () {
      expect(TriageLevel.fromStorage('emergency'), TriageLevel.emergency);
      expect(
        TriageLevel.fromStorage('seeClinicianToday'),
        TriageLevel.seeClinicianToday,
      );
      expect(TriageLevel.fromStorage('homeCare'), TriageLevel.homeCare);
      expect(TriageLevel.fromStorage(null), TriageLevel.homeCare);
    });

    test('AppStrings.dangerSignLabel localizes known red flags in bn and en', () {
      expect(
        AppStrings.bangla.dangerSignLabel('chest_pain_or_pressure'),
        contains('বুকে'),
      );
      expect(
        AppStrings.english.dangerSignLabel('chest_pain_or_pressure'),
        'Severe chest pain or pressure',
      );
    });

    test('Facilities persist address in SQLite without _addressCache fallback', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final jsonPayload = jsonEncode([
        {
          'id': 'fac_rajshahi_01',
          'nameBn': 'রাজশাহী মেডিকেল',
          'nameEn': 'Rajshahi Medical College Hospital',
          'type': 'hospital',
          'lat': 24.3745,
          'lon': 88.6042,
          'phone': '0721-772150',
          'address': 'Laxmipur, Rajshahi',
        },
      ]);

      final repo = FacilityRepository(
        database: db,
        assetBundle: _MemoryAssetBundle({
          FacilityRepository.defaultAssetPath: jsonPayload,
        }),
      );

      final seedRes = await repo.seedFromJsonString(jsonPayload);
      expect(seedRes.isSuccess, isTrue);

      // Re-create repository with a fresh instance (zero in-memory state).
      final freshRepo = FacilityRepository(
        database: db,
        assetBundle: _MemoryAssetBundle({
          FacilityRepository.defaultAssetPath: jsonPayload,
        }),
      );
      final nearest = await freshRepo.getNearestFacilities(
        userLat: 24.3745,
        userLon: 88.6042,
      );
      expect(nearest.isSuccess, isTrue);
      expect(nearest.valueOrNull!.single.address, 'Laxmipur, Rajshahi');
    });

    test('Cases persist both reasonBn and reasonEn for dynamic locale switching', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final repo = CaseRepository(database: db);
      final saveRes = await repo.saveCase(
        forWhom: ForWhom.myself,
        symptoms: const ['fever'],
        answers: const FollowUpAnswers(
          duration: SymptomDuration.today,
          severity: SymptomSeverity.mild,
          dangerSigns: <String>{},
        ),
        redFlags: const <String>[],
        triageResult: const TriageResult(
          level: TriageLevel.homeCare,
          reasonBn: 'বাংলা কারণ',
          reasonEn: 'English rationale',
          guidelineSource: 'WHO Primary Care',
          sectionCitation: 'Section 6',
        ),
        isBangla: true,
      );

      expect(saveRes.isSuccess, isTrue);
      final saved = saveRes.valueOrNull!;
      expect(saved.reasonBn, 'বাংলা কারণ');
      expect(saved.reasonEn, 'English rationale');
    });

    test('GuidelineRepository expands canonical diarrhea symptom ID', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final payload = jsonEncode([
        {
          'id': 'who_diarrhea_01',
          'source': 'WHO IMCI',
          'section': 'Diarrhoea',
          'text': 'Give oral rehydration fluids and monitor dehydration.',
          'tags': 'child diarrhea vomiting dehydration',
        },
      ]);

      final repo = GuidelineRepository(
        database: db,
        assetBundle: _MemoryAssetBundle({
          GuidelineRepository.defaultAssetPath: payload,
        }),
      );
      await repo.seedFromJsonString(payload);

      final search = await repo.searchForSymptoms(
        symptoms: const <String>{'diarrhea'},
        forWhom: ForWhom.child,
      );
      expect(search.isSuccess, isTrue);
      expect(search.valueOrNull, isNotEmpty);
      expect(search.valueOrNull!.first.id, 'who_diarrhea_01');
    });
  });
}
