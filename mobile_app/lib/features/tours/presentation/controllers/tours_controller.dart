import 'package:get/get.dart';

import '../../domain/entities/tour.dart';
import '../../domain/usecases/tour_usecases.dart';

class ToursController extends GetxController {
  ToursController(this._tours, this._treks);
  final GetTours _tours;
  final GetTreks _treks;

  final tours = <Tour>[].obs;
  final treks = <Trek>[].obs;
  final loading = false.obs;
  final error = RxnString();
  final kind = RxnString();
  final trekFilter = Rxn<Trek>();
  String _q = '';

  static const kinds = ['trek', 'experience', 'city_tour', 'safari']; // backend TourIn.kind values

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final results = await Future.wait([
      _tours(TourQuery(q: _q, kind: kind.value, trekId: trekFilter.value?.id)),
      _treks(_q.isEmpty ? null : _q),
    ]);
    loading.value = false;
    results[0].fold((f) => error.value = f.message, (d) => tours.assignAll(d as List<Tour>));
    results[1].fold((_) {}, (d) => treks.assignAll(d as List<Trek>));
  }

  void search(String q) {
    _q = q.trim();
    load();
  }

  void setKind(String? k) {
    kind.value = k;
    load();
  }

  void filterByTrek(Trek? t) {
    trekFilter.value = t;
    load();
  }
}
