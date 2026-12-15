import 'dart:async';
import 'dart:math' as math;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_routes.dart';
import '../../core/constants/triage_enums.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/repositories/facility_repository.dart';
import '../../domain/entities/triage_models.dart';
import '../../l10n/app_strings.dart';
import '../state/database_provider.dart';
import '../state/language_provider.dart';
import '../state/triage_provider.dart';
import '../widgets/offline_status_banner.dart';
import '../widgets/outpost_app_bar.dart';

enum _FacilityFilter { all, hospitalClinic, pharmacy }

/// Screen displaying Haversine-sorted facilities with a live OSM map when
/// online and an Offline Distance Radar when offline.
///
/// Works completely offline using bundled OpenStreetMap coordinates in Drift
/// and falls back gracefully to the Manda Upazila demo center when GPS is
/// unavailable.
class NearestFacilityScreen extends ConsumerStatefulWidget {
  /// Creates the [NearestFacilityScreen].
  const NearestFacilityScreen({super.key});

  @override
  ConsumerState<NearestFacilityScreen> createState() =>
      _NearestFacilityScreenState();
}

class _NearestFacilityScreenState extends ConsumerState<NearestFacilityScreen>
    with WidgetsBindingObserver {
  final MapController _mapController = MapController();
  double _originLat = FacilityRepository.defaultCenterLat;
  double _originLon = FacilityRepository.defaultCenterLon;
  bool _usingLiveGps = false;
  bool _locatingGps = false;
  bool _promptedLocationOff = false;
  List<NearbyFacility> _facilities = const <NearbyFacility>[];
  bool _loading = true;
  _FacilityFilter _filter = _FacilityFilter.all;
  bool _mapReady = false;
  bool _isOnline = true;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final isEmergency =
        ref.read(triageProvider).result?.level == TriageLevel.emergency;
    if (isEmergency) {
      _filter = _FacilityFilter.hospitalClinic;
    }
    _initConnectivity();
    _loadFacilities();
  }

  Future<void> _initConnectivity() async {
    try {
      final initial = await Connectivity().checkConnectivity();
      if (mounted) {
        setState(() => _isOnline = _hasNetwork(initial));
      }
      _connectivitySub =
          Connectivity().onConnectivityChanged.listen((results) {
        if (mounted) {
          setState(() => _isOnline = _hasNetwork(results));
        }
      });
    } on Object {
      if (mounted) setState(() => _isOnline = false);
    }
  }

  static bool _hasNetwork(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _mapController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_usingLiveGps && !_locatingGps) {
      _loadFacilities();
    }
  }

  Future<void> _refreshFacilitiesForOrigin() async {
    final res =
        await ref.read(facilityRepositoryProvider).getNearestFacilities(
              userLat: _originLat,
              userLon: _originLon,
              maxDistanceKm: 50.0,
            );
    if (!mounted) return;
    setState(() {
      _facilities = res.valueOrNull ?? const <NearbyFacility>[];
      _loading = false;
    });
    if (_mapReady && _isOnline) {
      _mapController.move(LatLng(_originLat, _originLon), 13.0);
    }
  }

  Future<void> _discoverAndCacheLiveFacilities() async {
    if (!_isOnline) return;
    final cached = await ref
        .read(facilityRepositoryProvider)
        .fetchAndCacheLiveNearby(
          lat: _originLat,
          lon: _originLon,
          radiusMeters: 15000,
        );
    if (cached > 0 && mounted) {
      await _refreshFacilitiesForOrigin();
    }
  }

  void _showLocationPrompt({required bool isPermissionDeniedForever}) {
    if (!mounted) return;
    final strings = ref.read(stringsProvider);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 6),
        content: Text(
          isPermissionDeniedForever
              ? strings.locationPermissionDeniedNotice
              : strings.locationOffNotice,
        ),
        action: SnackBarAction(
          label: strings.openLocationSettingsLabel,
          onPressed: () {
            if (isPermissionDeniedForever) {
              Geolocator.openAppSettings();
            } else {
              Geolocator.openLocationSettings();
            }
          },
        ),
      ),
    );
  }

  Future<void> _loadFacilities({bool userInitiated = false}) async {
    var hasLocationPermission = false;
    // 1. Check cached last-known GPS immediately so UI renders without waiting.
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _usingLiveGps = false;
        if (userInitiated || !_promptedLocationOff) {
          _promptedLocationOff = true;
          _showLocationPrompt(isPermissionDeniedForever: false);
        }
      } else {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.deniedForever) {
          _usingLiveGps = false;
          if (userInitiated || !_promptedLocationOff) {
            _promptedLocationOff = true;
            _showLocationPrompt(isPermissionDeniedForever: true);
          }
        }
        hasLocationPermission = permission == LocationPermission.always ||
            permission == LocationPermission.whileInUse;
        if (hasLocationPermission) {
          final lastKnown = await Geolocator.getLastKnownPosition();
          if (lastKnown != null) {
            _originLat = lastKnown.latitude;
            _originLon = lastKnown.longitude;
            _usingLiveGps = true;
          }
        }
      }
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint('[NearestFacility] Location pre-check failed: $error');
      }
    }

    // 2. Render offline Haversine results immediately (within 50 km radius).
    await _refreshFacilitiesForOrigin();
    if (!mounted || !hasLocationPermission) return;

    // 3. If online and last-known GPS was available, cache local OSM facilities.
    if (_usingLiveGps) {
      _discoverAndCacheLiveFacilities();
    }

    // 4. Refine asynchronously with a 20s GPS fix timeout for indoor/rural fixes.
    setState(() => _locatingGps = true);
    try {
      final fresh = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!mounted) return;
      _originLat = fresh.latitude;
      _originLon = fresh.longitude;
      _usingLiveGps = true;
      await _refreshFacilitiesForOrigin();
      await _discoverAndCacheLiveFacilities();
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint('[NearestFacility] Live GPS fix unavailable: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _locatingGps = false);
      }
    }
  }

  List<NearbyFacility> get _filteredFacilities {
    return switch (_filter) {
      _FacilityFilter.all => _facilities,
      _FacilityFilter.hospitalClinic => _facilities
          .where(
            (f) =>
                f.type == FacilityType.hospital ||
                f.type == FacilityType.clinic,
          )
          .toList(),
      _FacilityFilter.pharmacy =>
        _facilities.where((f) => f.type == FacilityType.pharmacy).toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final isBangla = ref.watch(languageProvider).code == 'bn';
    final isEmergency =
        ref.watch(triageProvider).result?.level == TriageLevel.emergency;
    final visibleFacilities = _filteredFacilities;

    return Scaffold(
      appBar: const OutpostAppBar(showBackButton: true),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.xs),
              const Center(child: OfflineStatusBanner(compact: true)),
              const SizedBox(height: AppSpacing.md),

              Text(
                strings.facilityTitle,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                strings.facilitySubtitle,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),

              // Live OSM map when online, Offline Distance Radar when offline
              _FacilityMapHeader(
                mapController: _mapController,
                originLat: _originLat,
                originLon: _originLon,
                usingLiveGps: _usingLiveGps,
                locatingGps: _locatingGps,
                isOnline: _isOnline,
                facilities: visibleFacilities,
                strings: strings,
                isBangla: isBangla,
                onMapReady: () {
                  _mapReady = true;
                  _mapController.move(LatLng(_originLat, _originLon), 13.0);
                },
                onRefreshGps: () {
                  setState(() => _loading = true);
                  _loadFacilities(userInitiated: true);
                },
              ),

              const SizedBox(height: AppSpacing.md),

              // Facility type filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChipPill(
                      label: strings.filterAll,
                      selected: _filter == _FacilityFilter.all,
                      onTap: () => setState(() => _filter = _FacilityFilter.all),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    _FilterChipPill(
                      label: strings.filterHospitalClinic,
                      selected: _filter == _FacilityFilter.hospitalClinic,
                      onTap: () => setState(
                        () => _filter = _FacilityFilter.hospitalClinic,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    _FilterChipPill(
                      label: strings.filterPharmacy,
                      selected: _filter == _FacilityFilter.pharmacy,
                      onTap: () =>
                          setState(() => _filter = _FacilityFilter.pharmacy),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              if (isEmergency && _filter == _FacilityFilter.pharmacy) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.emergencyRedLight,
                    borderRadius: AppSpacing.cardBorderRadius,
                    border: Border.all(
                      color: AppColors.emergencyRed.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.emergencyRed,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          strings.emergencyPharmacyWarning,
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: AppColors.emergencyRed,
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Haversine-sorted facility list
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryTeal,
                        ),
                      )
                    : ListView.separated(
                        itemCount: visibleFacilities.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: AppSpacing.mdCompact),
                        itemBuilder: (context, index) {
                          final item = visibleFacilities[index];
                          return _FacilityCard(
                            item: item,
                            isBangla: isBangla,
                            strings: strings,
                          );
                        },
                      ),
              ),

              const SizedBox(height: AppSpacing.sm),
              ElevatedButton(
                onPressed: () {
                  ref.read(triageProvider.notifier).reset();
                  Navigator.of(context).pushNamedAndRemoveUntil(
                    AppRoutes.splash,
                    (route) => false,
                  );
                },
                child: Text(strings.startNewCheck),
              ),
              const SizedBox(height: AppSpacing.base),
            ],
          ),
        ),
      ),
    );
  }
}

