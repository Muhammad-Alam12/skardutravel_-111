import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/place.dart';

class PlaceModel extends Place {
  const PlaceModel({
    required super.id,
    required super.name,
    required super.category,
    required super.lat,
    required super.lng,
    super.nameUr,
    super.description,
    super.regionId,
    super.photos,
    super.tags,
    super.isFeatured,
    super.distanceKm,
  });

  factory PlaceModel.fromJson(Map<String, dynamic> j) => PlaceModel(
        id: asInt(j['id']),
        name: asString(j['name']),
        nameUr: asStringOrNull(j['name_ur']),
        category: asString(j['category'], 'place'),
        description: asStringOrNull(j['description']),
        lat: asDouble(j['lat']),
        lng: asDouble(j['lng']),
        regionId: asIntOrNull(j['region_id']),
        photos: asStringList(j['photos']),
        tags: asMap(j['tags']),
        isFeatured: asBool(j['is_featured']),
        distanceKm: asDoubleOrNull(j['distance_km']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'name_ur': nameUr,
        'category': category,
        'description': description,
        'lat': lat,
        'lng': lng,
        'region_id': regionId,
        'photos': photos,
        'tags': tags,
        'is_featured': isFeatured,
        'distance_km': distanceKm,
      };

  static PlaceSeason seasonFromJson(Map<String, dynamic> j) => PlaceSeason(
        bestMonths: asStringList(j['best_months']).map((e) => int.tryParse(e) ?? 0).where((m) => m > 0).toList(),
        note: asStringOrNull(j['note']),
        openNow: asBool(j['open_now'], true),
      );
}
