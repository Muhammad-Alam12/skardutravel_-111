import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/booking.dart';
import '../models/booking_model.dart';

abstract class BookingsRemoteDataSource {
  Future<BookingModel> create(Map<String, dynamic> body);
  Future<List<BookingModel>> mine();
  Future<List<BookingModel>> partner();
  Future<BookingModel> get(int id);
  Future<BookingModel> action(int id, String action);
  Future<BookingModel> checkIn(String code);
  Future<BookingModel> paymentProof(int id, String url);
  Future<Promo> promo(String code);
  Future<Map<String, dynamic>> openDispute(int bookingId, String reason);
  Future<List<Map<String, dynamic>>> disputes(int bookingId);
}

class BookingsRemoteDataSourceImpl implements BookingsRemoteDataSource {
  BookingsRemoteDataSourceImpl(this._api);
  final ApiClient _api;

  BookingModel _one(dynamic r) => BookingModel.fromJson(asMap(r));

  @override
  Future<BookingModel> create(Map<String, dynamic> body) async => _one(await _api.post('/bookings', body: body));

  @override
  Future<List<BookingModel>> mine() async => asMapList(await _api.get('/bookings/mine')).map(BookingModel.fromJson).toList();

  @override
  Future<List<BookingModel>> partner() async =>
      asMapList(await _api.get('/bookings/partner')).map(BookingModel.fromJson).toList();

  @override
  Future<BookingModel> get(int id) async => _one(await _api.get('/bookings/$id'));

  /// action: cancel | confirm | reject | complete | mark-paid
  @override
  Future<BookingModel> action(int id, String action) async => _one(await _api.post('/bookings/$id/$action'));

  @override
  Future<BookingModel> checkIn(String code) async => _one(await _api.post('/bookings/check-in', body: {'code': code}));

  @override
  Future<BookingModel> paymentProof(int id, String url) async =>
      _one(await _api.post('/bookings/$id/payment-proof', body: {'url': url}));

  @override
  Future<Promo> promo(String code) async =>
      BookingModel.promoFromJson(asMap(await _api.get('/promo/${Uri.encodeComponent(code)}')));

  @override
  Future<Map<String, dynamic>> openDispute(int bookingId, String reason) async =>
      asMap(await _api.post('/disputes', body: {'booking_id': bookingId, 'reason': reason}));

  @override
  Future<List<Map<String, dynamic>>> disputes(int bookingId) async => asMapList(await _api.get('/bookings/$bookingId/disputes'));
}
