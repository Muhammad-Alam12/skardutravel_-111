import 'package:skardu_travel/core/utils/formatters.dart';

import 'rental.dart';

/// Filters for GET /rentals. [matches] repeats them locally (used to filter a cached list).
class RentalFilter {
  final String? city;
  final String? type;
  final bool? selfDrive;
  final bool? withDriver;
  final int? seats;
  final double? maxPrice;
  final DateTime? startDate;
  final DateTime? endDate;
  final String sort; // price | seats

  const RentalFilter({
    this.city,
    this.type,
    this.selfDrive,
    this.withDriver,
    this.seats,
    this.maxPrice,
    this.startDate,
    this.endDate,
    this.sort = 'price',
  });

  static const types = ['car', 'jeep', '4x4', 'coaster', 'van', 'bike'];

  Map<String, dynamic> toQuery() => {
        'city': city,
        'type': type,
        'self_drive': selfDrive,
        'with_driver': withDriver,
        'seats': seats,
        'max_price': maxPrice,
        'start_date': startDate == null ? null : Fmt.apiDate(startDate!),
        'end_date': endDate == null ? null : Fmt.apiDate(endDate!),
        'sort': sort,
      };

  bool matches(RentalCar v) {
    if (!v.forRent) return false;
    if (city != null && city!.isNotEmpty && !(v.city ?? '').toLowerCase().contains(city!.toLowerCase())) return false;
    if (type != null && v.type != type) return false;
    if (selfDrive != null && v.selfDrive != selfDrive) return false;
    if (withDriver != null && v.withDriver != withDriver) return false;
    if (seats != null && v.seats < seats!) return false;
    if (maxPrice != null && v.dailyRate > maxPrice!) return false;
    return true;
  }

  /// Applies the filter and sort to a list (cheapest first, or most seats first).
  List<RentalCar> apply(Iterable<RentalCar> list) {
    final out = list.where(matches).toList();
    out.sort((a, b) => sort == 'seats' ? b.seats.compareTo(a.seats) : a.dailyRate.compareTo(b.dailyRate));
    return out;
  }

  int? get days => startDate != null && endDate != null ? rentalDays(startDate!, endDate!) : null;

  RentalFilter copyWith({
    String? city,
    String? type,
    bool? selfDrive,
    bool? withDriver,
    int? seats,
    double? maxPrice,
    DateTime? startDate,
    DateTime? endDate,
    String? sort,
    bool clearType = false,
    bool clearDrive = false,
    bool clearSeats = false,
    bool clearPrice = false,
    bool clearDates = false,
  }) =>
      RentalFilter(
        city: city ?? this.city,
        type: clearType ? null : (type ?? this.type),
        selfDrive: clearDrive ? null : (selfDrive ?? this.selfDrive),
        withDriver: clearDrive ? null : (withDriver ?? this.withDriver),
        seats: clearSeats ? null : (seats ?? this.seats),
        maxPrice: clearPrice ? null : (maxPrice ?? this.maxPrice),
        startDate: clearDates ? null : (startDate ?? this.startDate),
        endDate: clearDates ? null : (endDate ?? this.endDate),
        sort: sort ?? this.sort,
      );
}
