import 'dart:io';

import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/features/hotels/data/models/hotel_model.dart';
import 'package:skardu_travel/features/places/data/models/place_model.dart';

import '../../domain/entities/new_place.dart';

/// Places added by travelers: /places/submit, /places/mine, PATCH/DELETE /places/{id}.
class MyPlacesRemoteDataSource {
  MyPlacesRemoteDataSource(this._api);
  final ApiClient _api;

  Future<PlaceModel> submit(Map<String, dynamic> body) async =>
      PlaceModel.fromJson(asMap(await _api.post('/places/submit', body: body)));

  Future<List<PlaceModel>> mine() async => asMapList(await _api.get('/places/mine')).map(PlaceModel.fromJson).toList();

  Future<PlaceModel> update(int id, Map<String, dynamic> body) async =>
      PlaceModel.fromJson(asMap(await _api.patch('/places/$id', body: body)));

  Future<void> delete(int id) async => _api.delete('/places/$id');

  Future<NearbyEverything> nearbyEverything(double lat, double lng, double radiusKm) async {
    final j = asMap(await _api.get('/nearby/everything', query: {'lat': lat, 'lng': lng, 'radius_km': radiusKm}));
    return NearbyEverything(
      places: asMapList(j['places']).map(PlaceModel.fromJson).toList(),
      hotels: asMapList(j['hotels']).map(HotelModel.fromJson).toList(),
    );
  }

  Future<String> upload(File file) => _api.upload(file);
}
