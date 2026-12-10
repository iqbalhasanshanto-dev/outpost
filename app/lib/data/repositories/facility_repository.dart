import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/errors/result.dart';
import '../../core/utils/haversine.dart';
import '../../domain/entities/triage_models.dart';
import '../db/app_database.dart';

/// Enriched healthcare facility returned by [FacilityRepository] with offline
/// Haversine distance and estimated travel duration.
class NearbyFacility {
  /// Creates a [NearbyFacility].
  const NearbyFacility({
    required this.id,
    required this.nameBn,
    required this.nameEn,
    required this.type,
    required this.lat,
    required this.lon,
    required this.phone,
    required this.address,
    required this.distanceKm,
    required this.travelTimeMin,
  });

  /// Unique facility identifier.
  final String id;

  /// Bangla facility name.
  final String nameBn;

  /// English facility name.
  final String nameEn;

  /// Facility tier (`hospital`, `clinic`, or `pharmacy`).
  final FacilityType type;

  /// Latitude in decimal degrees.
  final double lat;

  /// Longitude in decimal degrees.
  final double lon;

  /// Contact phone number.
  final String phone;

  /// Street/upazila address if available from OSM metadata.
  final String address;

  /// Straight-line Haversine distance in kilometers.
  final double distanceKm;

  /// Estimated transit time in minutes.
  final int travelTimeMin;
}

/// Repository seeding bundled OpenStreetMap facilities into Drift and sorting
/// them offline using Haversine distance.
class FacilityRepository {
  /// Creates a [FacilityRepository] backed by [AppDatabase].
  FacilityRepository({
    required AppDatabase database,
    AssetBundle? assetBundle,
  })  : _db = database,
        _assetBundle = assetBundle ?? rootBundle;

  /// Bundled asset path for Manda Upazila demo clinics.
  static const String defaultAssetPath = 'assets/clinics/demo_clinics.json';

  /// Fallback center (Prasadpur / Manda Upazila, Naogaon) when GPS is unavailable.
  static const double defaultCenterLat = 24.7697;

  /// Fallback longitude (Prasadpur / Manda Upazila, Naogaon).
  static const double defaultCenterLon = 88.6852;

  final AppDatabase _db;
  final AssetBundle _assetBundle;
  final Map<String, String> _addressCache = <String, String>{};

