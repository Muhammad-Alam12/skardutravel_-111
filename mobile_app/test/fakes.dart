import 'dart:io';

import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/features/extras/domain/entities/extras_entities.dart';
import 'package:skardu_travel/features/extras/domain/repositories/extras_repository.dart';
import 'package:skardu_travel/features/planner/domain/entities/planned_trip.dart';
import 'package:skardu_travel/features/planner/domain/repositories/planner_repository.dart';

const _notUsed = Err<Never>(UnknownFailure('not used in this test'));

/// In-memory ExtrasRepository: only budget is real, the rest fail.
class FakeExtrasRepository implements ExtrasRepository {
  int budgetCalls = 0;

  @override
  Future<Result<BudgetEstimate>> budget(BudgetInput input) async {
    budgetCalls++;
    return const Ok(BudgetEstimate(total: 50000));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => Future.value(_notUsed);

  // members that are not Futures must be implemented explicitly
  @override
  Map<String, bool> packingChecks(String listKey) => const {};

  @override
  Future<void> savePackingChecks(String listKey, Map<String, bool> checks) async {}

  @override
  Future<Result<void>> addPost(int placeId, {required String body, required String kind, File? photo}) async => _notUsed;
}

/// In-memory PlannerRepository.
class FakePlannerRepository implements PlannerRepository {
  FakePlannerRepository({this.fail = false});
  final bool fail;
  final store = <PlannedTrip>[
    const PlannedTrip(id: 1, ownerId: 1, title: 'Skardu weekend'),
  ];
  var _nextId = 2;

  @override
  Future<Result<List<PlannedTrip>>> trips() async =>
      fail ? const Err(NetworkFailure()) : Ok(List.of(store));

  @override
  Future<Result<PlannedTrip>> trip(int id) async => Ok(store.firstWhere((t) => t.id == id));

  @override
  Future<Result<PlannedTrip>> create({required String title, DateTime? start, DateTime? end, int people = 1, String? notes}) async {
    final t = PlannedTrip(id: _nextId++, ownerId: 1, title: title, startDate: start, endDate: end, people: people, notes: notes);
    store.add(t);
    return Ok(t);
  }

  @override
  Future<Result<void>> delete(int id) async {
    store.removeWhere((t) => t.id == id);
    return const Ok(null);
  }

  @override
  Future<Result<PlannedTrip>> addItem(int tripId, {required int day, required String title, String? time, String? notes}) async =>
      trip(tripId);

  @override
  Future<Result<PlannedTrip>> deleteItem(int tripId, int itemId) async => trip(tripId);

  @override
  Future<Result<PlannedTrip>> addMember(int tripId, String emailOrPhone) async => trip(tripId);

  @override
  Future<Result<PlannedTrip>> addExpense(int tripId, {required String title, required double amount, int? paidBy}) async =>
      trip(tripId);

  @override
  Future<Result<TripSplit>> split(int tripId) async => const Ok(TripSplit());
}
