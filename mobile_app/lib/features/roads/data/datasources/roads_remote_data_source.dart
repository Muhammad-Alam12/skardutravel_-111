import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';

import '../models/road_status_model.dart';

abstract class RoadsRemoteDataSource {
  Future<List<RoadStatusModel>> getRoads();
  Future<void> report(Map<String, dynamic> body);
}

class RoadsRemoteDataSourceImpl implements RoadsRemoteDataSource {
  RoadsRemoteDataSourceImpl(this._api);
  final ApiClient _api;

  @override
  Future<List<RoadStatusModel>> getRoads() async =>
      asMapList(await _api.get('/roads')).map(RoadStatusModel.fromJson).toList();

  @override
  Future<void> report(Map<String, dynamic> body) async => _api.post('/roads/report', body: body);
}
