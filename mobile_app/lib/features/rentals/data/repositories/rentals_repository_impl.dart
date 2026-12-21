import 'package:skardu_travel/core/utils/result.dart';

import '../../domain/entities/rental.dart';
import '../../domain/entities/rental_filter.dart';
import '../../domain/repositories/rentals_repository.dart';
import '../datasources/rentals_remote_data_source.dart';

class RentalsRepositoryImpl implements RentalsRepository {
  RentalsRepositoryImpl(this._remote);
  final RentalsRemoteDataSource _remote;

  @override
  Future<Result<List<RentalCar>>> rentals(RentalFilter filter) => guard(() => _remote.list(filter.toQuery()));

  @override
  Future<Result<RentalCar>> rental(int id, {DateTime? start, DateTime? end}) =>
      guard(() => _remote.detail(id, start: start, end: end));
}
