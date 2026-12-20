import 'package:flutter_test/flutter_test.dart';
import 'package:skardu_travel/app/translations/app_translations.dart';
import 'package:skardu_travel/features/map/data/datasources/sync_local_data_source.dart';
import 'package:skardu_travel/features/search/data/repositories/search_repository_impl.dart';

void main() {
  test('sync merge upserts by id and removes deleted ids', () {
    final current = {
      'places': [
        {'id': 1, 'name': 'Shangrila'},
        {'id': 2, 'name': 'Old name'},
        {'id': 3, 'name': 'Gone'},
      ],
    };
    final delta = {
      'places': [
        {'id': 2, 'name': 'Upper Kachura'},
        {'id': 4, 'name': 'Deosai'},
      ],
      'deleted': {
        'places': [3],
      },
    };
    final merged = SyncLocalDataSource.merge(current, delta);
    final names = (merged['places'] as List).map((p) => (p as Map)['name']).toList();
    expect(names, containsAll(['Shangrila', 'Upper Kachura', 'Deosai']));
    expect(names, isNot(contains('Gone')));
    expect(names.length, 3);
  });

  test('offline search finds hotels, places and treks in synced data', () {
    final data = {
      'hotels': [
        {'id': 1, 'name': 'Deosai Camp', 'city': 'Skardu', 'lat': 35, 'lng': 75},
        {'id': 2, 'name': 'Hunza Inn', 'city': 'Karimabad', 'lat': 36, 'lng': 74},
      ],
      'places': [
        {'id': 10, 'name': 'Deosai National Park', 'category': 'park', 'lat': 35, 'lng': 75},
      ],
      'treks': [
        {'id': 20, 'name': 'K2 Base Camp', 'difficulty': 'hard'},
      ],
      'tours': [],
    };
    final r = SearchRepositoryImpl.searchOffline(data, 'deosai');
    expect(r.offline, isTrue);
    expect(r.hotels.single.name, 'Deosai Camp');
    expect(r.places.single.id, 10);
    expect(r.treks, isEmpty);
    expect(SearchRepositoryImpl.searchOffline(data, 'k2').treks.single.name, 'K2 Base Camp');
    expect(SearchRepositoryImpl.searchOffline(data, 'nothing-matches').isEmpty, isTrue);
  });

  test('English and Urdu translations have the same keys', () {
    expect(AppTranslations.ur.keys.toSet(), AppTranslations.en.keys.toSet());
    expect(AppTranslations().keys.keys, containsAll(['en_US', 'ur_PK']));
    expect(AppTranslations.fromCode('ur'), AppTranslations.urdu);
    expect(AppTranslations.fromCode(null), AppTranslations.english);
  });
}
