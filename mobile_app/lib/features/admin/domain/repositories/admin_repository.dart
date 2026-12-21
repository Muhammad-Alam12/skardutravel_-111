import 'package:skardu_travel/features/bookings/domain/entities/booking.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/admin_entities.dart';

/// Admin & support panel. Every call needs an admin (or, for read/approve calls, a support) account.
abstract class AdminRepository {
  Future<Result<AdminDashboard>> dashboard();
  Future<Result<AdminAnalytics>> analytics();

  /// kind: hotels | vehicles | tours | roads | posts | places
  Future<Result<List<AdminItem>>> pending(String kind);
  /// status: approved | rejected
  Future<Result<void>> decide(String kind, int id, String status);

  /// kind: hotels | vehicles | tours | places | routes | offers | rooms
  Future<Result<List<AdminItem>>> list(String kind, {String? q});
  Future<Result<void>> delete(String kind, int id);

  Future<Result<void>> saveHotel(Map<String, dynamic> body, {int? id});
  Future<Result<void>> addRoom(int hotelId, Map<String, dynamic> body);
  Future<Result<void>> updateRoom(int roomId, Map<String, dynamic> body);
  Future<Result<void>> saveVehicle(Map<String, dynamic> body, {int? id});
  Future<Result<void>> createRoute(Map<String, dynamic> body);
  Future<Result<void>> saveTour(Map<String, dynamic> body, {int? id});
  Future<Result<void>> updatePlace(int id, Map<String, dynamic> body);

  Future<Result<List<AdminItem>>> users({String? q, String? role});
  Future<Result<AdminItem>> updateUser(int id, Map<String, dynamic> body);
  Future<Result<AdminItem>> createUser(Map<String, dynamic> body);
  Future<Result<void>> deleteUser(int id);

  Future<Result<List<PromoCodeInfo>>> promos();
  Future<Result<void>> createPromo(Map<String, dynamic> body);
  /// Returns how many users were notified.
  Future<Result<int>> broadcast({required String title, required String body, String? role});
  Future<Result<void>> createEvent(Map<String, dynamic> body);
  Future<Result<void>> createGuide(Map<String, dynamic> body);

  // safety & money
  Future<Result<List<SosAlertInfo>>> sosAlerts();
  Future<Result<void>> markSosHandled(int id);
  Future<Result<List<DisputeInfo>>> disputes();
  Future<Result<DisputeInfo>> resolveDispute(int id, {required bool refund, required String resolution});
  Future<Result<List<PayoutRow>>> payouts();
  /// Records that everything owed to [partnerId] was sent; returns the amount paid.
  Future<Result<double>> markPayoutPaid(int partnerId, {String? note});
  Future<Result<List<Booking>>> bookings({String? status});
}
