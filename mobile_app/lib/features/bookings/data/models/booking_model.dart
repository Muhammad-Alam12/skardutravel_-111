import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/booking.dart';

class BookingModel extends Booking {
  const BookingModel({
    required super.id,
    required super.code,
    required super.type,
    required super.status,
    super.userId,
    super.partnerId,
    super.hotelId,
    super.roomId,
    super.checkIn,
    super.checkOut,
    super.tourId,
    super.fixedRouteId,
    super.rideRequestId,
    super.startDate,
    super.guests,
    super.amount,
    super.discount,
    super.commission,
    super.paymentMethod,
    super.paymentStatus,
    super.paymentProofUrl,
    super.createdAt,
    super.title,
    super.guestPhone,
    super.guestName,
    super.partnerName,
    super.partnerPhone,
    super.queued,
    super.vehicleId,
    super.endDate,
    super.offerId,
    super.extras,
  });

  factory BookingModel.fromJson(Map<String, dynamic> j) {
    final user = asMap(j['user']);
    return BookingModel(
      id: asInt(j['id']),
      code: asString(j['code']),
      type: asString(j['type'], 'hotel'),
      status: asString(j['status'], 'pending'),
      userId: asIntOrNull(j['user_id']),
      partnerId: asIntOrNull(j['partner_id']),
      hotelId: asIntOrNull(j['hotel_id']),
      roomId: asIntOrNull(j['room_id']),
      checkIn: asDateTime(j['check_in']),
      checkOut: asDateTime(j['check_out']),
      tourId: asIntOrNull(j['tour_id']),
      fixedRouteId: asIntOrNull(j['fixed_route_id']),
      rideRequestId: asIntOrNull(j['ride_request_id']),
      startDate: asDateTime(j['start_date']),
      guests: asInt(j['guests'], 1),
      amount: asDouble(j['amount']),
      discount: asDouble(j['discount']),
      commission: asDouble(j['commission']),
      paymentMethod: asString(j['payment_method'], 'cash'),
      paymentStatus: asString(j['payment_status'], 'unpaid'),
      paymentProofUrl: asStringOrNull(j['payment_proof_url']),
      createdAt: asDateTime(j['created_at']),
      title: asString(j['title'], asString(j['type'])),
      guestPhone: asStringOrNull(j['guest_phone'] ?? user['phone']),
      guestName: asStringOrNull(j['guest_name'] ?? user['full_name']),
      partnerName: asStringOrNull(j['partner_name']),
      partnerPhone: asStringOrNull(j['partner_phone']),
      queued: asBool(j['_queued']),
      vehicleId: asIntOrNull(j['vehicle_id']),
      endDate: asDateTime(j['end_date']),
      offerId: asIntOrNull(j['offer_id']),
      extras: extrasFromJson(j['extras']),
    );
  }

  /// [{name, price}] or plain names.
  static List<BookingExtra> extrasFromJson(dynamic v) {
    if (v is! List) return const [];
    return v.where((e) => e != null).map((e) {
      if (e is Map) {
        final m = asMap(e);
        return BookingExtra(asString(m['name']), asDouble(m['price']));
      }
      return BookingExtra(e.toString(), 0);
    }).toList();
  }

  /// A local placeholder for a booking waiting in the offline queue.
  factory BookingModel.queued(Map<String, dynamic> payload, String title) => BookingModel(
        id: 0,
        code: asString(payload['client_ref']).split('-').first.toUpperCase(),
        type: asString(payload['type'], 'hotel'),
        status: 'queued',
        checkIn: asDateTime(payload['check_in']),
        checkOut: asDateTime(payload['check_out']),
        startDate: asDateTime(payload['start_date']),
        endDate: asDateTime(payload['end_date']),
        vehicleId: asIntOrNull(payload['vehicle_id']),
        guests: asInt(payload['guests'], 1),
        paymentMethod: asString(payload['payment_method'], 'cash'),
        title: title,
        queued: true,
      );

  static Promo promoFromJson(Map<String, dynamic> j) => Promo(
        code: asString(j['code']),
        percentOff: asDouble(j['percent_off']),
        maxDiscount: asDouble(j['max_discount']),
      );
}
