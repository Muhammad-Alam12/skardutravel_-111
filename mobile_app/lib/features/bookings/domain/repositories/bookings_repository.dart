import 'dart:io';

import 'package:skardu_travel/core/utils/result.dart';

import '../entities/booking.dart';
import '../entities/problem_report.dart';

class CreateBookingParams {
  final String type;
  final String title;
  final int? roomId;
  final int? roomsCount;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final int? fixedRouteId;
  final DateTime? startDate;
  final int? tourId;
  final int guests;
  final String paymentMethod;
  final String? promoCode;
  final String? notes;
  final String clientRef;
  final int? vehicleId;
  final DateTime? endDate;
  final int? offerId;
  final List<String> extras;

  const CreateBookingParams({
    required this.type,
    required this.title,
    required this.guests,
    required this.paymentMethod,
    required this.clientRef,
    this.roomId,
    this.roomsCount,
    this.checkIn,
    this.checkOut,
    this.fixedRouteId,
    this.startDate,
    this.tourId,
    this.promoCode,
    this.notes,
    this.vehicleId,
    this.endDate,
    this.offerId,
    this.extras = const [],
  });

  static String _d(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
        'type': type,
        if (roomId != null) 'room_id': roomId,
        if (roomsCount != null) 'rooms_count': roomsCount,
        if (checkIn != null) 'check_in': _d(checkIn!),
        if (checkOut != null) 'check_out': _d(checkOut!),
        if (fixedRouteId != null) 'fixed_route_id': fixedRouteId,
        if (startDate != null) 'start_date': _d(startDate!),
        if (tourId != null) 'tour_id': tourId,
        if (vehicleId != null) 'vehicle_id': vehicleId,
        if (endDate != null) 'end_date': _d(endDate!),
        if (offerId != null) 'offer_id': offerId,
        if (extras.isNotEmpty) 'extras': extras,
        'guests': guests,
        'payment_method': paymentMethod,
        if (promoCode != null && promoCode!.isNotEmpty) 'promo_code': promoCode,
        if (notes != null && notes!.isNotEmpty) 'notes': notes,
        'client_ref': clientRef,
      };
}

abstract class BookingsRepository {
  /// Online: creates on the server. Offline: queues it and returns a `queued` booking.
  Future<Result<Booking>> create(CreateBookingParams params);
  Future<Result<List<Booking>>> mine();
  Future<Result<List<Booking>>> partner();
  Future<Result<Booking>> get(int id);
  Future<Result<Booking>> cancel(int id);
  Future<Result<Booking>> confirm(int id);
  Future<Result<Booking>> reject(int id);
  Future<Result<Booking>> complete(int id);
  Future<Result<Booking>> markPaid(int id);
  Future<Result<Booking>> checkIn(String code);
  Future<Result<Booking>> uploadPaymentProof(int id, File image);
  Future<Result<Promo>> promo(String code);

  /// "Report a problem": opens a dispute support resolves.
  Future<Result<ProblemReport>> reportProblem(int bookingId, String reason);
  Future<Result<List<ProblemReport>>> problemReports(int bookingId);
}
