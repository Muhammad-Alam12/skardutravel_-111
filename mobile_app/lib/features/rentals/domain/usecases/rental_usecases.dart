import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/rental.dart';
import '../entities/rental_filter.dart';
import '../repositories/rentals_repository.dart';

/// Lists rentals. Rejects an end date before the start date, and re-applies the
/// filter locally so a lenient server never shows a car outside the filter.
class GetRentals extends UseCase<List<RentalCar>, RentalFilter> {
  const GetRentals(this._repo);
  final RentalsRepository _repo;

  @override
  Future<Result<List<RentalCar>>> call(RentalFilter params) async {
    final s = params.startDate, e = params.endDate;
    if (s != null && e != null && e.isBefore(s)) return const Err(ValidationFailure('End date is before start date'));
    return (await _repo.rentals(params)).map(params.apply);
  }
}

class RentalDetailParams {
  final int id;
  final DateTime? start;
  final DateTime? end;
  const RentalDetailParams(this.id, {this.start, this.end});
}

class GetRentalDetail extends UseCase<RentalCar, RentalDetailParams> {
  const GetRentalDetail(this._repo);
  final RentalsRepository _repo;
  @override
  Future<Result<RentalCar>> call(RentalDetailParams params) => _repo.rental(params.id, start: params.start, end: params.end);
}
