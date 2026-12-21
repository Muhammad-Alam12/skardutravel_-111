import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/features/offers/data/models/offer_model.dart';

import '../../domain/entities/rental.dart';

class RentalCarModel extends RentalCar {
  const RentalCarModel({
    required super.id,
    required super.type,
    required super.makeModel,
    super.seats,
    super.photos,
    super.driverId,
    super.rentPerDay,
    super.withDriver,
    super.selfDrive,
    super.fuelIncluded,
    super.city,
    super.features,
    super.description,
    super.ownerName,
    super.ownerBadges,
    super.offers,
    super.available,
    super.days,
    super.total,
  });

  factory RentalCarModel.fromJson(Map<String, dynamic> j) => RentalCarModel(
        id: asInt(j['id']),
        type: asString(j['type'], 'car'),
        makeModel: asString(j['make_model']),
        seats: asInt(j['seats'], 4),
        photos: asStringList(j['photos']),
        driverId: asIntOrNull(j['driver_id']),
        rentPerDay: asDoubleOrNull(j['rent_per_day']),
        withDriver: asBool(j['with_driver'], true),
        selfDrive: asBool(j['self_drive']),
        fuelIncluded: asBool(j['fuel_included']),
        city: asStringOrNull(j['city']),
        features: asStringList(j['features']),
        description: asStringOrNull(j['description']),
        ownerName: asStringOrNull(j['owner_name']),
        ownerBadges: asStringList(j['owner_badges']),
        offers: OfferModel.listFrom(j['offers']),
        available: j['available'] == null ? null : asBool(j['available']),
        days: asIntOrNull(j['days']),
        total: asDoubleOrNull(j['total']),
      );
}
