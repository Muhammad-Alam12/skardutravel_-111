import 'package:skardu_travel/core/utils/result.dart';

import '../entities/rental.dart';
import '../entities/rental_filter.dart';

abstract class RentalsRepository {
  Future<Result<List<RentalCar>>> rentals(RentalFilter filter);
  /// With dates the result carries `available`, `days` and `total`.
  Future<Result<RentalCar>> rental(int id, {DateTime? start, DateTime? end});
}
