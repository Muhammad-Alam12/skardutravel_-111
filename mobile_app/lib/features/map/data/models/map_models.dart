import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/map_entities.dart';

class RegionModel extends Region {
  const RegionModel({
    required super.id,
    required super.name,
    required super.slug,
    required super.minLat,
    required super.minLng,
    required super.maxLat,
    required super.maxLng,
    super.packUrl,
    super.packSizeMb,
    super.packVersion,
  });

  factory RegionModel.fromJson(Map<String, dynamic> j) => RegionModel(
        id: asInt(j['id']),
        name: asString(j['name']),
        slug: asString(j['slug']),
        minLat: asDouble(j['min_lat']),
        minLng: asDouble(j['min_lng']),
        maxLat: asDouble(j['max_lat']),
        maxLng: asDouble(j['max_lng']),
        packUrl: asStringOrNull(j['pack_url']),
        packSizeMb: asDoubleOrNull(j['pack_size_mb']),
        packVersion: asInt(j['pack_version'], 1),
      );
}

RouteResult routeFromJson(Map<String, dynamic> j) => RouteResult(
      distanceKm: asDouble(j['distance_km']),
      durationMin: asDouble(j['duration_min']),
      geometry: (j['geometry'] is List ? j['geometry'] as List : const [])
          .whereType<List>()
          .where((p) => p.length >= 2)
          .map((p) => [asDouble(p[0]), asDouble(p[1])])
          .toList(),
    );

GeoPoint geoPointFromJson(Map<String, dynamic> j) =>
    GeoPoint(name: asString(j['name'] ?? j['display_name']), lat: asDouble(j['lat']), lng: asDouble(j['lng'] ?? j['lon']));
