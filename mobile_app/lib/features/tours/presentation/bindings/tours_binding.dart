import 'package:get/get.dart';

import '../../domain/repositories/tours_repository.dart';
import '../../domain/usecases/tour_usecases.dart';
import '../controllers/tour_detail_controller.dart';
import '../controllers/tours_controller.dart';

class ToursBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<ToursRepository>();
    Get.lazyPut(() => ToursController(GetTours(repo), GetTreks(repo)));
  }
}

class TourDetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => TourDetailController(GetTour(Get.find<ToursRepository>())));
  }
}
