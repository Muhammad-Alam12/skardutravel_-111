import 'package:get/get.dart';
import 'package:skardu_travel/features/places/domain/entities/place.dart';

import '../../domain/repositories/my_places_repository.dart';
import '../../domain/usecases/my_places_usecases.dart';
import '../controllers/add_place_controller.dart';
import '../controllers/my_places_controller.dart';

class AddPlaceBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<MyPlacesRepository>();
    final a = Get.arguments;
    Get.lazyPut(() => AddPlaceController(SubmitPlace(repo), repo, editing: a is Place ? a : null));
  }
}

class MyPlacesBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<MyPlacesRepository>();
    Get.lazyPut(() => MyPlacesController(GetMyPlaces(repo), DeleteMyPlace(repo)));
  }
}
