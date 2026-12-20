import 'dart:async';

import 'package:get/get.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/location.dart';

import '../../domain/entities/search_results.dart';
import '../../domain/repositories/search_repository.dart';
import '../../domain/usecases/search_usecases.dart';

class GlobalSearchController extends GetxController {
  GlobalSearchController(this._search, this._trending, this._repo);
  final GlobalSearch _search;
  final GetTrendingSearches _trending;
  final SearchRepository _repo;

  final query = ''.obs;
  final results = Rxn<SearchResults>();
  final loading = false.obs;
  final error = RxnString();
  final recent = <String>[].obs;
  final trending = <String>[].obs;
  Timer? _debounce;
  double? _lat;
  double? _lng;

  @override
  void onInit() {
    super.onInit();
    recent.assignAll(_repo.recent());
    _trending(const NoParams()).then((r) => r.fold((_) {}, trending.assignAll));
    LocationHelper.current().then((p) {
      _lat = p?.latitude;
      _lng = p?.longitude;
    });
    final a = Get.arguments;
    if (a is String && a.isNotEmpty) run(a);
  }

  /// Debounced search while typing.
  void onChanged(String q) {
    query.value = q;
    _debounce?.cancel();
    if (q.trim().length < 2) {
      results.value = null;
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 450), () => run(q));
  }

  Future<void> run(String q) async {
    _debounce?.cancel();
    query.value = q;
    loading.value = true;
    error.value = null;
    final r = await _search(SearchQuery(q, lat: _lat, lng: _lng));
    loading.value = false;
    r.fold((f) => error.value = f.message, (res) => results.value = res);
    recent.assignAll(_repo.recent());
  }

  Future<void> clearRecent() async {
    await _repo.clearRecent();
    recent.clear();
  }

  @override
  void onClose() {
    _debounce?.cancel();
    super.onClose();
  }
}
