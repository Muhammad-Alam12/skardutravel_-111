import 'package:get/get.dart';
import 'package:skardu_travel/core/network/realtime_service.dart';
import 'package:skardu_travel/features/map/domain/repositories/map_repository.dart';
import 'package:skardu_travel/features/map/domain/usecases/map_usecases.dart';

import '../../domain/repositories/rides_repository.dart';
import '../../domain/usecases/ride_usecases.dart';
import '../controllers/create_ride_controller.dart';
import '../controllers/driver_controller.dart';
import '../controllers/ride_offers_controller.dart';
import '../controllers/rides_controller.dart';

class RidesBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<RidesRepository>();
    Get.lazyPut(() => RidesController(SearchFixedRoutes(repo), GetMyRideRequests(repo)));
  }
}

class CreateRideBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => CreateRideController(CreateRideRequest(Get.find<RidesRepository>()), Geocode(Get.find<MapRepository>())));
  }
}

class RideOffersBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<RidesRepository>();
    Get.lazyPut(() => RideOffersController(GetRideOffers(repo), AcceptRideOffer(repo), repo, Get.find<RealtimeService>()));
  }
}

class DriverBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => DriverController(Get.find<RidesRepository>(), Get.find<RealtimeService>()));
  }
}
