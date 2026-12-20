import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/location.dart';
import 'package:skardu_travel/features/map/domain/entities/map_entities.dart';
import 'package:skardu_travel/features/map/domain/usecases/map_usecases.dart';

import '../../domain/entities/extras_entities.dart';
import '../../domain/repositories/extras_repository.dart';
import '../../domain/usecases/extras_usecases.dart';

class BudgetController extends GetxController {
  BudgetController(this._estimate);
  final EstimateBudget _estimate;

  final days = 5.obs;
  final people = 2.obs;
  final hotelLevel = 'mid'.obs;
  final vehicle = 'car'.obs;
  final distanceKm = 700.0.obs;
  final result = Rxn<BudgetEstimate>();
  final loading = false.obs;
  final error = RxnString();

  static const hotelLevels = ['budget', 'mid', 'luxury'];
  static const vehicles = ['none', 'car', 'jeep', '4x4'];

  Future<void> calculate() async {
    loading.value = true;
    error.value = null;
    final r = await _estimate(BudgetInput(
      days: days.value,
      people: people.value,
      hotelLevel: hotelLevel.value,
      vehicle: vehicle.value,
      distanceKm: distanceKm.value,
    ));
    loading.value = false;
    r.fold((f) => error.value = f.message, (b) => result.value = b);
  }
}

class PackingController extends GetxController {
  PackingController(this._list, this._repo);
  final GetPackingList _list;
  final ExtrasRepository _repo;

  final season = 'summer'.obs;
  final activity = 'city'.obs;
  final items = <PackingItem>[].obs;
  final checks = <String, bool>{}.obs;
  final loading = false.obs;
  final error = RxnString();

  static const seasons = ['spring', 'summer', 'autumn', 'winter'];
  static const activities = ['city', 'trek', 'camping', 'jeep_safari'];

  String get key => PackingParams(season.value, activity.value).key;
  int get done => items.where((i) => checks[i.name] ?? false).length;

  @override
  void onInit() {
    super.onInit();
    final m = DateTime.now().month;
    season.value = m >= 3 && m <= 5 ? 'spring' : (m >= 6 && m <= 8 ? 'summer' : (m >= 9 && m <= 11 ? 'autumn' : 'winter'));
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    checks.assignAll(_repo.packingChecks(key));
    final r = await _list(PackingParams(season.value, activity.value));
    loading.value = false;
    r.fold((f) => error.value = f.message, items.assignAll);
  }

  void setSeason(String s) {
    season.value = s;
    load();
  }

  void setActivity(String a) {
    activity.value = a;
    load();
  }

  Future<void> toggle(PackingItem item, bool value) async {
    checks[item.name] = value;
    await _repo.savePackingChecks(key, Map<String, bool>.from(checks));
  }

  Future<void> reset() async {
    checks.clear();
    await _repo.savePackingChecks(key, const {});
  }
}

/// Fuel stations between the user and a destination (petrol is scarce on some GB roads).
class FuelStopsController extends GetxController {
  FuelStopsController(this._geocode, this._fuel);
  final Geocode _geocode;
  final GetFuelStops _fuel;

  final suggestions = <GeoPoint>[].obs;
  final destination = Rxn<GeoPoint>();
  final info = Rxn<FuelInfo>();
  final loading = false.obs;
  final error = RxnString();

  Future<void> find(String q) async {
    if (q.trim().length < 2) return;
    loading.value = true;
    error.value = null;
    final r = await _geocode(q.trim());
    loading.value = false;
    r.fold((f) => error.value = f.message, (list) {
      suggestions.assignAll(list);
      if (list.isEmpty) error.value = 'No place found with that name';
    });
  }

  Future<void> choose(GeoPoint p) async {
    destination.value = p;
    suggestions.clear();
    loading.value = true;
    error.value = null;
    final me = await LocationHelper.current();
    final r = await _fuel(FuelParams(
      me?.latitude ?? LocationHelper.skarduLat,
      me?.longitude ?? LocationHelper.skarduLng,
      p.lat,
      p.lng,
    ));
    loading.value = false;
    r.fold((f) => error.value = f.message, (i) => info.value = i);
  }
}
