import 'package:get/get.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/widgets/snack.dart';

import '../../domain/entities/offer.dart';
import '../../domain/usecases/offer_usecases.dart';
import 'offers_store.dart';

/// Loads the listings of one type ('hotel' | 'vehicle' | 'tour') that the user may attach offers to.
typedef OfferTargetLoader = Future<List<OfferTarget>> Function(String type);

/// Partner (and admin) offer management: list, create, edit, delete.
class MyOffersController extends GetxController {
  MyOffersController(this._mine, this._save, this._delete, this._loadTargets, {this.isAdmin = false});
  final GetMyOffers _mine;
  final SaveOffer _save;
  final DeleteOffer _delete;
  final OfferTargetLoader _loadTargets;
  final bool isAdmin;

  final offers = <Offer>[].obs;
  final loading = false.obs;
  final saving = false.obs;
  final error = RxnString();
  final targets = <OfferTarget>[].obs;
  final targetsLoading = false.obs;

  List<String> get targetTypes => isAdmin ? OfferInput.targetTypes : const ['hotel', 'vehicle', 'tour'];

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
    r.fold((f) => error.value = f.message, offers.assignAll);
  }

  Future<void> loadTargets(String type) async {
    targets.clear();
    if (type == 'general') return;
    targetsLoading.value = true;
    try {
      targets.assignAll(await _loadTargets(type));
    } catch (_) {
      targets.clear();
    }
    targetsLoading.value = false;
  }

  /// Returns null on success, or the problem to show.
  Future<String?> save(OfferInput input, {int? id}) async {
    saving.value = true;
    final r = await _save(SaveOfferParams(input, id: id, isAdmin: isAdmin));
    saving.value = false;
    return r.fold((f) => f.message, (_) {
      Snack.ok(id == null ? 'Offer published' : 'Offer updated');
      load();
      _refreshStore();
      return null;
    });
  }

  Future<void> delete(Offer o) async {
    final r = await _delete(o.id);
    r.fold((f) => Snack.error(f.message), (_) {
      offers.remove(o);
      _refreshStore();
    });
  }

  void _refreshStore() {
    if (Get.isRegistered<OffersStore>()) Get.find<OffersStore>().load();
  }
}
