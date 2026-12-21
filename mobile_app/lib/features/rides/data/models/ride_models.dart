import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/ride.dart';

class VehicleModel extends Vehicle {
  const VehicleModel({
    required super.id,
    required super.type,
    required super.makeModel,
    super.plateNumber,
    super.seats,
    super.photos,
    super.documents,
    super.status,
    super.driverId,
    super.rentPerDay,
    super.withDriver,
    super.selfDrive,
    super.fuelIncluded,
    super.city,
    super.features,
    super.description,
  });

  factory VehicleModel.fromJson(Map<String, dynamic> j) => VehicleModel(
        id: asInt(j['id']),
        type: asString(j['type'], 'car'),
        makeModel: asString(j['make_model']),
        plateNumber: asStringOrNull(j['plate_number']),
        seats: asInt(j['seats'], 4),
        photos: asStringList(j['photos']),
        documents: asStringList(j['documents']),
        status: asStringOrNull(j['status'] ?? j['approval'] ?? j['verification']),
        driverId: asIntOrNull(j['driver_id']),
        rentPerDay: asDoubleOrNull(j['rent_per_day']),
        withDriver: asBool(j['with_driver'], true),
        selfDrive: asBool(j['self_drive']),
        fuelIncluded: asBool(j['fuel_included']),
        city: asStringOrNull(j['city']),
        features: asStringList(j['features']),
        description: asStringOrNull(j['description']),
      );

  /// Body for POST /driver/vehicles and PATCH (VehicleIn / VehicleUpdate field names).
  static Map<String, dynamic> body(Vehicle v) => {
        'type': v.type,
        'make_model': v.makeModel,
        'plate_number': v.plateNumber ?? '',
        'seats': v.seats,
        'photos': v.photos,
        'documents': v.documents,
        'rent_per_day': v.rentPerDay,
        'with_driver': v.withDriver,
        'self_drive': v.selfDrive,
        'fuel_included': v.fuelIncluded,
        'city': v.city,
        'features': v.features,
        'description': v.description,
      };

  static VehicleModel? maybe(dynamic v) => v is Map ? VehicleModel.fromJson(asMap(v)) : null;
}

class FixedRouteModel extends FixedRoute {
  const FixedRouteModel({
    required super.id,
    required super.fromName,
    required super.toName,
    required super.fare,
    super.driverId,
    super.driverName,
    super.vehicle,
    super.notes,
    super.driverRating,
  });

  factory FixedRouteModel.fromJson(Map<String, dynamic> j) => FixedRouteModel(
        id: asInt(j['id']),
        driverId: asIntOrNull(j['driver_id']),
        driverName: asStringOrNull(j['driver_name']),
        vehicle: VehicleModel.maybe(j['vehicle']),
        fromName: asString(j['from_name']),
        toName: asString(j['to_name']),
        fare: asDouble(j['fare']),
        notes: asStringOrNull(j['notes']),
        driverRating: asDouble(j['driver_rating']),
      );
}

class RideRequestModel extends RideRequest {
  const RideRequestModel({
    required super.id,
    required super.pickupName,
    required super.dropName,
    required super.proposedFare,
    super.pickupLat,
    super.pickupLng,
    super.dropLat,
    super.dropLng,
    super.vehicleType,
    super.passengers,
    super.departAt,
    super.status,
    super.offersCount,
    super.riderName,
    super.distanceKm,
    super.createdAt,
  });

  factory RideRequestModel.fromJson(Map<String, dynamic> j) => RideRequestModel(
        id: asInt(j['id']),
        pickupName: asString(j['pickup_name']),
        pickupLat: asDouble(j['pickup_lat']),
        pickupLng: asDouble(j['pickup_lng']),
        dropName: asString(j['drop_name']),
        dropLat: asDouble(j['drop_lat']),
        dropLng: asDouble(j['drop_lng']),
        vehicleType: asString(j['vehicle_type'], 'car'),
        passengers: asInt(j['passengers'], 1),
        departAt: asDateTime(j['depart_at']),
        proposedFare: asDouble(j['proposed_fare']),
        status: asString(j['status'], 'open'),
        offersCount: asInt(j['offers_count'] ?? (j['offers'] is List ? (j['offers'] as List).length : 0)),
        riderName: asStringOrNull(j['rider_name'] ?? j['user_name']),
        distanceKm: asDoubleOrNull(j['distance_km']),
        createdAt: asDateTime(j['created_at']),
      );
}

class RideOfferModel extends RideOffer {
  const RideOfferModel({
    required super.id,
    required super.fare,
    super.driverId,
    super.driverName,
    super.driverRating,
    super.vehicle,
    super.message,
    super.status,
  });

  factory RideOfferModel.fromJson(Map<String, dynamic> j) => RideOfferModel(
        id: asInt(j['id']),
        driverId: asIntOrNull(j['driver_id']),
        driverName: asStringOrNull(j['driver_name']),
        driverRating: asDouble(j['driver_rating']),
        vehicle: VehicleModel.maybe(j['vehicle']),
        fare: asDouble(j['fare']),
        message: asStringOrNull(j['message']),
        status: asString(j['status'], 'pending'),
      );
}

NearbyDriver nearbyDriverFromJson(Map<String, dynamic> j) => NearbyDriver(
      id: asInt(j['id'] ?? j['driver_id']),
      name: asString(j['name'] ?? j['full_name'] ?? j['driver_name'], 'Driver'),
      lat: asDouble(j['lat']),
      lng: asDouble(j['lng']),
      vehicleType: asStringOrNull(j['vehicle_type']),
    );
