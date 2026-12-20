import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/search_results.dart';
import '../repositories/search_repository.dart';

class SearchQuery {
  final String q;
  final double? lat;
  final double? lng;
  const SearchQuery(this.q, {this.lat, this.lng});
}

class GlobalSearch extends UseCase<SearchResults, SearchQuery> {
  const GlobalSearch(this._repo);
  final SearchRepository _repo;

  @override
  Future<Result<SearchResults>> call(SearchQuery p) {
    if (p.q.trim().length < 2) {
      return Future.value(const Err(ValidationFailure('Type at least 2 letters')));
    }
    return _repo.search(p.q, lat: p.lat, lng: p.lng);
  }
}

class GetTrendingSearches extends UseCase<List<String>, NoParams> {
  const GetTrendingSearches(this._repo);
  final SearchRepository _repo;
  @override
  Future<Result<List<String>>> call(NoParams p) => _repo.trending();
}