class _FacilityMapHeader extends StatelessWidget {
  const _FacilityMapHeader({
    required this.mapController,
    required this.originLat,
    required this.originLon,
    required this.usingLiveGps,
    required this.locatingGps,
    required this.isOnline,
    required this.facilities,
    required this.strings,
    required this.isBangla,
    required this.onMapReady,
    required this.onRefreshGps,
  });

  final MapController mapController;
  final double originLat;
  final double originLon;
  final bool usingLiveGps;
  final bool locatingGps;
  final bool isOnline;
  final List<NearbyFacility> facilities;
  final AppStrings strings;
  final bool isBangla;
  final VoidCallback onMapReady;
  final VoidCallback onRefreshGps;

  @override
  Widget build(BuildContext context) {
    final center = LatLng(originLat, originLon);
    final markers = <Marker>[
      Marker(
        point: center,
        width: 34,
        height: 34,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.primaryTeal,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.surfaceWhite, width: 2.5),
          ),
          child: const Icon(
            Icons.my_location_rounded,
            size: 16,
            color: AppColors.surfaceWhite,
          ),
        ),
      ),
      ...facilities.take(6).map((f) {
        final pinColor = switch (f.type) {
          FacilityType.hospital => AppColors.emergencyRed,
          FacilityType.pharmacy => AppColors.clinicianTodayAmber,
          FacilityType.clinic => AppColors.primaryTeal,
        };
        return Marker(
          point: LatLng(f.lat, f.lon),
          width: 32,
          height: 32,
          child: Tooltip(
            message: isBangla ? f.nameBn : f.nameEn,
            child: Icon(
              Icons.location_on_rounded,
              color: pinColor,
              size: 30,
            ),
          ),
        );
      }),
    ];

    return ClipRRect(
      borderRadius: AppSpacing.cardBorderRadius,
      child: Container(
        height: 185,
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: AppSpacing.cardBorderRadius,
          border: Border.all(color: AppColors.outlineBorder),
        ),
        child: Stack(
          children: [
            if (isOnline)
              FlutterMap(
                mapController: mapController,
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: 12.5,
                  backgroundColor: AppColors.surfaceCard,
                  onMapReady: onMapReady,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.outpost.triage',
                  ),
                  MarkerLayer(markers: markers),
                ],
              )
            else
              _OfflineDistanceRadar(
                originLat: originLat,
                originLon: originLon,
                facilities: facilities.take(6).toList(),
                isBangla: isBangla,
              ),
            Positioned(
              left: AppSpacing.sm,
              bottom: AppSpacing.sm,
              child: InkWell(
                onTap: onRefreshGps,
                borderRadius: AppSpacing.badgeBorderRadius,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 4.0,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite.withValues(alpha: 0.94),
                    borderRadius: AppSpacing.badgeBorderRadius,
                    border: Border.all(color: AppColors.outlineBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        !isOnline
                            ? Icons.radar_rounded
                            : usingLiveGps
                                ? Icons.my_location_rounded
                                : Icons.location_off_rounded,
                        size: 14,
                        color: !isOnline || usingLiveGps
                            ? AppColors.primaryTeal
                            : AppColors.clinicianTodayAmber,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        !isOnline
                            ? (isBangla
                                ? 'অফলাইন দূরত্ব রাডার'
                                : 'Offline distance radar')
                            : locatingGps && !usingLiveGps
                                ? strings.locatingGpsLabel
                                : usingLiveGps
                                    ? strings.liveGpsMapLabel
                                    : strings.offlineMapPreview,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      if (locatingGps)
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.8,
                            color: AppColors.primaryTeal,
                          ),
                        )
                      else
                        const Icon(
                          Icons.refresh_rounded,
                          size: 13,
                          color: AppColors.primaryTeal,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pure-offline bearing & distance radar rendered when map tiles are unavailable.
class _OfflineDistanceRadar extends StatelessWidget {
  const _OfflineDistanceRadar({
    required this.originLat,
    required this.originLon,
    required this.facilities,
    required this.isBangla,
  });

  final double originLat;
  final double originLon;
  final List<NearbyFacility> facilities;
  final bool isBangla;

  @override
  Widget build(BuildContext context) {
    final maxKm = facilities.isEmpty
        ? 10.0
        : math.max(
            2.0,
            facilities
                .map((f) => f.distanceKm)
                .fold<double>(0.0, math.max),
          );

    return Container(
      color: AppColors.surfaceCard,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _RadarPainter(
                originLat: originLat,
                originLon: originLon,
                facilities: facilities,
                maxKm: maxKm,
              ),
            ),
          ),
          Positioned(
            right: AppSpacing.sm,
            top: AppSpacing.sm,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 3.0,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite.withValues(alpha: 0.92),
                borderRadius: AppSpacing.badgeBorderRadius,
                border: Border.all(color: AppColors.outlineBorder),
              ),
              child: Text(
                isBangla
                    ? 'সর্বোচ্চ ${maxKm.toStringAsFixed(1)} কি.মি.'
                    : 'Radius ${maxKm.toStringAsFixed(1)} km',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  const _RadarPainter({
    required this.originLat,
    required this.originLon,
    required this.facilities,
    required this.maxKm,
  });

  final double originLat;
  final double originLon;
  final List<NearbyFacility> facilities;
  final double maxKm;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = math.min(size.width, size.height) * 0.42;

    final ringPaint = Paint()
      ..color = AppColors.outlineBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // 3 concentric distance rings + subtle crosshairs
    for (final fraction in const [0.33, 0.66, 1.0]) {
      canvas.drawCircle(center, maxRadius * fraction, ringPaint);
    }
    canvas.drawLine(
      Offset(center.dx - maxRadius, center.dy),
      Offset(center.dx + maxRadius, center.dy),
      ringPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - maxRadius),
      Offset(center.dx, center.dy + maxRadius),
      ringPaint,
    );

    // Plot each nearby facility by geographic bearing & scaled distance
    final latRad1 = originLat * math.pi / 180.0;
    for (final f in facilities) {
      final dLon = (f.lon - originLon) * math.pi / 180.0;
      final latRad2 = f.lat * math.pi / 180.0;
      final y = math.sin(dLon) * math.cos(latRad2);
      final x = math.cos(latRad1) * math.sin(latRad2) -
          math.sin(latRad1) * math.cos(latRad2) * math.cos(dLon);
      final bearing = math.atan2(y, x); // 0 = North, clockwise

      final normDist = (f.distanceKm / maxKm).clamp(0.14, 0.96);
      final r = maxRadius * normDist;
      final dx = center.dx + r * math.sin(bearing);
      final dy = center.dy - r * math.cos(bearing);

      final pinColor = switch (f.type) {
        FacilityType.hospital => AppColors.emergencyRed,
        FacilityType.pharmacy => AppColors.clinicianTodayAmber,
        FacilityType.clinic => AppColors.primaryTeal,
      };
      canvas.drawCircle(
        Offset(dx, dy),
        6.0,
        Paint()..color = AppColors.surfaceWhite,
      );
      canvas.drawCircle(
        Offset(dx, dy),
        4.5,
        Paint()..color = pinColor,
      );
    }

    // Center user dot
    canvas.drawCircle(
      center,
      7.0,
      Paint()..color = AppColors.surfaceWhite,
    );
    canvas.drawCircle(
      center,
      5.0,
      Paint()..color = AppColors.primaryTeal,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) {
    return oldDelegate.originLat != originLat ||
        oldDelegate.originLon != originLon ||
        oldDelegate.maxKm != maxKm ||
        oldDelegate.facilities.length != facilities.length;
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primaryTeal,
      backgroundColor: AppColors.surfaceCard,
      labelStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: selected ? AppColors.surfaceWhite : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
      side: BorderSide(
        color: selected ? AppColors.primaryTeal : AppColors.outlineBorder,
      ),
    );
  }
}

class _FacilityCard extends StatelessWidget {
  const _FacilityCard({
    required this.item,
    required this.isBangla,
    required this.strings,
  });

  final NearbyFacility item;
  final bool isBangla;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final isHospital = item.type == FacilityType.hospital;
    final typeLabel = switch (item.type) {
      FacilityType.hospital => strings.facilityTypeHospital,
      FacilityType.clinic => strings.facilityTypeClinic,
      FacilityType.pharmacy => strings.facilityTypePharmacy,
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.cardBorderRadius,
        border: Border.all(color: AppColors.outlineBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.mdCompact),
            decoration: BoxDecoration(
              color: isHospital
                  ? AppColors.emergencyRedLight
                  : AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isHospital
                  ? Icons.local_hospital_rounded
                  : item.type == FacilityType.pharmacy
                      ? Icons.local_pharmacy_rounded
                      : Icons.medical_services_rounded,
              color: isHospital ? AppColors.emergencyRed : AppColors.primaryTeal,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isBangla ? item.nameBn : item.nameEn,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                if (item.address.trim().isNotEmpty)
                  Text(
                    item.address,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${item.distanceKm.toStringAsFixed(1)} km · ${item.travelTimeMin} ${strings.minutesShort}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.primaryTeal,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    Text(
                      '• $typeLabel',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton.filledTonal(
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primaryLight,
                  foregroundColor: AppColors.primaryTeal,
                ),
                icon: const Icon(Icons.directions_rounded, size: 20),
                tooltip: strings.directionsTooltip,
                onPressed: () async {
                  final geoUri = Uri.parse(
                    'geo:${item.lat},${item.lon}?q=${item.lat},${item.lon}(${Uri.encodeComponent(isBangla ? item.nameBn : item.nameEn)})',
                  );
                  final webUri = Uri.parse(
                    'https://www.google.com/maps/dir/?api=1&destination=${item.lat},${item.lon}',
                  );
                  var launched = false;
                  try {
                    launched = await launchUrl(
                      geoUri,
                      mode: LaunchMode.externalApplication,
                    );
                    if (!launched) {
                      launched = await launchUrl(
                        webUri,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  } on Object catch (error) {
                    if (kDebugMode) {
                      debugPrint(
                        '[NearestFacility] Directions launch failed: $error',
                      );
                    }
                    launched = false;
                  }
                  if (!launched && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(strings.directionsUnavailableNotice),
                      ),
                    );
                  }
                },
              ),
              if (item.phone.trim().isNotEmpty) ...[
                const SizedBox(width: 4),
                IconButton.filledTonal(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primaryLight,
                    foregroundColor: AppColors.primaryTeal,
                  ),
                  icon: const Icon(Icons.phone_rounded, size: 20),
                  tooltip: strings.callFacility,
                  onPressed: () async {
                    final displayName = isBangla ? item.nameBn : item.nameEn;
                    final uri = Uri(scheme: 'tel', path: item.phone);
                    var launched = false;
                    try {
                      launched = await launchUrl(uri);
                    } on Object catch (error) {
                      if (kDebugMode) {
                        debugPrint(
                          '[NearestFacility] Dialer launch failed: $error',
                        );
                      }
                      launched = false;
                    }
                    if (!launched && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            strings.callingFacilityNotice(
                              displayName,
                              item.phone,
                            ),
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
