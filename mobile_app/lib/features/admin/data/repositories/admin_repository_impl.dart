import 'package:skardu_travel/features/bookings/data/models/booking_model.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../../domain/entities/admin_entities.dart';
import '../../domain/repositories/admin_repository.dart';
import '../datasources/admin_remote_data_source.dart';

class AdminRepositoryImpl implements AdminRepository {
  AdminRepositoryImpl(this._remote);
  final AdminRemoteDataSource _remote;

  @override
  Future<Result<AdminDashboard>> dashboard() => guard(() async => AdminDashboard.fromJson(await _remote.dashboard()));

  @override
  Future<Result<AdminAnalytics>> analytics() => guard(() async => AdminAnalytics.fromJson(await _remote.analytics()));

  @override
  Future<Result<List<AdminItem>>> pending(String kind) =>
      guard(() async => (await _remote.pending(kind)).map((j) => AdminItem.fromJson(kind, j)).toList());

  @override
  Future<Result<void>> decide(String kind, int id, String status) => guard(() => _remote.decide(kind, id, status));

  @override
  Future<Result<List<AdminItem>>> list(String kind, {String? q}) =>
      guard(() async => (await _remote.list(kind, q: q)).map((j) => AdminItem.fromJson(kind, j)).toList());

  @override
  Future<Result<void>> delete(String kind, int id) => guard(() => _remote.delete(kind, id));

  @override
  Future<Result<void>> saveHotel(Map<String, dynamic> body, {int? id}) =>
      guard(() => id == null ? _remote.createHotel(body) : _remote.updateHotel(id, body));

  @override
  Future<Result<void>> addRoom(int hotelId, Map<String, dynamic> body) => guard(() => _remote.addRoom(hotelId, body));

  @override
  Future<Result<void>> updateRoom(int roomId, Map<String, dynamic> body) => guard(() => _remote.updateRoom(roomId, body));

  @override
  Future<Result<void>> saveVehicle(Map<String, dynamic> body, {int? id}) =>
      guard(() => id == null ? _remote.createVehicle(body) : _remote.updateVehicle(id, body));

  @override
  Future<Result<void>> createRoute(Map<String, dynamic> body) => guard(() => _remote.createRoute(body));

  @override
  Future<Result<void>> saveTour(Map<String, dynamic> body, {int? id}) =>
      guard(() => id == null ? _remote.createTour(body) : _remote.updateTour(id, body));

  @override
  Future<Result<void>> updatePlace(int id, Map<String, dynamic> body) => guard(() => _remote.updatePlace(id, body));

  @override
  Future<Result<List<AdminItem>>> users({String? q, String? role}) =>
      guard(() async => (await _remote.users(q: q, role: role)).map((j) => AdminItem.fromJson('users', j)).toList());

  @override
  Future<Result<AdminItem>> updateUser(int id, Map<String, dynamic> body) =>
      guard(() async => AdminItem.fromJson('users', await _remote.updateUser(id, body)));

  @override
  Future<Result<AdminItem>> createUser(Map<String, dynamic> body) =>
      guard(() async => AdminItem.fromJson('users', await _remote.createUser(body)));

  @override
  Future<Result<void>> deleteUser(int id) => guard(() => _remote.deleteUser(id));

  @override
  Future<Result<List<PromoCodeInfo>>> promos() =>
      guard(() async => (await _remote.promos()).map(PromoCodeInfo.fromJson).toList());

  @override
  Future<Result<void>> createPromo(Map<String, dynamic> body) => guard(() => _remote.createPromo(body));

  @override
  Future<Result<int>> broadcast({required String title, required String body, String? role}) => guard(() async {
        final j = await _remote.broadcast({'title': title, 'body': body, if (role != null && role.isNotEmpty) 'role': role});
        return asInt(j['sent_to']);
      });

  @override
  Future<Result<void>> createEvent(Map<String, dynamic> body) => guard(() => _remote.createEvent(body));

  @override
  Future<Result<void>> createGuide(Map<String, dynamic> body) => guard(() => _remote.createGuide(body));

  @override
  Future<Result<List<SosAlertInfo>>> sosAlerts() => guard(() async => (await _remote.sos()).map(SosAlertInfo.fromJson).toList());

  @override
  Future<Result<void>> markSosHandled(int id) => guard(() => _remote.sosHandled(id));

  @override
  Future<Result<List<DisputeInfo>>> disputes() =>
      guard(() async => (await _remote.disputes()).map(DisputeInfo.fromJson).toList());

  @override
  Future<Result<DisputeInfo>> resolveDispute(int id, {required bool refund, required String resolution}) =>
      guard(() async => DisputeInfo.fromJson(await _remote.resolveDispute(id, refund ? 'refunded' : 'resolved', resolution)));

  @override
  Future<Result<List<PayoutRow>>> payouts() => guard(() async => (await _remote.payouts()).map(PayoutRow.fromJson).toList());

  @override
  Future<Result<double>> markPayoutPaid(int partnerId, {String? note}) => guard(() async {
        final n = note?.trim();
        return asDouble((await _remote.markPayoutPaid(partnerId, note: n == null || n.isEmpty ? null : n))['amount']);
      });

  @override
  Future<Result<List<Booking>>> bookings({String? status}) =>
      guard(() async => (await _remote.bookings(status: status)).map(BookingModel.fromJson).toList());
}
