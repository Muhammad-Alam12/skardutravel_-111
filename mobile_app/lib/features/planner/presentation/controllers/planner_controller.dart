import 'package:get/get.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/core/widgets/snack.dart';

import '../../domain/entities/planned_trip.dart';
import '../../domain/repositories/planner_repository.dart';
import '../../domain/usecases/planner_usecases.dart';

class PlannerController extends GetxController {
  PlannerController(this._list, this._create, this._repo);
  final GetPlannedTrips _list;
  final CreatePlannedTrip _create;
  final PlannerRepository _repo;

  final trips = <PlannedTrip>[].obs;
  final loading = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _list(const NoParams());
    loading.value = false;
    r.fold((f) => error.value = f.message, trips.assignAll);
  }

  Future<PlannedTrip?> create(NewTripParams p) async {
    final r = await _create(p);
    return r.fold((f) {
      Snack.error(f.message);
      return null;
    }, (t) {
      trips.add(t);
      return t;
    });
  }

  Future<void> delete(PlannedTrip t) async {
    final r = await _repo.delete(t.id);
    r.fold((f) => Snack.error(f.message), (_) => trips.remove(t));
  }
}

/// One trip: day-by-day items, group members, shared expenses and the split.
class PlannerDetailController extends GetxController {
  PlannerDetailController(this._repo, this._split);
  final PlannerRepository _repo;
  final GetTripSplit _split;

  late final int tripId;
  final trip = Rxn<PlannedTrip>();
  final split = Rxn<TripSplit>();
  final busy = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    final a = Get.arguments;
    if (a is PlannedTrip) trip.value = a;
    tripId = a is PlannedTrip ? a.id : (a is int ? a : 0);
    load();
  }

  Future<void> load() async {
    final r = await _repo.trip(tripId);
    r.fold((f) {
      if (trip.value == null) error.value = f.message;
    }, (t) => trip.value = t);
    loadSplit();
  }

  Future<void> loadSplit() async {
    final r = await _split(tripId);
    r.fold((_) {}, (s) => split.value = s);
  }

  Future<bool> _apply(Future<Result<PlannedTrip>> Function() call, String ok) async {
    busy.value = true;
    final r = await call();
    busy.value = false;
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (t) {
      trip.value = t;
      Snack.ok(ok);
      loadSplit();
      return true;
    });
  }

  Future<bool> addItem(int day, String title, {String? time, String? notes}) {
    if (title.trim().isEmpty) {
      Snack.error('Add a title');
      return Future.value(false);
    }
    return _apply(() => _repo.addItem(tripId, day: day, title: title.trim(), time: time, notes: notes), 'Added to day $day');
  }

  Future<bool> deleteItem(TripPlanItem item) => _apply(() => _repo.deleteItem(tripId, item.id), 'Removed');

  Future<bool> addMember(String emailOrPhone) {
    if (emailOrPhone.trim().isEmpty) return Future.value(false);
    return _apply(() => _repo.addMember(tripId, emailOrPhone), 'Member added');
  }

  Future<bool> addExpense(String title, double? amount, int? paidBy) {
    if (title.trim().isEmpty || amount == null || amount <= 0) {
      Snack.error('Enter a title and an amount above 0');
      return Future.value(false);
    }
    return _apply(() => _repo.addExpense(tripId, title: title.trim(), amount: amount, paidBy: paidBy), 'Expense added');
  }
}
