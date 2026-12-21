import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';

import '../models/hotel_model.dart';

abstract class HotelsRemoteDataSource {
  Future<List<HotelModel>> getHotels(Map<String, dynamic> query);
  Future<HotelModel> getHotel(int id, Map<String, dynamic> query);
  Future<List<HotelModel>> myHotels();
  Future<HotelModel> createHotel(Map<String, dynamic> body);
  Future<HotelModel> updateHotel(int id, Map<String, dynamic> body);
  Future<void> addRoom(int hotelId, Map<String, dynamic> body);
  Future<void> updateRoom(int roomId, Map<String, dynamic> body);
  Future<void> deleteRoom(int roomId);
  Future<void> blockRoom(int roomId, Map<String, dynamic> body);
  Future<List<Map<String, dynamic>>> roomCalendar(int roomId, String start, int days);
}

class HotelsRemoteDataSourceImpl implements HotelsRemoteDataSource {
  HotelsRemoteDataSourceImpl(this._api);
  final ApiClient _api;

  @override
  Future<List<HotelModel>> getHotels(Map<String, dynamic> query) async =>
      asMapList(await _api.get('/hotels', query: query)).map(HotelModel.fromJson).toList();

  @override
  Future<HotelModel> getHotel(int id, Map<String, dynamic> query) async =>
      HotelModel.fromJson(asMap(await _api.get('/hotels/$id', query: query)));

  @override
  Future<List<HotelModel>> myHotels() async =>
      asMapList(await _api.get('/hotels/mine')).map(HotelModel.fromJson).toList();

  @override
  Future<HotelModel> createHotel(Map<String, dynamic> body) async =>
      HotelModel.fromJson(asMap(await _api.post('/hotels', body: body)));

  @override
  Future<HotelModel> updateHotel(int id, Map<String, dynamic> body) async =>
      HotelModel.fromJson(asMap(await _api.patch('/hotels/$id', body: body)));

  @override
  Future<void> addRoom(int hotelId, Map<String, dynamic> body) async => _api.post('/hotels/$hotelId/rooms', body: body);

  @override
  Future<void> updateRoom(int roomId, Map<String, dynamic> body) async => _api.patch('/rooms/$roomId', body: body);

  @override
  Future<void> deleteRoom(int roomId) async => _api.delete('/rooms/$roomId');

  @override
  Future<void> blockRoom(int roomId, Map<String, dynamic> body) async => _api.post('/rooms/$roomId/block', body: body);

  @override
  Future<List<Map<String, dynamic>>> roomCalendar(int roomId, String start, int days) async =>
      asMapList(await _api.get('/rooms/$roomId/calendar', query: {'start': start, 'days': days}));
}
