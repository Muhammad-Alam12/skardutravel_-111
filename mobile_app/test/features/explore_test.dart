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
}
