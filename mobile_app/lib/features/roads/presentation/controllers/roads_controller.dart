import 'package:get/get.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/location.dart';
import 'package:skardu_travel/core/widgets/snack.dart';

import '../../domain/entities/road_status.dart';
import '../../domain/repositories/roads_repository.dart';
import '../../domain/usecases/road_usecases.dart';

class RoadsController extends GetxController {
  RoadsController(this._getRoads, this._report);
  final GetRoads _getRoads;
  final ReportRoad _report;

  final roads = <RoadStatus>[].obs;
  final loading = false.obs;
  final error = RxnString();

  static const statuses = ['open', 'partial', 'closed', 'landslide', 'snow'];

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _getRoads(const NoParams());
    loading.value = false;
    r.fold((f) => error.value = f.message, roads.assignAll);
  }

  Future<bool> report(String roadName, String status, String note) async {
    final pos = await LocationHelper.current();
    final r = await _report(RoadReport(roadName: roadName, status: status, note: note, lat: pos?.latitude, lng: pos?.longitude));
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (_) {
      Snack.ok('Thanks! Your report helps other travelers.');
      load();
      return true;
    });
  }
}
