import 'dart:io';

import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:skardu_travel/core/widgets/snack.dart';

import '../../domain/entities/booking.dart';
import '../../domain/entities/problem_report.dart';
import '../../domain/usecases/booking_usecases.dart';

class BookingDetailController extends GetxController {
  BookingDetailController(this._get, this._cancel, this._proof, {ReportProblem? report, GetProblemReports? reports})
      : _report = report,
        _reports = reports;
  final GetBooking _get;
  final CancelBooking _cancel;
  final UploadPaymentProof _proof;
  final ReportProblem? _report;
  final GetProblemReports? _reports;

  final booking = Rxn<Booking>();
  final busy = false.obs;
  final error = RxnString();

  /// Problems the traveler reported on this booking, newest first.
  final problems = <ProblemReport>[].obs;
  final reporting = false.obs;

  bool get hasOpenProblem => problems.any((p) => p.isOpen);

  @override
  void onInit() {
    super.onInit();
    final a = Get.arguments;
    if (a is Booking) {
      booking.value = a;
      if (!a.queued) refreshBooking();
    } else if (a is int) {
      _load(a);
    }
  }

  Future<void> _load(int id) async {
    final r = await _get(id);
    r.fold((f) => error.value = f.message, (b) => booking.value = b);
    loadProblems();
  }

  Future<void> loadProblems() async {
    final b = booking.value;
    if (b == null || b.queued || _reports == null) return;
    final r = await _reports(b.id);
    r.fold((_) {}, problems.assignAll);
  }

  /// Returns true when the report was sent.
  Future<bool> reportProblem(String reason) async {
    final b = booking.value;
    if (b == null || _report == null) return false;
    reporting.value = true;
    final r = await _report(ProblemParams(b.id, reason));
    reporting.value = false;
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (p) {
      problems.insert(0, p);
      Snack.ok('report_sent'.tr);
      return true;
    });
  }

  Future<void> refreshBooking() async {
    final b = booking.value;
    if (b == null || b.queued) return;
    await _load(b.id);
  }

  Future<void> cancel() async {
    final b = booking.value;
    if (b == null) return;
    busy.value = true;
    final r = await _cancel(b.id);
    busy.value = false;
    r.fold((f) => Snack.error(f.message), (nb) {
      booking.value = nb;
      Snack.ok('Booking cancelled');
    });
  }

  Future<void> uploadProof() async {
    final b = booking.value;
    if (b == null) return;
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 1600);
    if (picked == null) return;
    busy.value = true;
    final r = await _proof(ProofParams(b.id, File(picked.path)));
    busy.value = false;
    r.fold((f) => Snack.error(f.message), (nb) {
      booking.value = nb;
      Snack.ok('Payment proof sent. The partner will verify it.');
    });
  }
}
