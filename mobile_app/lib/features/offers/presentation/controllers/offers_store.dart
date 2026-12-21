import 'package:get/get.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';

import '../../domain/entities/offer.dart';
import '../../domain/usecases/offer_usecases.dart';

/// App-wide cache of live offers, so cards and detail pages can show a deal badge
/// without one request per item. Registered once in InitialBinding.
class OffersStore extends GetxController {
  OffersStore(this._live);
  final GetLiveOffers _live;

  final offers = <Offer>[].obs;
  final loading = false.obs;
  final error = RxnString();
  DateTime? _loadedAt;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _live(const NoParams());
    loading.value = false;
    r.fold((f) => error.value = f.message, (l) {
      offers.assignAll(l);
      _loadedAt = DateTime.now();
    });
  }

  /// Reloads when the cache is older than [maxAge].
  Future<void> refreshIfStale([Duration maxAge = const Duration(minutes: 10)]) async {
    final at = _loadedAt;
    if (at == null || DateTime.now().difference(at) > maxAge) await load();
  }

  List<Offer> forTarget(String type, int id) =>
      offers.where((o) => o.isLive && o.targetType == type && o.targetId == id).toList();

  Offer? bestFor(String type, int id) => Offer.best(forTarget(type, id));
}
