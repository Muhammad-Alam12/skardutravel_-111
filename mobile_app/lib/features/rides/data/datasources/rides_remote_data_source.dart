import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/features/bookings/data/models/booking_model.dart';

import '../../domain/entities/ride.dart';
import '../models/ride_models.dart';

abstract class RidesRemoteDataSource {
  Future<List<FixedRouteModel>> routes({String? from, String? to});
  Future<RideRequestModel> createRequest(Map<String, dynamic> body);
  Future<List<RideRequestModel>> myRequests();
  Future<List<RideOfferModel>> offers(int requestId);
  Future<BookingModel> acceptOffer(int offerId);
  Future<void> cancelRequest(int requestId);
  // driver
  Future<List<RideRequestModel>> openRequests(double lat, double lng, double radiusKm);
  Future<void> makeOffer(int requestId, Map<String, dynamic> body);
  Future<List<VehicleModel>> vehicles();
  Future<VehicleModel> addVehicle(Map<String, dynamic> body);
  Future<VehicleModel> updateVehicle(int id, Map<String, dynamic> body);
  Future<void> deleteVehicle(int id);
  Future<List<FixedRouteModel>> myRoutes();
  Future<void> addRoute(Map<String, dynamic> body);
  Future<void> deleteRoute(int id);
  Future<void> setState(bool online, double? lat, double? lng);
  Future<List<NearbyDriver>> nearby(double lat, double lng, double radiusKm);
}

class RidesRemoteDataSourceImpl implements RidesRemoteDataSource {
  RidesRemoteDataSourceImpl(this._api);
  final ApiClient _api;

  @override
  Future<List<FixedRouteModel>> routes({String? from, String? to}) async =>
      asMapList(await _api.get('/rides/routes', query: {'from': from, 'to': to})).map(FixedRouteModel.fromJson).toList();

  @override
  Future<RideRequestModel> createRequest(Map<String, dynamic> body) async =>
      RideRequestModel.fromJson(asMap(await _api.post('/rides/requests', body: body)));

  @override
  Future<List<RideRequestModel>> myRequests() async =>
      asMapList(await _api.get('/rides/requests/mine')).map(RideRequestModel.fromJson).toList();

  @override
  Future<List<RideOfferModel>> offers(int requestId) async =>
      asMapList(await _api.get('/rides/requests/$requestId/offers')).map(RideOfferModel.fromJson).toList();

  @override
  Future<BookingModel> acceptOffer(int offerId) async =>
      BookingModel.fromJson(asMap(await _api.post('/rides/offers/$offerId/accept')));

  @override
  Future<void> cancelRequest(int requestId) async => _api.post('/rides/requests/$requestId/cancel');

  @override
  Future<List<RideRequestModel>> openRequests(double lat, double lng, double radiusKm) async =>
      asMapList(await _api.get('/rides/requests/open', query: {'lat': lat, 'lng': lng, 'radius_km': radiusKm}))
          .map(RideRequestModel.fromJson)
          .toList();

  @override
  Future<void> makeOffer(int requestId, Map<String, dynamic> body) async =>
      _api.post('/rides/requests/$requestId/offers', body: body);

  @override
  Future<List<VehicleModel>> vehicles() async =>
      asMapList(await _api.get('/driver/vehicles')).map(VehicleModel.fromJson).toList();

  @override
  Future<VehicleModel> addVehicle(Map<String, dynamic> body) async =>
      VehicleModel.fromJson(asMap(await _api.post('/driver/vehicles', body: body)));

  @override
  Future<VehicleModel> updateVehicle(int id, Map<String, dynamic> body) async =>
      VehicleModel.fromJson(asMap(await _api.patch('/driver/vehicles/$id', body: body)));

  @override
  Future<void> deleteVehicle(int id) async => _api.delete('/driver/vehicles/$id');

  @override
  Future<List<FixedRouteModel>> myRoutes() async =>
      asMapList(await _api.get('/driver/routes')).map(FixedRouteModel.fromJson).toList();

  @override
  Future<void> addRoute(Map<String, dynamic> body) async => _api.post('/driver/routes', body: body);

  @override
  Future<void> deleteRoute(int id) async => _api.delete('/driver/routes/$id');

  @override
  Future<void> setState(bool online, double? lat, double? lng) async =>
      _api.post('/driver/state', body: {'is_online': online, 'lat': lat, 'lng': lng});

  @override
  Future<List<NearbyDriver>> nearby(double lat, double lng, double radiusKm) async =>
      asMapList(await _api.get('/driver/nearby', query: {'lat': lat, 'lng': lng, 'radius_km': radiusKm}))
          .map(nearbyDriverFromJson)
          .toList();
}
