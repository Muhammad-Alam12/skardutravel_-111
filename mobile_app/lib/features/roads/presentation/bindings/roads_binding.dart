import 'package:get/get.dart';

import '../../domain/repositories/roads_repository.dart';
import '../../domain/usecases/road_usecases.dart';
import '../controllers/roads_controller.dart';

class RoadsBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<RoadsRepository>();
    Get.lazyPut(() => RoadsController(GetRoads(repo), ReportRoad(repo)));
  }
}
