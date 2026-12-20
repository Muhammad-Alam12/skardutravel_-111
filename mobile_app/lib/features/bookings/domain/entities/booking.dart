class Booking {
  final int id;
  final String code;
  final String type;
  final int? userId;
  final int? partnerId;
  final int? hotelId;
  final int? roomId;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final int? tourId;
  final int? fixedRouteId;
  final int? rideRequestId;
  final DateTime? startDate;
  final int guests;
  final double amount;
  final double discount;
  final double commission;
  final String paymentMethod;
  final String paymentStatus;
  final String? paymentProofUrl;
  final String status;
  final DateTime? createdAt;
  final String title;
  final String? guestPhone;
  final String? guestName;

  /// true for a booking saved on the device while offline (not yet on the server).
  final bool queued;

  const Booking({
    required this.id,
    required this.code,
    required this.type,
    required this.status,
    this.userId,
    this.partnerId,
    this.hotelId,
    this.roomId,
    this.checkIn,
    this.checkOut,
    this.tourId,
    this.fixedRouteId,
    this.rideRequestId,
    this.startDate,
    this.guests = 1,
    this.amount = 0,
    this.discount = 0,
    this.commission = 0,
    this.paymentMethod = 'cash',
    this.paymentStatus = 'unpaid',
    this.paymentProofUrl,
    this.createdAt,
    this.title = '',
    this.guestPhone,
    this.guestName,
    this.queued = false,
  });

  bool get canCancel => !queued && (status == 'pending' || status == 'confirmed');
  bool get isActive => status == 'pending' || status == 'confirmed' || status == 'checked_in' || status == 'queued';
  bool get needsPaymentProof => !queued && paymentMethod != 'cash' && paymentProofUrl == null && status != 'cancelled';
  double get payable => amount - discount;
}

class Promo {
  final String code;
  final double percentOff;
  final double maxDiscount;
  const Promo({required this.code, required this.percentOff, required this.maxDiscount});

  double discountFor(double amount) {
    final d = amount * percentOff / 100;
    return maxDiscount > 0 && d > maxDiscount ? maxDiscount : d;
  }
}
