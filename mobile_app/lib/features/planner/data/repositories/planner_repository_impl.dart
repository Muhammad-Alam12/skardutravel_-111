import 'package:skardu_travel/core/error/exceptions.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../../domain/entities/planned_trip.dart';
import '../../domain/repositories/planner_repository.dart';
import '../datasources/planner_remote_data_source.dart';
import '../models/planner_models.dart';

class PlannerRepositoryImpl implements PlannerRepository {
  PlannerRepositoryImpl(this._remote, this._storage);
  final PlannerRemoteDataSource _remote;
  final LocalStorage _storage;

  static const _kCache = 'cache_planner_trips';

  @override
  Future<Result<List<PlannedTrip>>> trips() => guard(() async {
        try {
          final raw = await _remote.tripsRaw();
          await _storage.write(_kCache, raw);
          return raw.map(PlannerMapper.trip).toList();
        } on NetworkException {
          final cached = asMapList(_storage.read(_kCache));
          if (cached.isEmpty) rethrow;
          return cached.map(PlannerMapper.trip).toList();
        }
      });

  @override
  Future<Result<PlannedTrip>> trip(int id) => guard(() => _remote.trip(id));

  @override
  Future<Result<PlannedTrip>> create({required String title, DateTime? start, DateTime? end, int people = 1, String? notes}) =>
      guard(() => _remote.create({
            'title': title,
            if (start != null) 'start_date': Fmt.apiDate(start),
            if (end != null) 'end_date': Fmt.apiDate(end),
            'people': people,
            if (notes != null && notes.isNotEmpty) 'notes': notes,
          }));

  @override
  Future<Result<void>> delete(int id) => guard(() => _remote.delete(id));

  @override
  Future<Result<PlannedTrip>> addItem(int tripId, {required int day, required String title, String? time, String? notes}) =>
      guard(() => _remote.addItem(tripId, {
            'day': day,
            'title': title,
            if (time != null && time.isNotEmpty) 'time': time,
            if (notes != null && notes.isNotEmpty) 'notes': notes,
          }));

  @override
  Future<Result<PlannedTrip>> deleteItem(int tripId, int itemId) => guard(() => _remote.deleteItem(tripId, itemId));

  @override
  Future<Result<PlannedTrip>> addMember(int tripId, String emailOrPhone) =>
      guard(() => _remote.addMember(tripId, emailOrPhone.trim()));

  @override
  Future<Result<PlannedTrip>> addExpense(int tripId, {required String title, required double amount, int? paidBy}) =>
      guard(() => _remote.addExpense(tripId, {'title': title, 'amount': amount, if (paidBy != null) 'paid_by_user_id': paidBy}));

  @override
  Future<Result<TripSplit>> split(int tripId) => guard(() => _remote.split(tripId));
}
