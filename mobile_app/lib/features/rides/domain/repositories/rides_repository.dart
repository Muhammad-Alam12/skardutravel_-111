import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking.dart';

import '../entities/ride.dart';

class NewRideRequest {
  final String pickupName;
  final double pickupLat;
  final double pickupLng;
  final String dropName;
  final double dropLat;
  final double dropLng;
  final String vehicleType;
  final int passengers;
  final DateTime? departAt;
  final double proposedFare;

  const NewRideRequest({
    required this.pickupName,
    required this.pickupLat,
    required this.pickupLng,
    required this.dropName,
    required this.dropLat,
    required this.dropLng,
    required this.vehicleType,
    required this.passengers,
    required this.proposedFare,
    this.departAt,
  });

  Map<String, dynamic> toJson() => {
        'pickup_name': pickupName,
        'pickup_lat': pickupLat,
        'pickup_lng': pickupLng,
        'drop_name': dropName,
        'drop_lat': dropLat,
        'drop_lng': dropLng,
        'vehicle_type': vehicleType,
        'passengers': passengers,
        if (departAt != null) 'depart_at': departAt!.toUtc().toIso8601String(),
        'proposed_fare': proposedFare,
      };
}

abstract class RidesRepository {
  Future<Result<List<FixedRoute>>> routes({String? from, String? to});
  Future<Result<RideRequest>> createRequest(NewRideRequest req);
  Future<Result<List<RideRequest>>> myRequests();
  Future<Result<List<RideOffer>>> offers(int requestId);
  Future<Result<Booking>> acceptOffer(int offerId);
  Future<Result<void>> cancelRequest(int requestId);
  Future<Result<List<RideRequest>>> openRequests(double lat, double lng, double radiusKm);
  Future<Result<void>> makeOffer(int requestId, int vehicleId, double fare, String message);
  Future<Result<List<Vehicle>>> vehicles();
  Future<Result<Vehicle>> addVehicle(Map<String, dynamic> body);
  /// PATCH /driver/vehicles/{id} (changing plate/type/documents sends it back for review).
  Future<Result<Vehicle>> updateVehicle(int id, Map<String, dynamic> body);
  Future<Result<void>> deleteVehicle(int id);
  Future<Result<List<FixedRoute>>> myRoutes();
  Future<Result<void>> addRoute(Map<String, dynamic> body);
  Future<Result<void>> deleteRoute(int id);
  Future<Result<void>> setDriverState(bool online, double? lat, double? lng);
  Future<Result<List<NearbyDriver>>> nearby(double lat, double lng, double radiusKm);
}
