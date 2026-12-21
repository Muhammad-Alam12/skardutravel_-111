import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';

/// Raw calls to /api/admin/*. Returns decoded JSON; the repository maps it.
class AdminRemoteDataSource {
  AdminRemoteDataSource(this._api);
  final ApiClient _api;

  Future<Map<String, dynamic>> dashboard() async => asMap(await _api.get('/admin/dashboard'));
  Future<Map<String, dynamic>> analytics() async => asMap(await _api.get('/admin/analytics'));

  Future<List<Map<String, dynamic>>> pending(String kind) async => asMapList(await _api.get('/admin/pending/$kind'));
  Future<void> decide(String kind, int id, String status) async =>
      _api.post('/admin/approve/$kind/$id', body: {'status': status});

  Future<List<Map<String, dynamic>>> list(String kind, {String? q}) async =>
      asMapList(await _api.get('/admin/list/$kind', query: {'q': q}));
  Future<void> delete(String kind, int id) async => _api.delete('/admin/manage/$kind/$id');

  Future<Map<String, dynamic>> createHotel(Map<String, dynamic> body) async => asMap(await _api.post('/admin/hotels', body: body));
  Future<Map<String, dynamic>> updateHotel(int id, Map<String, dynamic> body) async =>
      asMap(await _api.patch('/admin/hotels/$id', body: body));
  Future<void> addRoom(int hotelId, Map<String, dynamic> body) async => _api.post('/admin/hotels/$hotelId/rooms', body: body);
  Future<void> updateRoom(int roomId, Map<String, dynamic> body) async => _api.patch('/admin/rooms/$roomId', body: body);
  Future<void> createVehicle(Map<String, dynamic> body) async => _api.post('/admin/vehicles', body: body);
  Future<void> updateVehicle(int id, Map<String, dynamic> body) async => _api.patch('/admin/vehicles/$id', body: body);
  Future<void> createRoute(Map<String, dynamic> body) async => _api.post('/admin/fixed-routes', body: body);
  Future<void> createTour(Map<String, dynamic> body) async => _api.post('/admin/tours', body: body);
  Future<void> updateTour(int id, Map<String, dynamic> body) async => _api.patch('/admin/tours/$id', body: body);
  Future<void> updatePlace(int id, Map<String, dynamic> body) async => _api.patch('/admin/places-edit/$id', body: body);

  Future<List<Map<String, dynamic>>> users({String? q, String? role}) async =>
      asMapList(await _api.get('/admin/users', query: {'q': q, 'role': role}));
  Future<Map<String, dynamic>> updateUser(int id, Map<String, dynamic> body) async =>
      asMap(await _api.patch('/admin/users/$id', body: body));
  Future<Map<String, dynamic>> createUser(Map<String, dynamic> body) async => asMap(await _api.post('/admin/users', body: body));
  Future<void> deleteUser(int id) async => _api.delete('/admin/users/$id');

  Future<List<Map<String, dynamic>>> promos() async => asMapList(await _api.get('/admin/promo'));
  Future<void> createPromo(Map<String, dynamic> body) async => _api.post('/admin/promo', body: body);
  Future<Map<String, dynamic>> broadcast(Map<String, dynamic> body) async => asMap(await _api.post('/admin/notify', body: body));
  Future<void> createEvent(Map<String, dynamic> body) async => _api.post('/admin/events', body: body);
  Future<void> createGuide(Map<String, dynamic> body) async => _api.post('/admin/guides', body: body);

  // safety & money
  Future<List<Map<String, dynamic>>> sos() async => asMapList(await _api.get('/admin/sos'));
  Future<void> sosHandled(int id) async => _api.post('/admin/sos/$id/handled');
  Future<List<Map<String, dynamic>>> disputes() async => asMapList(await _api.get('/admin/disputes'));
  Future<Map<String, dynamic>> resolveDispute(int id, String status, String resolution) async =>
      asMap(await _api.post('/admin/disputes/$id/resolve', body: {'status': status, 'resolution': resolution}));
  Future<List<Map<String, dynamic>>> payouts() async => asMapList(await _api.get('/admin/reports/payouts'));
  Future<Map<String, dynamic>> markPayoutPaid(int partnerId, {String? note}) async =>
      asMap(await _api.post('/admin/payouts/$partnerId/paid', body: {'note': note}));
  Future<List<Map<String, dynamic>>> payoutHistory() async => asMapList(await _api.get('/admin/payouts'));
  Future<List<Map<String, dynamic>>> bookings({String? status}) async =>
      asMapList(await _api.get('/admin/bookings', query: {'status': status}));
}
