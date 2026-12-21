import 'package:get/get.dart';
import 'package:skardu_travel/core/offline/offline_queue.dart';

import '../../domain/repositories/bookings_repository.dart';
import '../../domain/usecases/booking_usecases.dart';
import '../controllers/booking_detail_controller.dart';
import '../controllers/booking_form_controller.dart';
import '../controllers/trips_controller.dart';

class BookingFormBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<BookingsRepository>();
    Get.lazyPut(() => BookingFormController(CreateBooking(repo), ValidatePromo(repo)));
  }
}

class TripsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => TripsController(GetMyBookings(Get.find<BookingsRepository>()), Get.find<OfflineQueueService>()),
        fenix: true);
  }
}

class BookingDetailBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<BookingsRepository>();
    Get.lazyPut(() => BookingDetailController(GetBooking(repo), CancelBooking(repo), UploadPaymentProof(repo),
        report: ReportProblem(repo), reports: GetProblemReports(repo)));
  }
}
