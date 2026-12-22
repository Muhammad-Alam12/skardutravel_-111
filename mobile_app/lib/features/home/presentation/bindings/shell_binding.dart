import 'package:get/get.dart';
import 'package:skardu_travel/features/explore/domain/repositories/explore_repository.dart';
import 'package:skardu_travel/features/explore/domain/usecases/explore_usecases.dart';
import 'package:skardu_travel/features/explore/presentation/controllers/explore_controllers.dart';
import 'package:skardu_travel/features/bookings/presentation/bindings/bookings_binding.dart';
import 'package:skardu_travel/features/hotels/domain/repositories/hotels_repository.dart';
import 'package:skardu_travel/features/hotels/domain/usecases/hotel_usecases.dart';
import 'package:skardu_travel/features/map/presentation/bindings/map_binding.dart';
import 'package:skardu_travel/features/places/domain/repositories/places_repository.dart';
import 'package:skardu_travel/features/places/domain/usecases/place_usecases.dart';
import 'package:skardu_travel/features/profile/presentation/bindings/profile_binding.dart';
import 'package:skardu_travel/features/roads/domain/repositories/roads_repository.dart';
import 'package:skardu_travel/features/roads/domain/usecases/road_usecases.dart';

import '../controllers/home_controller.dart';
import '../controllers/shell_controller.dart';

/// The shell hosts four tabs, so it wires the controllers of all of them.
class ShellBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(ShellController.new);
    Get.lazyPut(
      () => HomeController(
        GetHotels(Get.find<HotelsRepository>()),
        GetRoads(Get.find<RoadsRepository>()),
        GetPlaces(Get.find<PlacesRepository>()),
      ),
      fenix: true,
    );
    Get.lazyPut(() => DestinationsController(GetDestinations(Get.find<ExploreRepository>())), fenix: true);
    Get.lazyPut(() => FlightsController(GetFlightConditions(Get.find<ExploreRepository>())), fenix: true);
    MapBinding().dependencies();
    TripsBinding().dependencies();
    ProfileBinding().dependencies();
  }
}
