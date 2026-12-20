import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/planned_trip.dart';
import '../models/planner_models.dart';

class PlannerRemoteDataSource {
  PlannerRemoteDataSource(this._api);
  final ApiClient _api;

  PlannedTrip _one(dynamic r) => PlannerMapper.trip(asMap(r));

  /// Raw JSON so the repository can cache it for offline viewing.
  Future<List<Map<String, dynamic>>> tripsRaw() async => asMapList(await _api.get('/trips'));
  Future<PlannedTrip> trip(int id) async => _one(await _api.get('/trips/$id'));
  Future<PlannedTrip> create(Map<String, dynamic> body) async => _one(await _api.post('/trips', body: body));
  Future<PlannedTrip> update(int id, Map<String, dynamic> body) async => _one(await _api.patch('/trips/$id', body: body));
  Future<void> delete(int id) async => _api.delete('/trips/$id');
  Future<PlannedTrip> addItem(int id, Map<String, dynamic> body) async => _one(await _api.post('/trips/$id/items', body: body));
  Future<PlannedTrip> deleteItem(int id, int itemId) async => _one(await _api.delete('/trips/$id/items/$itemId'));
  Future<PlannedTrip> addMember(int id, String emailOrPhone) async =>
      _one(await _api.post('/trips/$id/members', body: {'email_or_phone': emailOrPhone}));
  Future<PlannedTrip> addExpense(int id, Map<String, dynamic> body) async =>
      _one(await _api.post('/trips/$id/expenses', body: body));
  Future<TripSplit> split(int id) async => PlannerMapper.split(asMap(await _api.get('/trips/$id/split')));
}
