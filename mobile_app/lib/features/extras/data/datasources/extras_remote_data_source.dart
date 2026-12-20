import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';

/// Raw calls for the travel tools. Returns decoded JSON; the repository maps it.
class ExtrasRemoteDataSource {
  ExtrasRemoteDataSource(this._api);
  final ApiClient _api;

  Future<Map<String, dynamic>> weather(double lat, double lng) async =>
      asMap(await _api.get('/weather', query: {'lat': lat, 'lng': lng}));

  Future<Map<String, dynamic>> emergency(double? lat, double? lng) async =>
      asMap(await _api.get('/emergency', query: {'lat': lat, 'lng': lng}));

  Future<Map<String, dynamic>> createShare(int? bookingId, int hours) async =>
      asMap(await _api.post('/share', body: {if (bookingId != null) 'booking_id': bookingId, 'hours': hours}));

  Future<void> pushShareLocation(String token, double lat, double lng) async =>
      _api.post('/share/$token/location', body: {'lat': lat, 'lng': lng});

  Future<List<Map<String, dynamic>>> guides() async => asMapList(await _api.get('/guides'));

  Future<Map<String, dynamic>> guide(String slug) async => asMap(await _api.get('/guides/$slug'));

  Future<Map<String, dynamic>> budget(Map<String, dynamic> body) async => asMap(await _api.post('/budget', body: body));

  Future<Map<String, dynamic>> packing(String season, String activity) async =>
      asMap(await _api.get('/packing', query: {'season': season, 'activity': activity}));

  Future<Map<String, dynamic>> fuel(double fromLat, double fromLng, double toLat, double toLng) async => asMap(
      await _api.get('/route/fuel', query: {'from_lat': fromLat, 'from_lng': fromLng, 'to_lat': toLat, 'to_lng': toLng}));

  Future<List<Map<String, dynamic>>> posts(int placeId) async => asMapList(await _api.get('/places/$placeId/posts'));

  Future<void> addPost(int placeId, Map<String, dynamic> body) async => _api.post('/places/$placeId/posts', body: body);

  Future<List<Map<String, dynamic>>> events(int? month) async => asMapList(await _api.get('/events', query: {'month': month}));

  Future<List<Map<String, dynamic>>> phrasebook() async => asMapList(await _api.get('/phrasebook'));

  Future<Map<String, dynamic>> referral() async => asMap(await _api.get('/referral'));

  Future<List<Map<String, dynamic>>> lostFound() async => asMapList(await _api.get('/lost-found'));

  Future<void> addLostFound(Map<String, dynamic> body) async => _api.post('/lost-found', body: body);

  Future<void> resolveLostFound(int id) async => _api.post('/lost-found/$id/resolve');

  Future<Map<String, dynamic>> sos(double lat, double lng, String? message) async =>
      asMap(await _api.post('/sos', body: {'lat': lat, 'lng': lng, if (message != null && message.isNotEmpty) 'message': message}));
}
