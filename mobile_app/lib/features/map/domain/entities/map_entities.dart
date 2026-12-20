class GeoPoint {
  final String name;
  final double lat;
  final double lng;
  const GeoPoint({required this.name, required this.lat, required this.lng});
}

class Region {
  final int id;
  final String name;
  final String slug;
  final double minLat;
  final double minLng;
  final double maxLat;
  final double maxLng;
  final String? packUrl;
  final double? packSizeMb;
  final int packVersion;

  const Region({
    required this.id,
    required this.name,
    required this.slug,
    required this.minLat,
    required this.minLng,
    required this.maxLat,
    required this.maxLng,
    this.packUrl,
    this.packSizeMb,
    this.packVersion = 1,
  });

  double get centerLat => (minLat + maxLat) / 2;
  double get centerLng => (minLng + maxLng) / 2;
}

class RouteResult {
  final double distanceKm;
  final double durationMin;
  final List<List<double>> geometry; // [[lat, lng], ...]
  const RouteResult({required this.distanceKm, required this.durationMin, required this.geometry});
}

class SyncSummary {
  final String serverTime;
  final int places;
  final int hotels;
  final int treks;
  final int tours;
  final int roads;
  const SyncSummary({required this.serverTime, this.places = 0, this.hotels = 0, this.treks = 0, this.tours = 0, this.roads = 0});
}
