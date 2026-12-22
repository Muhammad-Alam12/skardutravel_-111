import 'package:flutter_test/flutter_test.dart';
import 'package:skardu_travel/features/explore/data/models/explore_models.dart';
import 'package:skardu_travel/features/explore/domain/entities/explore_entities.dart';

void main() {
  test('destination json and season label', () {
    final d = destinationFromJson({
      'slug': 'skardu',
      'title': 'Skardu',
      'tagline': 'Gateway to K2',
      'best_months': [4, 5, 6, 7, 8, 9, 10],
      'in_season': false,
      'top_places': [
        {'id': 1, 'name': 'Shigar Fort', 'category': 'fort'}
      ],
    });
    expect(d.seasonLabel, 'Apr - Oct');
    expect(d.inSeason, isFalse);
    expect(d.topPlaces.single.name, 'Shigar Fort');
    expect(const Destination(slug: 'g', title: 'G', tagline: '', bestMonths: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]).seasonLabel,
        'All year');
  });

  test('itinerary json', () {
    final p = planFromJson({
      'title': '3 days in Skardu',
      'days_count': 3,
      'distance_km': 120,
      'warnings': ['Keep a spare day'],
      'budget': {'total': 90000, 'per_person': 45000, 'hotel': 27000},
      'days': [
        {
          'day': 1,
          'region': 'skardu',
          'region_title': 'Skardu',
          'stay': {'hotel_id': 5, 'name': 'Shangrila View'},
          'items': [
            {'time': '09:00', 'kind': 'sight', 'title': 'Shigar Fort', 'place_id': 10}
          ],
        }
      ],
    });
    expect(p.days.single.items.single.placeId, 10);
    expect(p.days.single.stayHotelId, 5);
    expect(p.budgetParts['hotel'], 27000);
    expect(p.warnings, ['Keep a spare day']);
  });

  test('currency conversion via the base', () {
    const fx = FxRates(base: 'USD', rates: {'PKR': 280, 'EUR': 0.9, 'USD': 1});
    expect(fx.convert(10, 'USD', 'PKR'), 2800);
    expect(fx.convert(2800, 'PKR', 'USD'), closeTo(10, 1e-9));
    expect(fx.convert(9, 'EUR', 'PKR'), closeTo(2800, 1e-9));
    expect(fx.convert(1, 'XYZ', 'PKR'), 0);
  });

  test('flight conditions and assistant json', () {
    final f = flightsFromJson({
      'airports': [
        {
          'code': 'KDU',
          'name': 'Skardu',
          'now': {'risk': 'high', 'reasons': ['visibility 3.0 km'], 'cloud_cover': 90, 'visibility_km': 3.0},
          'next_morning': {'date': '2026-12-23', 'risk': 'medium', 'reasons': []},
        },
        {'code': 'GIL', 'name': 'Gilgit', 'unavailable': true},
      ],
      'note': 'Estimate',
    });
    expect(f.airports.first.riskNow, 'high');
    expect(f.airports.first.riskNext, 'medium');
    expect(f.airports.last.unavailable, isTrue);
    final a = assistantFromJson({
      'intent': 'permit',
      'reply': '**K2**: restricted',
      'actions': [
        {'label': 'Permits guide', 'route': '/tools/guides/detail', 'arguments': 'foreigners-noc-permits'}
      ],
    });
    expect(a.actions.single.arguments, 'foreigners-noc-permits');
  });
}
