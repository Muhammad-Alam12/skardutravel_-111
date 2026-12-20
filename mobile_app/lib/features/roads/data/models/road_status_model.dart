import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/road_status.dart';

class RoadStatusModel extends RoadStatus {
  const RoadStatusModel({
    required super.id,
    required super.roadName,
    required super.status,
    super.note,
    super.lat,
    super.lng,
    super.updatedAt,
  });

  factory RoadStatusModel.fromJson(Map<String, dynamic> j) => RoadStatusModel(
        id: asInt(j['id']),
        roadName: asString(j['road_name']),
        status: asString(j['status'], 'open'),
        note: asStringOrNull(j['note']),
        lat: asDoubleOrNull(j['lat']),
        lng: asDoubleOrNull(j['lng']),
        updatedAt: asDateTime(j['updated_at']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'road_name': roadName,
        'status': status,
        'note': note,
        'lat': lat,
        'lng': lng,
        'updated_at': updatedAt?.toIso8601String(),
      };
}
