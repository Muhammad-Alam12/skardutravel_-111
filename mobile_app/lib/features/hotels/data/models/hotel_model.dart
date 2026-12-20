import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/hotel.dart';

class RoomModel extends Room {
  const RoomModel({
    required super.id,
    required super.name,
    required super.capacity,
    required super.quantity,
    required super.pricePerNight,
    super.peakPricePerNight,
    super.photos,
    super.available,
    super.nightlyTotal,
  });

  factory RoomModel.fromJson(Map<String, dynamic> j) => RoomModel(
        id: asInt(j['id']),
        name: asString(j['name']),
        capacity: asInt(j['capacity'], 2),
        quantity: asInt(j['quantity'], 1),
        pricePerNight: asDouble(j['price_per_night']),
        peakPricePerNight: asDoubleOrNull(j['peak_price_per_night']),
        photos: asStringList(j['photos']),
        available: asInt(j['available'], asInt(j['quantity'], 0)),
        nightlyTotal: asDoubleOrNull(j['nightly_total']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'capacity': capacity,
        'quantity': quantity,
        'price_per_night': pricePerNight,
        'peak_price_per_night': peakPricePerNight,
        'photos': photos,
        'available': available,
        'nightly_total': nightlyTotal,
      };
}

class HotelModel extends Hotel {
  const HotelModel({
    required super.id,
    required super.name,
    super.type,
    super.description,
    super.address,
    super.city,
    super.lat,
    super.lng,
    super.amenities,
    super.photos,
    super.phone,
    super.freeCancellationHours,
    super.isFeatured,
    super.ratingAvg,
    super.ratingCount,
    super.fromPrice,
    super.distanceKm,
    super.rooms,
    super.badges,
  });

  factory HotelModel.fromJson(Map<String, dynamic> j) => HotelModel(
        id: asInt(j['id']),
        name: asString(j['name']),
        type: asString(j['type'], 'hotel'),
        description: asStringOrNull(j['description']),
        address: asStringOrNull(j['address']),
        city: asStringOrNull(j['city']),
        lat: asDouble(j['lat']),
        lng: asDouble(j['lng']),
        amenities: asStringList(j['amenities']),
        photos: asStringList(j['photos']),
        phone: asStringOrNull(j['phone']),
        freeCancellationHours: asInt(j['free_cancellation_hours']),
        isFeatured: asBool(j['is_featured']),
        ratingAvg: asDouble(j['rating_avg']),
        ratingCount: asInt(j['rating_count']),
        fromPrice: asDoubleOrNull(j['from_price']),
        distanceKm: asDoubleOrNull(j['distance_km']),
        rooms: asMapList(j['rooms']).map(RoomModel.fromJson).toList(),
        badges: asStringList(j['badges']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'description': description,
        'address': address,
        'city': city,
        'lat': lat,
        'lng': lng,
        'amenities': amenities,
        'photos': photos,
        'phone': phone,
        'free_cancellation_hours': freeCancellationHours,
        'is_featured': isFeatured,
        'rating_avg': ratingAvg,
        'rating_count': ratingCount,
        'from_price': fromPrice,
        'distance_km': distanceKm,
        'rooms': rooms.map((r) => r is RoomModel ? r.toJson() : <String, dynamic>{'id': r.id}).toList(),
        'badges': badges,
      };
}
