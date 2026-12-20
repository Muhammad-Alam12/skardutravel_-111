/// What the user is about to book; passed as the route argument to the booking form.
class BookingDraft {
  final String type; // hotel|ride|tour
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
  });
}
