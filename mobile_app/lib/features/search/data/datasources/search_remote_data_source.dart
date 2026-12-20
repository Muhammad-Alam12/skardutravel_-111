import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';

class SearchRemoteDataSource {
  SearchRemoteDataSource(this._api);
  final ApiClient _api;

  Future<Map<String, dynamic>> search(String q, {double? lat, double? lng}) async =>
      asMap(await _api.get('/search', query: {'q': q, 'lat': lat, 'lng': lng}));

  Future<List<String>> trending() async => asStringList(await _api.get('/search/trending'));
}
