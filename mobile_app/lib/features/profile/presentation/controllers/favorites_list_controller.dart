import 'package:get/get.dart';
import 'package:skardu_travel/features/feedback/domain/entities/review.dart';
import 'package:skardu_travel/features/feedback/domain/repositories/feedback_repository.dart';

class FavoritesListController extends GetxController {
  FavoritesListController(this._repo);
  final FeedbackRepository _repo;

  final items = <Favorite>[].obs;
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
    final r = await _repo.favorites();
    loading.value = false;
    r.fold((f) => error.value = f.message, items.assignAll);
  }

  Future<void> remove(Favorite f) async {
    final r = await _repo.setFavorite(f.itemType, f.itemId, false);
    r.fold((_) {}, (_) => items.remove(f));
  }
}
