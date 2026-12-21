import 'package:skardu_travel/features/hotels/domain/entities/hotel.dart';
import 'package:skardu_travel/features/places/domain/entities/place.dart';

/// What a traveler fills in on the "Add a place" form.
class NewPlace {
  final String name;
  final String category;
  final String? description;
  final String? address;
  final double? lat;
  final double? lng;
  final int? regionId;
  final List<String> photos;
  final double? entryFee;
  final String? openingHours;

  const NewPlace({
    required this.name,
    required this.category,
    this.description,
    this.address,
    this.lat,
    this.lng,
    this.regionId,
    this.photos = const [],
    this.entryFee,
    this.openingHours,
  });

  /// Categories offered in the form (the backend accepts any string).
  static const categories = [
    'lake', 'viewpoint', 'waterfall', 'meadow', 'fort', 'attraction', 'restaurant', 'cafe',
    'handicraft', 'campsite', 'hotel', 'fuel', 'hospital', 'other',
  ];

  /// First problem with the input, or null when it can be sent.
  String? validate() {
    if (name.trim().length < 2) return 'Give the place a name (at least 2 letters)';
    if (category.trim().isEmpty) return 'Choose a category';
    if (lat == null || lng == null) return 'Drop a pin on the map';
    if (lat! < -90 || lat! > 90 || lng! < -180 || lng! > 180) return 'The map pin is not valid';
    if (entryFee != null && entryFee! < 0) return 'Entry fee cannot be negative';
    return null;
  }

  static String? _clean(String? v) => (v == null || v.trim().isEmpty) ? null : v.trim();

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'category': category,
        'description': _clean(description),
        'address': _clean(address),
        'lat': lat,
        'lng': lng,
        if (regionId != null) 'region_id': regionId,
        'photos': photos,
        'entry_fee': entryFee,
        'opening_hours': _clean(openingHours),
      };
}

/// GET /nearby/everything: approved places and hotels around a point.
class NearbyEverything {
  final List<Place> places;
  final List<Hotel> hotels;
  const NearbyEverything({this.places = const [], this.hotels = const []});
}
