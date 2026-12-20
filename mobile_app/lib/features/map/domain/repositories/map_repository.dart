import 'package:skardu_travel/core/utils/result.dart';

import '../entities/map_entities.dart';

abstract class MapRepository {
  Future<Result<List<Region>>> regions();
  Future<Result<SyncSummary>> sync({int? regionId, bool full = false});
  Future<Result<RouteResult>> route(double fromLat, double fromLng, double toLat, double toLng);
  Future<Result<List<GeoPoint>>> geocode(String q);
}
