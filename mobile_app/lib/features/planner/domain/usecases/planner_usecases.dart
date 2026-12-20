import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/planned_trip.dart';
import '../repositories/planner_repository.dart';

class GetPlannedTrips extends UseCase<List<PlannedTrip>, NoParams> {
  const GetPlannedTrips(this._repo);
  final PlannerRepository _repo;
  @override
  Future<Result<List<PlannedTrip>>> call(NoParams p) => _repo.trips();
}

class NewTripParams {
  final String title;
  final DateTime? start;
  final DateTime? end;
  final int people;
  final String? notes;
  const NewTripParams({required this.title, this.start, this.end, this.people = 1, this.notes});
}

class CreatePlannedTrip extends UseCase<PlannedTrip, NewTripParams> {
  const CreatePlannedTrip(this._repo);
  final PlannerRepository _repo;
  @override
  Future<Result<PlannedTrip>> call(NewTripParams p) {
    if (p.title.trim().isEmpty) return Future.value(const Err(ValidationFailure('Give your trip a name')));
    if (p.start != null && p.end != null && p.end!.isBefore(p.start!)) {
      return Future.value(const Err(ValidationFailure('End date is before start date')));
    }
    return _repo.create(title: p.title.trim(), start: p.start, end: p.end, people: p.people < 1 ? 1 : p.people, notes: p.notes);
  }
}

class GetTripSplit extends UseCase<TripSplit, int> {
  const GetTripSplit(this._repo);
  final PlannerRepository _repo;
  @override
  Future<Result<TripSplit>> call(int tripId) => _repo.split(tripId);
}
