import 'package:skardu_travel/features/hotels/domain/entities/hotel.dart';
import 'package:skardu_travel/features/places/domain/entities/place.dart';
import 'package:skardu_travel/features/rides/domain/entities/ride.dart';
import 'package:skardu_travel/features/tours/domain/entities/tour.dart';

/// Result of the global search (GET /search) or of the offline fallback.
class SearchResults {
  final List<Hotel> hotels;
  final List<Place> places;
  final List<Trek> treks;
  final List<Tour> tours;
  final List<FixedRoute> routes;

  /// true when built from the offline copy (/sync data) instead of the server.
  final bool offline;

  const SearchResults({
    this.hotels = const [],
    this.places = const [],
    this.treks = const [],
    this.tours = const [],
    this.routes = const [],
    this.offline = false,
  });

  bool get isEmpty => hotels.isEmpty && places.isEmpty && treks.isEmpty && tours.isEmpty && routes.isEmpty;
  int get count => hotels.length + places.length + treks.length + tours.length + routes.length;
}
