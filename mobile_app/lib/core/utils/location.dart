import 'package:geolocator/geolocator.dart';

/// Location helper: asks permission, returns null instead of throwing.
class LocationHelper {
  LocationHelper._();

  /// Skardu city centre, used when GPS is not available.
  static const double skarduLat = 35.2971;
  static const double skarduLng = 75.6333;

  static Future<bool> ensurePermission() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return false;
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      return p == LocationPermission.always || p == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  static Future<Position?> current() async {
    try {
      if (!await ensurePermission()) return await Geolocator.getLastKnownPosition();
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
      );
    } catch (_) {
      try {
        return await Geolocator.getLastKnownPosition();
      } catch (_) {
        return null;
      }
    }
  }

  static Stream<Position> stream({int distanceFilter = 25}) => Geolocator.getPositionStream(
        locationSettings: LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: distanceFilter),
      );
}
