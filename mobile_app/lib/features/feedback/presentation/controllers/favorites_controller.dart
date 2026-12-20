import 'package:get/get.dart';
import 'package:skardu_travel/core/widgets/snack.dart';

import '../../domain/entities/review.dart';
import '../../domain/repositories/feedback_repository.dart';
import '../../domain/usecases/feedback_usecases.dart';

/// Global favorites set (registered once, used by heart buttons everywhere).
class FavoritesController extends GetxController {
  FavoritesController(this._repo) : _toggle = ToggleFavorite(_repo);
  final FeedbackRepository _repo;
  final ToggleFavorite _toggle;

  final keys = <String>{}.obs;
  bool _loaded = false;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    final r = await _repo.favorites();
    r.fold((_) => _loaded = false, (list) => keys.assignAll(list.map((f) => f.key)));
  }

  bool isFav(String type, int id) => keys.contains('$type:$id');

  Future<void> toggle(String type, int id) async {
    final fav = Favorite(type, id);
    final makeFav = !keys.contains(fav.key);
    makeFav ? keys.add(fav.key) : keys.remove(fav.key);
    final r = await _toggle((fav, makeFav));
    r.fold((f) {
      makeFav ? keys.remove(fav.key) : keys.add(fav.key);
      Snack.error(f.message);
    }, (_) {});
  }
}
