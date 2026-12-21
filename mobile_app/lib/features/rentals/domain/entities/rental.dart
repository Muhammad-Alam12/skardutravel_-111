import 'package:skardu_travel/features/offers/domain/entities/offer.dart';
import 'package:skardu_travel/features/rides/domain/entities/ride.dart';

/// A vehicle offered for rent by the day (GET /rentals, /rentals/{id}).
class RentalCar extends Vehicle {
  final String? ownerName;
  final List<String> ownerBadges;
  final List<Offer> offers;
  /// Set by GET /rentals/{id}?start_date&end_date.
  final bool? available;
  final int? days;
  final double? total;

  const RentalCar({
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
    this.ownerName,
    this.ownerBadges = const [],
    this.offers = const [],
    this.available,
    this.days,
    this.total,
  });

  double get dailyRate => rentPerDay ?? 0;
  Offer? get bestOffer => Offer.best(offers);

  /// Price for [days] days before any discount.
  double priceFor(int days) => dailyRate * (days < 1 ? 1 : days);

  /// Estimated total after the best live offer.
  double discountedPriceFor(int days) {
    final p = priceFor(days);
    final o = bestOffer;
    return o == null ? p : p - p * o.discountPercent / 100;
  }

  String get driveLabel => withDriver && selfDrive ? 'With driver or self-drive' : (selfDrive ? 'Self-drive' : 'With driver');
}

/// Inclusive number of rental days between two dates (same day = 1).
int rentalDays(DateTime start, DateTime end) {
  final s = DateTime(start.year, start.month, start.day);
  final e = DateTime(end.year, end.month, end.day);
  final d = e.difference(s).inDays + 1;
  return d < 1 ? 1 : d;
}
