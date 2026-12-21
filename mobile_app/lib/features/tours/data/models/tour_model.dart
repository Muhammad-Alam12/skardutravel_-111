import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/tour.dart';

class TourModel extends Tour {
  const TourModel({
    required super.id,
    required super.title,
    super.guideId,
    super.guideName,
    super.kind,
    super.description,
    super.days,
    super.pricePerPerson,
    super.maxGroup,
    super.languages,
    super.photos,
    super.ratingAvg,
    super.ratingCount,
    super.trekId,
    super.badges,
    super.approval,
  });

  factory TourModel.fromJson(Map<String, dynamic> j) => TourModel(
        id: asInt(j['id']),
        guideId: asIntOrNull(j['guide_id']),
        guideName: asStringOrNull(j['guide_name']),
        title: asString(j['title']),
        kind: asString(j['kind'], 'tour'),
        description: asStringOrNull(j['description']),
        days: asInt(j['days'], 1),
        pricePerPerson: asDouble(j['price_per_person']),
        maxGroup: asInt(j['max_group'], 10),
        languages: asStringList(j['languages']),
        photos: asStringList(j['photos']),
        ratingAvg: asDouble(j['rating_avg']),
        ratingCount: asInt(j['rating_count']),
        trekId: asIntOrNull(j['trek_id']),
        badges: asStringList(j['badges']),
        approval: asString(j['approval'], 'approved'),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'guide_id': guideId,
        'guide_name': guideName,
        'title': title,
        'kind': kind,
        'description': description,
        'days': days,
        'price_per_person': pricePerPerson,
        'max_group': maxGroup,
        'languages': languages,
        'photos': photos,
        'rating_avg': ratingAvg,
        'rating_count': ratingCount,
        'trek_id': trekId,
        'badges': badges,
        'approval': approval,
      };
}

class TrekModel extends Trek {
  const TrekModel({
    required super.id,
    required super.name,
    super.regionId,
    super.difficulty,
    super.days,
    super.maxAltitudeM,
    super.distanceKm,
    super.description,
    super.photos,
    super.lat,
    super.lng,
    super.bestSeason,
  });

  factory TrekModel.fromJson(Map<String, dynamic> j) => TrekModel(
        id: asInt(j['id']),
        name: asString(j['name'] ?? j['title']),
        regionId: asIntOrNull(j['region_id']),
        difficulty: asString(j['difficulty'], 'moderate'),
        days: asInt(j['days'] ?? j['duration_days'], 1),
        maxAltitudeM: asIntOrNull(j['max_altitude_m']),
        distanceKm: asDoubleOrNull(j['distance_km'] ?? j['length_km']),
        description: asStringOrNull(j['description']),
        photos: asStringList(j['photos']),
        lat: asDoubleOrNull(j['lat'] ?? j['start_lat']),
        lng: asDoubleOrNull(j['lng'] ?? j['start_lng']),
        bestSeason: asStringOrNull(j['best_season']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'region_id': regionId,
        'difficulty': difficulty,
        'days': days,
        'max_altitude_m': maxAltitudeM,
        'distance_km': distanceKm,
        'description': description,
        'photos': photos,
        'lat': lat,
        'lng': lng,
        'best_season': bestSeason,
      };
}
