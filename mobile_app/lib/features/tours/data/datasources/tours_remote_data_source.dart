import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';

import '../models/tour_model.dart';

abstract class ToursRemoteDataSource {
  Future<List<TourModel>> tours({String? q, String? kind, int? trekId});
  Future<TourModel> tour(int id);
  Future<List<TrekModel>> treks({int? regionId, String? difficulty, String? q});
  Future<TrekModel> trek(int id);
  Future<List<TourModel>> myTours();
  Future<TourModel> createTour(Map<String, dynamic> body);
  Future<TourModel> updateTour(int id, Map<String, dynamic> body);
}

class ToursRemoteDataSourceImpl implements ToursRemoteDataSource {
  ToursRemoteDataSourceImpl(this._api);
  final ApiClient _api;

  @override
  Future<List<TourModel>> tours({String? q, String? kind, int? trekId}) async =>
      asMapList(await _api.get('/tours', query: {'q': q, 'kind': kind, 'trek_id': trekId})).map(TourModel.fromJson).toList();

  @override
  Future<TourModel> tour(int id) async => TourModel.fromJson(asMap(await _api.get('/tours/$id')));

  @override
  Future<List<TrekModel>> treks({int? regionId, String? difficulty, String? q}) async =>
      asMapList(await _api.get('/treks', query: {'region_id': regionId, 'difficulty': difficulty, 'q': q}))
          .map(TrekModel.fromJson)
          .toList();

  @override
  Future<TrekModel> trek(int id) async => TrekModel.fromJson(asMap(await _api.get('/treks/$id')));

  @override
  Future<List<TourModel>> myTours() async => asMapList(await _api.get('/tours/mine')).map(TourModel.fromJson).toList();

  @override
  Future<TourModel> createTour(Map<String, dynamic> body) async => TourModel.fromJson(asMap(await _api.post('/tours', body: body)));

  @override
  Future<TourModel> updateTour(int id, Map<String, dynamic> body) async =>
      TourModel.fromJson(asMap(await _api.patch('/tours/$id', body: body)));
}
