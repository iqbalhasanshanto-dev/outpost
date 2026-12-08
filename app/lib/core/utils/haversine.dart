import 'dart:math' as math;

/// Rural Bangladesh transport modes used to estimate offline travel duration.
enum TravelMode {
  /// Walking on foot (~4.5 km/h).
  walking(4.5),

  /// Local van-rickshaw / battery auto (~12 km/h).
  vanRickshaw(12.0),

  /// Motorbike / CNG (~28 km/h).
  motorbike(28.0);

  const TravelMode(this.speedKmPerHour);

  /// Average rural transit speed in kilometers per hour.
  final double speedKmPerHour;
}

/// Offline great-circle distance and travel-time utility using the Haversine formula.
abstract final class Haversine {
  /// Mean Earth radius in kilometers.
  static const double _earthRadiusKm = 6371.0;

  /// Computes great-circle distance in kilometers between two WGS84 coordinates.
  static double distanceKm({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);

    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.pow(math.sin(dLon / 2), 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  /// Estimates transit time in whole minutes for [distanceKm] using [mode].
  static int estimateTravelMinutes({
    required double distanceKm,
    TravelMode mode = TravelMode.vanRickshaw,
  }) {
    if (distanceKm <= 0) return 0;
    final minutes = (distanceKm / mode.speedKmPerHour) * 60.0;
    return math.max(1, minutes.round());
  }

  static double _toRadians(double degrees) => degrees * (math.pi / 180.0);
}
