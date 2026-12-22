import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';

class ExploreRemoteDataSource {
  ExploreRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<Map<String, dynamic>>> destinations(int? month) async =>
      asMapList(await _api.get('/destinations', query: {if (month != null) 'month': month}));

  Future<Map<String, dynamic>> suggest(Map<String, dynamic> query) async =>
      asMap(await _api.get('/itinerary/suggest', query: query));

  Future<Map<String, dynamic>> save(Map<String, dynamic> body) async =>
      asMap(await _api.post('/itinerary/save', body: body));

  Future<Map<String, dynamic>> currency(String base) async =>
      asMap(await _api.get('/currency', query: {'base': base}));

  Future<Map<String, dynamic>> flights() async => asMap(await _api.get('/flights/conditions'));

  Future<Map<String, dynamic>> ask(String message) async =>
      asMap(await _api.post('/assistant', body: {'message': message}));
}
