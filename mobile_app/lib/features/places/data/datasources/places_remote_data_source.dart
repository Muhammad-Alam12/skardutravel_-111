import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/place.dart';
import '../models/place_model.dart';

class PlaceQuery {
  final String? q;
  final String? category;
  final int? regionId;
  final double? lat;
  final double? lng;
  final double? radiusKm;
  final int limit;
  final int offset;

  const PlaceQuery({this.q, this.category, this.regionId, this.lat, this.lng, this.radiusKm, this.limit = 50, this.offset = 0});

  Map<String, dynamic> toQuery() => {
        'q': q,
        'category': category,
        'region_id': regionId,
        'lat': lat,
        'lng': lng,
        'radius_km': radiusKm,
        'limit': limit,
        'offset': offset,
      };
}

abstract class PlacesRemoteDataSource {
  Future<List<PlaceModel>> getPlaces(PlaceQuery query);
  Future<PlaceModel> getPlace(int id);
  Future<List<String>> categories();
  Future<PlaceSeason> season(int id);
}

class PlacesRemoteDataSourceImpl implements PlacesRemoteDataSource {
  PlacesRemoteDataSourceImpl(this._api);
  final ApiClient _api;

  @override
  Future<List<PlaceModel>> getPlaces(PlaceQuery query) async =>
      asMapList(await _api.get('/places', query: query.toQuery())).map(PlaceModel.fromJson).toList();

  @override
  Future<PlaceModel> getPlace(int id) async => PlaceModel.fromJson(asMap(await _api.get('/places/$id')));

  @override
  Future<List<String>> categories() async => asStringList(await _api.get('/places/categories'));

  @override
  Future<PlaceSeason> season(int id) async => PlaceModel.seasonFromJson(asMap(await _api.get('/places/$id/season')));
}
