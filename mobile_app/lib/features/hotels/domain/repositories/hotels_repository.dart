import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/hotel.dart';
import '../entities/room_day.dart';

class HotelFilter {
  final String? q;
  final String? city;
  final int? regionId;
  final double? lat;
  final double? lng;
  final double? radiusKm;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final int? guests;
  final double? minPrice;
  final double? maxPrice;
  final String? amenity;
  final bool freeCancellation;
  final String? sort; // price|rating|distance
  final bool featuredOnly;

  /// Paging (the server returns at most [limit] hotels per call).
  final int limit;
  final int offset;

  const HotelFilter({
    this.q,
    this.city,
    this.regionId,
    this.lat,
    this.lng,
    this.radiusKm,
    this.checkIn,
    this.checkOut,
    this.guests,
    this.minPrice,
    this.maxPrice,
    this.amenity,
    this.freeCancellation = false,
    this.sort,
    this.featuredOnly = false,
    this.limit = 50,
    this.offset = 0,
  });

  Map<String, dynamic> toQuery() => {
        'q': q,
        'city': city,
        'region_id': regionId,
        'lat': lat,
        'lng': lng,
        'radius_km': radiusKm,
        'check_in': checkIn == null ? null : Fmt.apiDate(checkIn!),
        'check_out': checkOut == null ? null : Fmt.apiDate(checkOut!),
        'guests': guests,
        'min_price': minPrice,
        'max_price': maxPrice,
        'amenity': amenity,
        'free_cancellation': freeCancellation ? true : null,
        'sort': sort,
        'limit': limit,
        if (offset > 0) 'offset': offset,
      };

  /// The same search, one page further.
  HotelFilter page(int offset, {int? limit}) => HotelFilter(
        q: q,
        city: city,
        regionId: regionId,
        lat: lat,
        lng: lng,
        radiusKm: radiusKm,
        checkIn: checkIn,
        checkOut: checkOut,
        guests: guests,
        minPrice: minPrice,
        maxPrice: maxPrice,
        amenity: amenity,
        freeCancellation: freeCancellation,
        sort: sort,
        featuredOnly: featuredOnly,
        limit: limit ?? this.limit,
        offset: offset,
      );

  HotelFilter copyWith({
    String? q,
    DateTime? checkIn,
    DateTime? checkOut,
    int? guests,
    double? minPrice,
    double? maxPrice,
    String? amenity,
    bool? freeCancellation,
    String? sort,
    bool clearPrices = false,
    bool clearAmenity = false,
  }) =>
      HotelFilter(
        q: q ?? this.q,
        city: city,
        regionId: regionId,
        lat: lat,
        lng: lng,
        radiusKm: radiusKm,
        checkIn: checkIn ?? this.checkIn,
        checkOut: checkOut ?? this.checkOut,
        guests: guests ?? this.guests,
        minPrice: clearPrices ? null : (minPrice ?? this.minPrice),
        maxPrice: clearPrices ? null : (maxPrice ?? this.maxPrice),
        amenity: clearAmenity ? null : (amenity ?? this.amenity),
        freeCancellation: freeCancellation ?? this.freeCancellation,
        sort: sort ?? this.sort,
        featuredOnly: featuredOnly,
        limit: limit,
      );
}

abstract class HotelsRepository {
  Future<Result<List<Hotel>>> getHotels(HotelFilter filter);
  Future<Result<Hotel>> getHotel(int id, {DateTime? checkIn, DateTime? checkOut});
  // host
  Future<Result<List<Hotel>>> myHotels();
  Future<Result<Hotel>> createHotel(Map<String, dynamic> body);
  Future<Result<Hotel>> updateHotel(int id, Map<String, dynamic> body);
  Future<Result<void>> addRoom(int hotelId, Map<String, dynamic> body);
  Future<Result<void>> updateRoom(int roomId, Map<String, dynamic> body);
  Future<Result<void>> deleteRoom(int roomId);
  Future<Result<void>> blockRoom(int roomId, List<DateTime> days, int count);
  /// Nights from [start] (max 90): free, booked and blocked rooms each night.
  Future<Result<List<RoomDay>>> roomCalendar(int roomId, DateTime start, int days);
}
