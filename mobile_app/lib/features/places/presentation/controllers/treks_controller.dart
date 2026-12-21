import 'package:get/get.dart';
import 'package:skardu_travel/features/extras/domain/entities/extras_entities.dart';
import 'package:skardu_travel/features/extras/domain/usecases/extras_usecases.dart';
import 'package:skardu_travel/features/tours/domain/entities/tour.dart';
import 'package:skardu_travel/features/tours/domain/usecases/tour_usecases.dart';

class TreksController extends GetxController {
  TreksController(this._treks);
  final GetTreks _treks;

  final treks = <Trek>[].obs;
  final loading = false.obs;
  final error = RxnString();
  final difficulty = RxnString();
  String _q = '';

  List<Trek> get visible =>
      difficulty.value == null ? treks : treks.where((t) => t.difficulty == difficulty.value).toList();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _treks(_q.isEmpty ? null : _q);
    loading.value = false;
    r.fold((f) => error.value = f.message, treks.assignAll);
  }

  void search(String q) {
    _q = q.trim();
    load();
  }
}

class TrekDetailController extends GetxController {
  TrekDetailController(this._trek, this._tours, this._weather);
  final GetTrek _trek;
  final GetTours _tours;
  final GetWeather _weather;

  final trek = Rxn<Trek>();
  final tours = <Tour>[].obs;
  final weather = Rxn<Weather>();
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    final a = Get.arguments;
    if (a is Trek) {
      trek.value = a;
      _weatherFor(a);
    }
    _id = a is Trek ? a.id : (a is int ? a : 0);
    load();
  }

  int _id = 0;

  Future<void> load() async {
    if (_id <= 0) {
      error.value = 'Trek not found';
      return;
    }
    error.value = null;
    _tours(TourQuery(trekId: _id)).then((r) => r.fold((_) {}, tours.assignAll));
    final r = await _trek(_id);
    r.fold((f) {
      if (trek.value == null) error.value = f.message;
    }, (t) {
      trek.value = t;
      _weatherFor(t);
    });
  }

  void _weatherFor(Trek t) {
    if (weather.value != null || t.lat == null || t.lng == null) return;
    _weather(LatLngParams(t.lat!, t.lng!)).then((r) => r.fold((_) {}, (w) => weather.value = w));
  }
}
