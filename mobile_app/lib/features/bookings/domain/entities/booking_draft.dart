import 'booking.dart';

/// What the user is about to book; passed as the route argument to the booking form.
class BookingDraft {
  final String type; // hotel|ride|tour|rental
  final String title;
  final double unitPrice; // price for one unit (room stay / seat / person)
  final int? roomId;
  final int roomsCount;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final int? fixedRouteId;
  final DateTime? startDate;
  final int? tourId;
  final int guests;
  final int maxUnits;
  final bool pricePerGuest;
  // car rental: unitPrice is the price per day, booked from startDate to endDate (inclusive)
  final int? vehicleId;
  final DateTime? endDate;
  /// Hotel meal plans / extra services the guest may add (priced per stay).
  final List<BookingExtra> extraOptions;
  /// Best live offer shown for an estimate; the server applies the best deal itself.
  final int? offerId;
  final double offerPercent;
  final String? offerTitle;

  const BookingDraft({
    required this.type,
    required this.title,
    required this.unitPrice,
    this.roomId,
    this.roomsCount = 1,
    this.checkIn,
    this.checkOut,
    this.fixedRouteId,
    this.startDate,
    this.tourId,
    this.guests = 1,
    this.maxUnits = 10,
    this.pricePerGuest = false,
    this.vehicleId,
    this.endDate,
    this.extraOptions = const [],
    this.offerId,
    this.offerPercent = 0,
    this.offerTitle,
  });
}
