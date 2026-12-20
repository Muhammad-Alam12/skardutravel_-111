import 'package:skardu_travel/core/utils/result.dart';

import '../entities/search_results.dart';

abstract class SearchRepository {
  /// Online search; falls back to the offline copy when there is no signal.
  Future<Result<SearchResults>> search(String q, {double? lat, double? lng});
  Future<Result<List<String>>> trending();
  List<String> recent();
  Future<void> clearRecent();
}
