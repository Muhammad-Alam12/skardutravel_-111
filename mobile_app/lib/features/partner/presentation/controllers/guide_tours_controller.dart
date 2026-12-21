import 'package:get/get.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:skardu_travel/features/tours/domain/entities/tour.dart';
import 'package:skardu_travel/features/tours/domain/repositories/tours_repository.dart';
import 'package:skardu_travel/features/tours/domain/usecases/tour_usecases.dart';

import 'editors.dart';

class GuideToursController extends GetxController implements TourEditor {
  GuideToursController(this._mine, this._repo);
  final GetMyTours _mine;
  final ToursRepository _repo;

  final tours = <Tour>[].obs;
  @override
  final treks = <Trek>[].obs;
  final loading = false.obs;
  @override
  final saving = false.obs;

  @override
  bool get isAdmin => false;
  final error = RxnString();

  static const kinds = ['trek', 'experience', 'city_tour', 'safari'];

  @override
  void onInit() {
    super.onInit();
    load();
    _repo.treks().then((r) => r.fold((_) {}, treks.assignAll));
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _mine(const NoParams());
    loading.value = false;
    r.fold((f) => error.value = f.message, tours.assignAll);
  }

  @override
  Future<bool> save(Map<String, dynamic> body, {int? id}) async {
    saving.value = true;
    final r = id == null ? await _repo.createTour(body) : await _repo.updateTour(id, body);
    saving.value = false;
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (_) {
      Snack.ok(id == null ? 'Tour submitted for review' : 'Tour updated');
      load();
      return true;
    });
  }
}
