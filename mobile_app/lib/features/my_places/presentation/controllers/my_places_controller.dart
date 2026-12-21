import 'package:get/get.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:skardu_travel/features/places/domain/entities/place.dart';

import '../../domain/usecases/my_places_usecases.dart';

/// "My places": what I added, with its review status.
class MyPlacesController extends GetxController {
  MyPlacesController(this._mine, this._delete);
  final GetMyPlaces _mine;
  final DeleteMyPlace _delete;

  final places = <Place>[].obs;
  final loading = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _mine(const NoParams());
    loading.value = false;
    r.fold((f) => error.value = f.message, places.assignAll);
  }

  Future<void> delete(Place p) async {
    final r = await _delete(p.id);
    r.fold((f) => Snack.error(f.message), (_) {
      places.remove(p);
      Snack.ok('Place deleted');
    });
  }
}
