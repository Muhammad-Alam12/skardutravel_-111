import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking.dart';

import '../../domain/entities/ride.dart';
import '../../domain/repositories/rides_repository.dart';
import '../datasources/rides_remote_data_source.dart';

class RidesRepositoryImpl implements RidesRepository {
  RidesRepositoryImpl(this._r);
  final RidesRemoteDataSource _r;

  @override
  Future<Result<List<FixedRoute>>> routes({String? from, String? to}) => guard(() => _r.routes(from: from, to: to));
  @override
  Future<Result<RideRequest>> createRequest(NewRideRequest req) => guard(() => _r.createRequest(req.toJson()));
  @override
  Future<Result<List<RideRequest>>> myRequests() => guard(_r.myRequests);
  @override
  Future<Result<List<RideOffer>>> offers(int requestId) => guard(() => _r.offers(requestId));
  @override
  Future<Result<Booking>> acceptOffer(int offerId) => guard(() => _r.acceptOffer(offerId));
  @override
  Future<Result<void>> cancelRequest(int requestId) => guard(() => _r.cancelRequest(requestId));
  @override
  Future<Result<List<RideRequest>>> openRequests(double lat, double lng, double radiusKm) =>
      guard(() => _r.openRequests(lat, lng, radiusKm));
  @override
  Future<Result<void>> makeOffer(int requestId, int vehicleId, double fare, String message) =>
      guard(() => _r.makeOffer(requestId, {'vehicle_id': vehicleId, 'fare': fare, 'message': message}));
  @override
  Future<Result<List<Vehicle>>> vehicles() => guard(_r.vehicles);
  @override
  Future<Result<Vehicle>> addVehicle(Map<String, dynamic> body) => guard(() => _r.addVehicle(body));
  @override
  Future<Result<Vehicle>> updateVehicle(int id, Map<String, dynamic> body) => guard(() => _r.updateVehicle(id, body));
  @override
  Future<Result<void>> deleteVehicle(int id) => guard(() => _r.deleteVehicle(id));
  @override
  Future<Result<List<FixedRoute>>> myRoutes() => guard(_r.myRoutes);
  @override
  Future<Result<void>> addRoute(Map<String, dynamic> body) => guard(() => _r.addRoute(body));
  @override
  Future<Result<void>> deleteRoute(int id) => guard(() => _r.deleteRoute(id));
  @override
  Future<Result<void>> setDriverState(bool online, double? lat, double? lng) => guard(() => _r.setState(online, lat, lng));
  @override
  Future<Result<List<NearbyDriver>>> nearby(double lat, double lng, double radiusKm) => guard(() => _r.nearby(lat, lng, radiusKm));
}
