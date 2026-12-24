import 'package:get/get.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/features/extras/domain/repositories/extras_repository.dart';
import 'package:skardu_travel/features/places/domain/repositories/places_repository.dart';
import 'package:skardu_travel/features/places/domain/usecases/place_usecases.dart';
import 'package:skardu_travel/features/roads/domain/repositories/roads_repository.dart';
import 'package:skardu_travel/features/roads/domain/usecases/road_usecases.dart';

import '../../domain/repositories/map_repository.dart';
import '../../domain/usecases/map_usecases.dart';
import '../controllers/offline_regions_controller.dart';
import '../controllers/travel_map_controller.dart';

class MapBinding extends Bindings {
  @override
  void dependencies() {
    final places = Get.find<PlacesRepository>();
    Get.lazyPut(
      () => TravelMapController(GetPlaces(places), GetPlaceCategories(places), GetRoute(Get.find<MapRepository>()),
          Get.find<ExtrasRepository>(),
          roads: Get.isRegistered<RoadsRepository>() ? GetRoads(Get.find<RoadsRepository>()) : null,
          storage: Get.isRegistered<LocalStorage>() ? Get.find<LocalStorage>() : null),
      fenix: true,
    );
  }
}

class OfflineRegionsBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<MapRepository>();
    Get.lazyPut(() => OfflineRegionsController(GetRegions(repo), SyncOfflineData(repo), Get.find<LocalStorage>()));
  }
}
