import 'dart:io';

import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/booking.dart';
import '../entities/problem_report.dart';
import '../repositories/bookings_repository.dart';

class CreateBooking extends UseCase<Booking, CreateBookingParams> {
  const CreateBooking(this._repo);
  final BookingsRepository _repo;
  @override
  Future<Result<Booking>> call(CreateBookingParams params) => _repo.create(params);
}

class GetMyBookings extends UseCase<List<Booking>, NoParams> {
  const GetMyBookings(this._repo);
  final BookingsRepository _repo;
  @override
  Future<Result<List<Booking>>> call(NoParams params) => _repo.mine();
}

class GetPartnerBookings extends UseCase<List<Booking>, NoParams> {
  const GetPartnerBookings(this._repo);
  final BookingsRepository _repo;
  @override
  Future<Result<List<Booking>>> call(NoParams params) => _repo.partner();
}

class GetBooking extends UseCase<Booking, int> {
  const GetBooking(this._repo);
  final BookingsRepository _repo;
  @override
  Future<Result<Booking>> call(int params) => _repo.get(params);
}

class CancelBooking extends UseCase<Booking, int> {
  const CancelBooking(this._repo);
  final BookingsRepository _repo;
  @override
  Future<Result<Booking>> call(int params) => _repo.cancel(params);
}

class ProofParams {
  final int bookingId;
  final File image;
  const ProofParams(this.bookingId, this.image);
}

class UploadPaymentProof extends UseCase<Booking, ProofParams> {
  const UploadPaymentProof(this._repo);
  final BookingsRepository _repo;
  @override
  Future<Result<Booking>> call(ProofParams params) => _repo.uploadPaymentProof(params.bookingId, params.image);
}

class ValidatePromo extends UseCase<Promo, String> {
  const ValidatePromo(this._repo);
  final BookingsRepository _repo;
  @override
  Future<Result<Promo>> call(String params) => _repo.promo(params);
}

class CheckInByCode extends UseCase<Booking, String> {
  const CheckInByCode(this._repo);
  final BookingsRepository _repo;
  @override
  Future<Result<Booking>> call(String params) => _repo.checkIn(params);
}

class ProblemParams {
  final int bookingId;
  final String reason;
  const ProblemParams(this.bookingId, this.reason);
}

/// Traveler reports a problem with a booking; needs a short description.
class ReportProblem extends UseCase<ProblemReport, ProblemParams> {
  const ReportProblem(this._repo);
  final BookingsRepository _repo;
  static const minLength = 10;
  @override
  Future<Result<ProblemReport>> call(ProblemParams params) async {
    final reason = params.reason.trim();
    if (reason.length < minLength) return const Err(ValidationFailure('Please describe the problem in a few words'));
    return _repo.reportProblem(params.bookingId, reason);
  }
}

class GetProblemReports extends UseCase<List<ProblemReport>, int> {
  const GetProblemReports(this._repo);
  final BookingsRepository _repo;
  @override
  Future<Result<List<ProblemReport>>> call(int params) => _repo.problemReports(params);
}
