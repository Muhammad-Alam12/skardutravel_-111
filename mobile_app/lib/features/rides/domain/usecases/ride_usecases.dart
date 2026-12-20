import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking.dart';

import '../entities/ride.dart';
import '../repositories/rides_repository.dart';

class RouteSearch {
  final String? from;
  final String? to;
  const RouteSearch({this.from, this.to});
}

class SearchFixedRoutes extends UseCase<List<FixedRoute>, RouteSearch> {
  const SearchFixedRoutes(this._repo);
  final RidesRepository _repo;
  @override
  Future<Result<List<FixedRoute>>> call(RouteSearch params) => _repo.routes(from: params.from, to: params.to);
}

/// inDrive style: the rider proposes a fare, drivers answer with offers.
class CreateRideRequest extends UseCase<RideRequest, NewRideRequest> {
  const CreateRideRequest(this._repo);
  final RidesRepository _repo;
  @override
  Future<Result<RideRequest>> call(NewRideRequest params) {
    if (params.proposedFare <= 0) return Future.value(const Err(ValidationFailure('Offer a fare above 0')));
    if (params.pickupName.trim().isEmpty || params.dropName.trim().isEmpty) {
      return Future.value(const Err(ValidationFailure('Pickup and drop-off are required')));
    }
    return _repo.createRequest(params);
  }
}

class GetMyRideRequests extends UseCase<List<RideRequest>, NoParams> {
  const GetMyRideRequests(this._repo);
  final RidesRepository _repo;
  @override
  Future<Result<List<RideRequest>>> call(NoParams params) => _repo.myRequests();
}

class GetRideOffers extends UseCase<List<RideOffer>, int> {
  const GetRideOffers(this._repo);
  final RidesRepository _repo;
  @override
  Future<Result<List<RideOffer>>> call(int params) => _repo.offers(params);
}

class AcceptRideOffer extends UseCase<Booking, int> {
  const AcceptRideOffer(this._repo);
  final RidesRepository _repo;
  @override
  Future<Result<Booking>> call(int params) => _repo.acceptOffer(params);
}
