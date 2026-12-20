import 'package:get/get.dart';

import '../../domain/repositories/search_repository.dart';
import '../../domain/usecases/search_usecases.dart';
import '../controllers/search_controller.dart';

class SearchBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<SearchRepository>();
    Get.lazyPut(() => GlobalSearchController(GlobalSearch(repo), GetTrendingSearches(repo), repo));
  }
}