  /// Seeds [demo_clinics.json] into Drift's `Facilities` table when empty or
  /// when new bundled facilities have been added, and ensures [_addressCache]
  /// is populated on cold starts.
  ///
  /// Returns the number of facilities upserted (`0` if already up to date).
  Future<Result<int, Failure>> seedIfEmpty({
    String assetPath = defaultAssetPath,
  }) async {
    try {
      final countRow = await _db
          .customSelect(
            'SELECT COUNT(*) AS total FROM facilities',
            readsFrom: {_db.facilities},
          )
          .getSingle();
      final existingCount = countRow.read<int>('total');

      final rawJson = await _assetBundle.loadString(assetPath);
      final decoded = jsonDecode(rawJson);
      final bundledCount = decoded is List<dynamic> ? decoded.length : 0;

      if (decoded is List<dynamic> && _addressCache.isEmpty) {
        for (final item in decoded) {
          if (item is! Map<String, dynamic>) continue;
          final id = (item['id'] as String?)?.trim() ?? '';
          final address = (item['address'] as String?)?.trim() ?? '';
          if (id.isNotEmpty && address.isNotEmpty) {
            _addressCache[id] = address;
          }
        }
      }

      if (existingCount >= bundledCount && bundledCount > 0) {
        return const Result<int, Failure>.success(0);
      }

      return seedFromJsonString(rawJson);
    } on Object catch (error, stackTrace) {
      _logDebugError('Failed to seed facilities', error, stackTrace);
      return Result<int, Failure>.failure(
        DatabaseFailure(
          message: 'Could not load offline clinic directory.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Parses [rawJson] and upserts facilities into Drift's `Facilities` table.
  Future<Result<int, Failure>> seedFromJsonString(String rawJson) async {
    if (rawJson.trim().isEmpty) {
      return const Result<int, Failure>.failure(
        ValidationFailure(
          message: 'Facility JSON payload cannot be empty.',
          field: 'rawJson',
        ),
      );
    }

    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List<dynamic>) {
        return const Result<int, Failure>.failure(
          ValidationFailure(
            message: 'Facility JSON must be a top-level array.',
            field: 'rawJson',
          ),
        );
      }

      final companions = <FacilitiesCompanion>[];
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        final id = (item['id'] as String?)?.trim() ?? '';
        final nameBn = (item['nameBn'] as String?)?.trim() ?? '';
        final nameEn = (item['nameEn'] as String?)?.trim() ?? '';
        final type = (item['type'] as String?)?.trim() ?? 'clinic';
        final lat = (item['lat'] as num?)?.toDouble();
        final lon = (item['lon'] as num?)?.toDouble();
        final phone = (item['phone'] as String?)?.trim() ?? '';
        final address = (item['address'] as String?)?.trim() ?? '';

        if (id.isEmpty ||
            (nameBn.isEmpty && nameEn.isEmpty) ||
            lat == null ||
            lon == null) {
          continue;
        }

        if (address.isNotEmpty) {
          _addressCache[id] = address;
        }

        companions.add(
          FacilitiesCompanion.insert(
            id: id,
            nameBn: nameBn.isNotEmpty ? nameBn : nameEn,
            nameEn: nameEn.isNotEmpty ? nameEn : nameBn,
            type: type,
            lat: lat,
            lon: lon,
            phone: phone,
          ),
        );
      }

      if (companions.isNotEmpty) {
        await _db.batch((Batch b) {
          b.insertAllOnConflictUpdate(_db.facilities, companions);
        });
      }

      return Result<int, Failure>.success(companions.length);
    } on Object catch (error, stackTrace) {
      _logDebugError('Failed to parse/upsert facilities', error, stackTrace);
      return Result<int, Failure>.failure(
        DatabaseFailure(
          message: 'Could not store offline facilities.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Returns all facilities sorted nearest-first from ([userLat], [userLon]).
  ///
  /// Falls back cleanly to the Manda Upazila demo center when GPS coordinates
  /// are `null` (e.g., Airplane Mode or denied location permission).
  Future<Result<List<NearbyFacility>, Failure>> getNearestFacilities({
    double? userLat,
    double? userLon,
    TravelMode travelMode = TravelMode.vanRickshaw,
    FacilityType? filterType,
  }) async {
    try {
      await seedIfEmpty();
      final rows = await _db.select(_db.facilities).get();

      final originLat = userLat ?? defaultCenterLat;
      final originLon = userLon ?? defaultCenterLon;

      final mapped = <NearbyFacility>[];
      for (final row in rows) {
        final parsedType = _parseType(row.type);
        if (filterType != null && parsedType != filterType) {
          continue;
        }

        final distKm = Haversine.distanceKm(
          lat1: originLat,
          lon1: originLon,
          lat2: row.lat,
          lon2: row.lon,
        );
        final travelMin = Haversine.estimateTravelMinutes(
          distanceKm: distKm,
          mode: travelMode,
        );

        mapped.add(
          NearbyFacility(
            id: row.id,
            nameBn: row.nameBn,
            nameEn: row.nameEn,
            type: parsedType,
            lat: row.lat,
            lon: row.lon,
            phone: row.phone,
            address: _addressCache[row.id] ?? 'Manda, Naogaon',
            distanceKm: distKm,
            travelTimeMin: travelMin,
          ),
        );
      }

      mapped.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
      return Result<List<NearbyFacility>, Failure>.success(mapped);
    } on Object catch (error, stackTrace) {
      _logDebugError('Failed to load nearest facilities', error, stackTrace);
      return Result<List<NearbyFacility>, Failure>.failure(
        DatabaseFailure(
          message: 'Could not load nearby facilities.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  FacilityType _parseType(String raw) {
    return switch (raw) {
      'hospital' => FacilityType.hospital,
      'pharmacy' => FacilityType.pharmacy,
      _ => FacilityType.clinic,
    };
  }

  void _logDebugError(String context, Object error, StackTrace stackTrace) {
    if (kDebugMode) {
      debugPrint('[FacilityRepository] $context: $error\n$stackTrace');
    }
  }
}
