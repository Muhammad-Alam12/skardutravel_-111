import 'package:get/get.dart';
import 'package:skardu_travel/features/extras/domain/repositories/extras_repository.dart';
import 'package:skardu_travel/features/extras/domain/usecases/extras_usecases.dart';
import 'package:skardu_travel/features/tours/domain/repositories/tours_repository.dart';
import 'package:skardu_travel/features/tours/domain/usecases/tour_usecases.dart';

import '../../domain/repositories/places_repository.dart';
import '../../domain/usecases/place_usecases.dart';
import '../controllers/place_detail_controller.dart';
import '../controllers/treks_controller.dart';

class PlaceDetailBinding extends Bindings {
  @override
  void dependencies() {
    final places = Get.find<PlacesRepository>();
    final extras = Get.find<ExtrasRepository>();
    Get.lazyPut(() => PlaceDetailController(
          GetPlace(places),
          GetPlaceSeason(places),
          GetWeather(extras),
          GetPlacePosts(extras),
          extras,
        ));
  }
}

class TreksBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => TreksController(GetTreks(Get.find<ToursRepository>())));
  }
}

class TrekDetailBinding extends Bindings {
  @override
  void dependencies() {
    final tours = Get.find<ToursRepository>();
    Get.lazyPut(() => TrekDetailController(GetTrek(tours), GetTours(tours), GetWeather(Get.find<ExtrasRepository>())));
  }
}
