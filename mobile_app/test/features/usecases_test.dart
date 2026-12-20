import 'package:flutter_test/flutter_test.dart';
import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/features/extras/domain/entities/extras_entities.dart';
import 'package:skardu_travel/features/extras/domain/usecases/extras_usecases.dart';
import 'package:skardu_travel/features/search/domain/entities/search_results.dart';
import 'package:skardu_travel/features/search/domain/repositories/search_repository.dart';
import 'package:skardu_travel/features/search/domain/usecases/search_usecases.dart';

import '../fakes.dart';

class FakeSearchRepository implements SearchRepository {
  final queries = <String>[];

  @override
  Future<Result<SearchResults>> search(String q, {double? lat, double? lng}) async {
    queries.add(q);
    return const Ok(SearchResults());
  }

  @override
  Future<Result<List<String>>> trending() async => const Ok(['deosai', 'shangrila']);

  @override
  List<String> recent() => const [];

  @override
  Future<void> clearRecent() async {}
}

void main() {
  group('GlobalSearch', () {
    test('rejects queries shorter than 2 letters without hitting the repository', () async {
      final repo = FakeSearchRepository();
      final r = await GlobalSearch(repo)(const SearchQuery('a'));
      expect(r.failureOrNull, isA<ValidationFailure>());
      expect(repo.queries, isEmpty);
    });

    test('passes valid queries through', () async {
      final repo = FakeSearchRepository();
      final r = await GlobalSearch(repo)(const SearchQuery('Deosai'));
      expect(r.isOk, isTrue);
      expect(repo.queries, ['Deosai']);
    });
  });

  group('EstimateBudget', () {
    test('validates days and people locally', () async {
      final repo = FakeExtrasRepository();
      final r = await EstimateBudget(repo)(
          const BudgetInput(days: 0, people: 2, hotelLevel: 'mid', vehicle: 'car', distanceKm: 100));
      expect(r.failureOrNull, isA<ValidationFailure>());
      expect(repo.budgetCalls, 0);
    });

    test('returns the repository estimate', () async {
      final repo = FakeExtrasRepository();
      final r = await EstimateBudget(repo)(
          const BudgetInput(days: 3, people: 2, hotelLevel: 'mid', vehicle: 'car', distanceKm: 100));
      expect(r.dataOrNull?.total, 50000);
      expect(repo.budgetCalls, 1);
    });
  });

  test('BudgetInput serialises to the backend field names', () {
    const input = BudgetInput(days: 5, people: 4, hotelLevel: 'luxury', vehicle: '4x4', distanceKm: 650);
    expect(input.toJson(), {
      'days': 5,
      'people': 4,
      'hotel_level': 'luxury',
      'vehicle': '4x4',
      'distance_km': 650.0,
      'meals_per_day': 3,
    });
  });
}
