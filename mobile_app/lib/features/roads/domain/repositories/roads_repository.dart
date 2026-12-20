import 'package:skardu_travel/core/utils/result.dart';

import '../entities/road_status.dart';

class RoadReport {
  final String roadName;
  final String status;
  final String note;
  final double? lat;
  final double? lng;
  const RoadReport({required this.roadName, required this.status, this.note = '', this.lat, this.lng});

  Map<String, dynamic> toJson() => {
        'road_name': roadName,
        'status': status,
        'note': note,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
      };
}

abstract class RoadsRepository {
  Future<Result<List<RoadStatus>>> getRoads();
  Future<Result<void>> report(RoadReport report);
}
