import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/explore_entities.dart';

Destination destinationFromJson(Map<String, dynamic> j) => Destination(
      slug: asString(j['slug']),
      regionId: asIntOrNull(j['region_id']),
      title: asString(j['title']),
      tagline: asString(j['tagline']),
      cover: asStringOrNull(j['cover']),
      photoCredit: asStringOrNull(j['photo_credit']),
      altitudeM: asInt(j['altitude_m']),
      bestMonths: (j['best_months'] is List ? (j['best_months'] as List) : const []).map((e) => asInt(e)).toList(),
      idealDays: asInt(j['ideal_days'], 1),
      gettingThere: asString(j['getting_there']),
      highlights: asStringList(j['highlights']),
      lat: asDouble(j['lat'], 35.2971),
      lng: asDouble(j['lng'], 75.6333),
      inSeason: asBool(j['in_season'], true),
      sightsCount: asInt(j['sights_count']),
      openNowCount: asInt(j['open_now_count']),
      hotelsCount: asInt(j['hotels_count']),
      topPlaces: asMapList(j['top_places'])
          .map((p) => DestinationPlace(asInt(p['id']), asString(p['name']), asString(p['category'])))
          .toList(),
    );

ItineraryPlan planFromJson(Map<String, dynamic> j) {
  final b = asMap(j['budget']);
  return ItineraryPlan(
    title: asString(j['title'], 'My trip'),
    daysCount: asInt(j['days_count']),
    distanceKm: asInt(j['distance_km']),
    warnings: asStringList(j['warnings']),
    budgetTotal: asDouble(b['total']),
    budgetPerPerson: asDouble(b['per_person']),
    budgetParts: {
      for (final k in const ['hotel', 'transport', 'fuel', 'food', 'other'])
        if (b[k] != null) k: asDouble(b[k]),
    },
    days: asMapList(j['days']).map((d) {
      final stay = asMap(d['stay']);
      return PlanDay(
        day: asInt(d['day']),
        region: asString(d['region']),
        regionTitle: asString(d['region_title']),
        stayName: asStringOrNull(stay['name']),
        stayHotelId: asIntOrNull(stay['hotel_id']),
        items: asMapList(d['items'])
            .map((i) => PlanItem(
                  time: asString(i['time']),
                  kind: asString(i['kind'], 'sight'),
                  title: asString(i['title']),
                  placeId: asIntOrNull(i['place_id']),
                  category: asStringOrNull(i['category']),
                  notes: asStringOrNull(i['notes']),
                ))
            .toList(),
      );
    }).toList(),
  );
}

FxRates ratesFromJson(Map<String, dynamic> j, {bool cached = false}) => FxRates(
      base: asString(j['base'], 'USD'),
      rates: asMap(j['rates']).map((k, v) => MapEntry(k, asDouble(v))),
      updated: asStringOrNull(j['updated']),
      cached: cached,
    );

Map<String, dynamic> planQuery(PlanRequest r) => {
      'days': r.days,
      'regions': r.regions.join(','),
      'month': r.month,
      'interests': r.interests.join(','),
      'pace': r.pace,
      'people': r.people,
      'hotel_level': r.hotelLevel,
    };

FlightConditions flightsFromJson(Map<String, dynamic> j) => FlightConditions(
      asMapList(j['airports']).map((a) {
        final now = asMap(a['now']);
        final next = asMap(a['next_morning']);
        return AirportOutlook(
          code: asString(a['code']),
          name: asString(a['name']),
          unavailable: asBool(a['unavailable']),
          temperatureC: asDoubleOrNull(now['temperature_c']),
          cloudCover: asDoubleOrNull(now['cloud_cover']),
          visibilityKm: asDoubleOrNull(now['visibility_km']),
          gustsKmh: asDoubleOrNull(now['gusts_kmh']),
          description: asString(now['description']),
          riskNow: asString(now['risk'], 'low'),
          reasonsNow: asStringList(now['reasons']),
          nextDate: asString(next['date']),
          riskNext: asString(next['risk'], 'low'),
          reasonsNext: asStringList(next['reasons']),
        );
      }).toList(),
      asString(j['note']),
    );

AssistantReply assistantFromJson(Map<String, dynamic> j) => AssistantReply(
      intent: asString(j['intent'], 'help'),
      reply: asString(j['reply']),
      actions: asMapList(j['actions'])
          .map((a) => AssistantAction(asString(a['label']), asString(a['route']), a['arguments']))
          .toList(),
    );
