import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:outpost/core/utils/haversine.dart';
import 'package:outpost/data/db/app_database.dart';
import 'package:outpost/data/repositories/facility_repository.dart';
import 'package:outpost/domain/entities/triage_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Haversine', () {
    test('returns 0 km for identical coordinates', () {
      final km = Haversine.distanceKm(
        lat1: 24.7738,
        lon1: 88.6857,
        lat2: 24.7738,
        lon2: 88.6857,
      );
      expect(km, equals(0.0));
    });

    test('computes accurate great-circle distance from Manda UHC to RMCH', () {
      // Manda UHC (24.7738, 88.6857) -> Rajshahi Medical College (24.3716, 88.5877)
      // Straight-line distance is ~45.8 km.
      final km = Haversine.distanceKm(
        lat1: 24.7738,
        lon1: 88.6857,
        lat2: 24.3716,
        lon2: 88.5877,
      );
      expect(km, greaterThan(44.0));
      expect(km, lessThan(48.0));
    });

    test('estimates travel minutes for walking, van-rickshaw, and motorbike',
        () {
      const distKm = 6.0;
      expect(
        Haversine.estimateTravelMinutes(
          distanceKm: distKm,
          mode: TravelMode.walking,
        ),
        80,
      );
      expect(
        Haversine.estimateTravelMinutes(
          distanceKm: distKm,
          mode: TravelMode.vanRickshaw,
        ),
        30,
      );
      expect(
        Haversine.estimateTravelMinutes(
          distanceKm: distKm,
          mode: TravelMode.motorbike,
        ),
        13,
      );
      expect(Haversine.estimateTravelMinutes(distanceKm: 0), 0);
    });
  });

  group('FacilityRepository', () {
    late AppDatabase db;
    late FacilityRepository repo;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      repo = FacilityRepository(database: db);
    });

    tearDown(() async {
      await db.close();
    });

    test('seeds demo_clinics.json into Drift Facilities and is idempotent',
        () async {
      final first = await repo.seedIfEmpty();
      expect(first.isSuccess, isTrue);
      expect(first.valueOrNull, greaterThanOrEqualTo(5));

      final second = await repo.seedIfEmpty();
      expect(second.isSuccess, isTrue);
      expect(second.valueOrNull, 0);
    });

    test('sorts facilities ascending by Haversine distance from user GPS',
        () async {
      // Coordinates right next to RMCH Rajshahi (24.3716, 88.5877)
      final res = await repo.getNearestFacilities(
        userLat: 24.3720,
        userLon: 88.5880,
      );
      expect(res.isSuccess, isTrue);
      final list = res.valueOrNull!;
      expect(list, isNotEmpty);
      expect(list.first.id, 'rmch_rajshahi');

      for (var i = 1; i < list.length; i++) {
        expect(list[i].distanceKm, greaterThanOrEqualTo(list[i - 1].distanceKm));
      }
    });

    test('falls back to Manda demo center when GPS is unavailable (null)',
        () async {
      final res = await repo.getNearestFacilities();
      expect(res.isSuccess, isTrue);
      final list = res.valueOrNull!;
      expect(list, isNotEmpty);
      // Jonoseba Pharmacy / Manda UHC should be near the top from Manda center
      expect(list.first.distanceKm, lessThan(2.0));

      final hospitalsOnly = await repo.getNearestFacilities(
        filterType: FacilityType.hospital,
      );
      expect(
        hospitalsOnly.valueOrNull!.every((f) => f.type == FacilityType.hospital),
        isTrue,
      );
    });
  });
}
