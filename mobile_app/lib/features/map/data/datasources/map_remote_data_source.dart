import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/map_entities.dart';
import '../models/map_models.dart';

abstract class MapRemoteDataSource {
  Future<List<RegionModel>> regions();
  Future<Map<String, dynamic>> sync({String? since, int? regionId});
  Future<RouteResult> route(double fromLat, double fromLng, double toLat, double toLng);
  Future<List<GeoPoint>> geocode(String q);
}

class MapRemoteDataSourceImpl implements MapRemoteDataSource {
  MapRemoteDataSourceImpl(this._api);
  final ApiClient _api;

  @override
  Future<List<RegionModel>> regions() async => asMapList(await _api.get('/regions')).map(RegionModel.fromJson).toList();

  @override
  Future<Map<String, dynamic>> sync({String? since, int? regionId}) async =>
      asMap(await _api.get('/sync', query: {'since': since, 'region_id': regionId}));

  @override
  Future<RouteResult> route(double fromLat, double fromLng, double toLat, double toLng) async => routeFromJson(asMap(
      await _api.get('/route', query: {'from_lat': fromLat, 'from_lng': fromLng, 'to_lat': toLat, 'to_lng': toLng})));

  @override
  Future<List<GeoPoint>> geocode(String q) async =>
      asMapList(await _api.get('/geocode', query: {'q': q})).map(geoPointFromJson).toList();
}
