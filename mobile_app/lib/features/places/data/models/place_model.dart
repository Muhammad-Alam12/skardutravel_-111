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
    super.approval,
    super.submittedById,
    super.address,
    super.entryFee,
    super.openingHours,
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
        approval: asString(j['approval'], 'approved'),
        submittedById: asIntOrNull(j['submitted_by_id']),
        address: asStringOrNull(j['address']),
        entryFee: asDoubleOrNull(j['entry_fee']),
        openingHours: asStringOrNull(j['opening_hours']),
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
        'approval': approval,
        'submitted_by_id': submittedById,
        'address': address,
        'entry_fee': entryFee,
        'opening_hours': openingHours,
      };

  static PlaceSeason seasonFromJson(Map<String, dynamic> j) => PlaceSeason(
        bestMonths: asStringList(j['best_months']).map((e) => int.tryParse(e) ?? 0).where((m) => m > 0).toList(),
        note: asStringOrNull(j['note']),
        openNow: asBool(j['open_now'], true),
      );
}
