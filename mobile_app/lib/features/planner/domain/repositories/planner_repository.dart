import 'package:skardu_travel/core/utils/result.dart';

import '../entities/planned_trip.dart';

abstract class PlannerRepository {
  Future<Result<List<PlannedTrip>>> trips();
  Future<Result<PlannedTrip>> trip(int id);
  Future<Result<PlannedTrip>> create({required String title, DateTime? start, DateTime? end, int people = 1, String? notes});
  Future<Result<void>> delete(int id);
  Future<Result<PlannedTrip>> addItem(int tripId, {required int day, required String title, String? time, String? notes});
  Future<Result<PlannedTrip>> deleteItem(int tripId, int itemId);
  Future<Result<PlannedTrip>> addMember(int tripId, String emailOrPhone);
  Future<Result<PlannedTrip>> addExpense(int tripId, {required String title, required double amount, int? paidBy});
  Future<Result<TripSplit>> split(int tripId);
}
