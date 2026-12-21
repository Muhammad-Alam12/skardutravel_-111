import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/network/network_info.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';
import 'package:skardu_travel/features/bookings/domain/repositories/bookings_repository.dart';
import 'package:skardu_travel/features/feedback/domain/repositories/feedback_repository.dart';
import 'package:skardu_travel/features/bookings/domain/usecases/booking_usecases.dart';
import 'package:skardu_travel/features/hotels/domain/entities/hotel.dart';
import 'package:skardu_travel/features/hotels/domain/repositories/hotels_repository.dart';
import 'package:skardu_travel/features/hotels/domain/usecases/hotel_usecases.dart';
import 'package:skardu_travel/features/tours/domain/repositories/tours_repository.dart';
import 'package:skardu_travel/features/tours/domain/usecases/tour_usecases.dart';

import '../../domain/repositories/partner_repository.dart';
import '../../domain/usecases/partner_usecases.dart';
import '../controllers/check_in_controller.dart';
import '../controllers/earnings_controller.dart';
import '../controllers/guide_tours_controller.dart';
import '../controllers/host_hotels_controller.dart';
import '../controllers/partner_bookings_controller.dart';
import '../controllers/partner_reviews_controller.dart';
import '../controllers/room_calendar_controller.dart';

class HostHotelsBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<HotelsRepository>();
    // fenix: shared by the list, the hotel form and the rooms page.
    Get.lazyPut(() => HostHotelsController(GetMyHotels(repo), repo, Get.find<ApiClient>()), fenix: true);
  }
}

class PartnerBookingsBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<BookingsRepository>();
    Get.lazyPut(() => PartnerBookingsController(GetPartnerBookings(repo), repo));
  }
}

class CheckInBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => CheckInController(
          CheckInByCode(Get.find<BookingsRepository>()),
          Get.find<PartnerRepository>(),
          Get.find<NetworkInfoImpl>(),
        ));
  }
}

class EarningsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => EarningsController(GetEarnings(Get.find<PartnerRepository>())));
  }
}

class GuideToursBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<ToursRepository>();
    Get.lazyPut(() => GuideToursController(GetMyTours(repo), repo), fenix: true);
  }
}

/// Argument: the [Room] whose calendar to show.
class RoomCalendarBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => RoomCalendarController(Get.find<HotelsRepository>(), Get.arguments as Room));
  }
}

class PartnerReviewsBinding extends Bindings {
  @override
  void dependencies() {
    final u = Get.find<SessionController>().user.value;
    Get.lazyPut(() => PartnerReviewsController(
          Get.find<FeedbackRepository>(),
          role: u?.role ?? 'user',
          userId: u?.id ?? 0,
          hotels: Get.find<HotelsRepository>(),
          tours: Get.find<ToursRepository>(),
        ));
  }
}
