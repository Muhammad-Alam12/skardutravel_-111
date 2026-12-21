class Vehicle {
  final int id;
  final String type; // car|jeep|4x4|coaster|bike
  final String makeModel;
  final String? plateNumber;
  final int seats;
  final List<String> photos;
  final List<String> documents;
  final String? status;
  // car rental by the day
  final int? driverId;
  final double? rentPerDay;
  final bool withDriver;
  final bool selfDrive;
  final bool fuelIncluded;
  final String? city;
  final List<String> features;
  final String? description;

  const Vehicle({
    required this.id,
    required this.type,
    required this.makeModel,
    this.plateNumber,
    this.seats = 4,
    this.photos = const [],
    this.documents = const [],
    this.status,
    this.driverId,
    this.rentPerDay,
    this.withDriver = true,
    this.selfDrive = false,
    this.fuelIncluded = false,
    this.city,
    this.features = const [],
    this.description,
  });

  String get label => '$makeModel ($type, $seats seats)';
  bool get forRent => rentPerDay != null && rentPerDay! > 0;
  String? get cover => photos.isEmpty ? null : photos.first;
}

class FixedRoute {
  final int id;
  final int? driverId;
  final String? driverName;
  final Vehicle? vehicle;
  final String fromName;
  final String toName;
  final double fare;
  final String? notes;
  final double driverRating;

  const FixedRoute({
    required this.id,
    required this.fromName,
    required this.toName,
    required this.fare,
    this.driverId,
    this.driverName,
    this.vehicle,
    this.notes,
    this.driverRating = 0,
  });
}

class RideRequest {
  final int id;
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
  final String status; // open|accepted|cancelled|expired
  final int offersCount;
  final String? riderName;
  final double? distanceKm;
  final DateTime? createdAt;

  const RideRequest({
    required this.id,
    required this.pickupName,
    required this.dropName,
    required this.proposedFare,
    this.pickupLat = 0,
    this.pickupLng = 0,
    this.dropLat = 0,
    this.dropLng = 0,
    this.vehicleType = 'car',
    this.passengers = 1,
    this.departAt,
    this.status = 'open',
    this.offersCount = 0,
    this.riderName,
    this.distanceKm,
    this.createdAt,
  });

  bool get isOpen => status == 'open';
}

class RideOffer {
  final int id;
  final int? driverId;
  final String? driverName;
  final double driverRating;
  final Vehicle? vehicle;
  final double fare;
  final String? message;
  final String status;

  const RideOffer({
    required this.id,
    required this.fare,
    this.driverId,
    this.driverName,
    this.driverRating = 0,
    this.vehicle,
    this.message,
    this.status = 'pending',
  });
}

class NearbyDriver {
  final int id;
  final String name;
  final double lat;
  final double lng;
  final String? vehicleType;
  const NearbyDriver({required this.id, required this.name, required this.lat, required this.lng, this.vehicleType});
}
