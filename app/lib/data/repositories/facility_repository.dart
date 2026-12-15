import 'dart:convert';

import 'package:dio/dio.dart';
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
    Dio? dio,
  })  : _db = database,
        _assetBundle = assetBundle ?? rootBundle,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 12),
                headers: const <String, String>{
                  'User-Agent': 'OutpostTriageApp/1.0',
                },
              ),
            );

  /// Bundled asset path for baseline offline Bangladesh clinics.
  static const String defaultAssetPath = 'assets/clinics/demo_clinics.json';

  /// Fallback center (Prasadpur / Manda Upazila, Naogaon) when GPS is unavailable.
  static const double defaultCenterLat = 24.7697;

  /// Fallback longitude (Prasadpur / Manda Upazila, Naogaon).
  static const double defaultCenterLon = 88.6852;

  /// Public OpenStreetMap Overpass mirrors queried in order when online.
  static const List<String> _overpassEndpoints = <String>[
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
  ];

  final AppDatabase _db;
  final AssetBundle _assetBundle;
  final Dio _dio;

  /// Seeds [demo_clinics.json] into Drift's `Facilities` table when empty,
  /// when new bundled facilities have been added, or when v1->v2 rows need
  /// their `address` column backfilled.
  ///
  /// Returns the number of facilities upserted (`0` if already up to date).
  Future<Result<int, Failure>> seedIfEmpty({
    String assetPath = defaultAssetPath,
  }) async {
    try {
      final countRow = await _db
          .customSelect(
            'SELECT COUNT(*) AS total, '
            "SUM(CASE WHEN address = '' THEN 1 ELSE 0 END) AS missing_addr "
            "FROM facilities WHERE id NOT LIKE 'osm_%'",
            readsFrom: {_db.facilities},
          )
          .getSingle();
      final existingCount = countRow.read<int>('total');
      final missingAddresses = countRow.readNullable<int>('missing_addr') ?? 0;

      final rawJson = await _assetBundle.loadString(assetPath);
      final decoded = jsonDecode(rawJson);
      final bundledCount = decoded is List<dynamic> ? decoded.length : 0;

      if (existingCount >= bundledCount &&
          bundledCount > 0 &&
          missingAddresses == 0) {
        return const Result<int, Failure>.success(0);
      }

      return await seedFromJsonString(rawJson);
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

        companions.add(
          FacilitiesCompanion.insert(
            id: id,
            nameBn: nameBn.isNotEmpty ? nameBn : nameEn,
            nameEn: nameEn.isNotEmpty ? nameEn : nameBn,
            type: type,
            lat: lat,
            lon: lon,
            phone: phone,
            address: Value(address),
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

  /// Queries OpenStreetMap Overpass API for real hospitals, clinics, and
  /// pharmacies within [radiusMeters] of ([lat], [lon]) and caches them into
  /// Drift's `Facilities` table so they remain available offline afterwards.
  ///
  /// Returns the count of facilities cached, or `0` if offline / unavailable.
  Future<int> fetchAndCacheLiveNearby({
    required double lat,
    required double lon,
    int radiusMeters = 15000,
  }) async {
    final query = '[out:json][timeout:10];'
        '('
        'node["amenity"~"^(hospital|clinic|doctors|pharmacy)\$"](around:$radiusMeters,$lat,$lon);'
        'way["amenity"~"^(hospital|clinic|doctors|pharmacy)\$"](around:$radiusMeters,$lat,$lon);'
        ');'
        'out center tags 60;';

    for (final endpoint in _overpassEndpoints) {
      try {
        final response = await _dio.post<dynamic>(
          endpoint,
          data: <String, String>{'data': query},
          options: Options(
            contentType: Headers.formUrlEncodedContentType,
            responseType: ResponseType.json,
          ),
        );

        final data = response.data;
        if (data is! Map<String, dynamic>) continue;
        final elements = data['elements'];
        if (elements is! List<dynamic>) continue;

        final companions = _parseOverpassElements(elements);
        if (companions.isNotEmpty) {
          await _db.batch((Batch b) {
            b.insertAllOnConflictUpdate(_db.facilities, companions);
          });
        }
        return companions.length;
      } on Object catch (error) {
        if (kDebugMode) {
          debugPrint('[FacilityRepository] Overpass ($endpoint) failed: $error');
        }
      }
    }
    return 0;
  }

  List<FacilitiesCompanion> _parseOverpassElements(List<dynamic> elements) {
    final companions = <FacilitiesCompanion>[];
    final seenIds = <String>{};

    for (final raw in elements) {
      if (raw is! Map<String, dynamic>) continue;
      final tags = raw['tags'];
      if (tags is! Map<String, dynamic>) continue;

      final osmType = (raw['type'] as String?) ?? 'node';
      final osmId = raw['id'];
      if (osmId == null) continue;
      final id = 'osm_${osmType}_$osmId';
      if (!seenIds.add(id)) continue;

      final defaultName = (tags['name'] as String?)?.trim() ?? '';
      final nameBn = (tags['name:bn'] as String?)?.trim() ?? '';
      final nameEn = (tags['name:en'] as String?)?.trim() ?? '';
      if (defaultName.isEmpty && nameBn.isEmpty && nameEn.isEmpty) continue;

      final center = raw['center'];
      final lat = (raw['lat'] as num?)?.toDouble() ??
          (center is Map<String, dynamic>
              ? (center['lat'] as num?)?.toDouble()
              : null);
      final lon = (raw['lon'] as num?)?.toDouble() ??
          (center is Map<String, dynamic>
              ? (center['lon'] as num?)?.toDouble()
              : null);
      if (lat == null || lon == null) continue;

      final amenity = (tags['amenity'] as String?)?.trim().toLowerCase() ?? '';
      final type = switch (amenity) {
        'hospital' => 'hospital',
        'pharmacy' => 'pharmacy',
        _ => 'clinic',
      };

      final phone = _firstNonEmpty(<String?>[
        tags['phone'] as String?,
        tags['contact:phone'] as String?,
        tags['contact:mobile'] as String?,
        tags['mobile'] as String?,
      ]);

      final address = _buildOsmAddress(tags);

      companions.add(
        FacilitiesCompanion.insert(
          id: id,
          nameBn: nameBn.isNotEmpty
              ? nameBn
              : (defaultName.isNotEmpty ? defaultName : nameEn),
          nameEn: nameEn.isNotEmpty
              ? nameEn
              : (defaultName.isNotEmpty ? defaultName : nameBn),
          type: type,
          lat: lat,
          lon: lon,
          phone: phone,
          address: Value(address),
        ),
      );
    }

    return companions;
  }

  String _firstNonEmpty(List<String?> values) {
    for (final v in values) {
      final trimmed = v?.trim() ?? '';
      if (trimmed.isNotEmpty) return trimmed;
    }
    return '';
  }

  String _buildOsmAddress(Map<String, dynamic> tags) {
    final full = (tags['addr:full'] as String?)?.trim() ?? '';
    if (full.isNotEmpty) return full;

    final parts = <String>[];
    for (final key in const <String>[
      'addr:housename',
      'addr:street',
      'addr:suburb',
      'addr:neighbourhood',
      'addr:village',
      'addr:town',
      'addr:city',
      'addr:district',
    ]) {
      final val = (tags[key] as String?)?.trim() ?? '';
      if (val.isNotEmpty && !parts.contains(val)) {
        parts.add(val);
      }
    }
    return parts.join(', ');
  }

  /// Returns facilities sorted nearest-first from ([userLat], [userLon]).
  ///
  /// Falls back cleanly to the Manda Upazila demo center when GPS coordinates
  /// are `null` (e.g., Airplane Mode or denied location permission).
  ///
  /// When [maxDistanceKm] is provided, only facilities within that radius are
  /// returned — falling back to the closest [fallbackLimit] facilities if none
  /// fall within the radius so the user is never left with an empty screen.
  Future<Result<List<NearbyFacility>, Failure>> getNearestFacilities({
    double? userLat,
    double? userLon,
    TravelMode travelMode = TravelMode.vanRickshaw,
    FacilityType? filterType,
    double? maxDistanceKm,
    int fallbackLimit = 8,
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
            address: row.address,
            distanceKm: distKm,
            travelTimeMin: travelMin,
          ),
        );
      }

      mapped.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

      if (maxDistanceKm != null) {
        final withinRadius =
            mapped.where((f) => f.distanceKm <= maxDistanceKm).toList();
        if (withinRadius.isNotEmpty) {
          return Result<List<NearbyFacility>, Failure>.success(withinRadius);
        }
        return Result<List<NearbyFacility>, Failure>.success(
          mapped.take(fallbackLimit).toList(),
        );
      }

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
