import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/extras_entities.dart';

/// JSON mappers for the travel-tools endpoints.
class ExtrasMapper {
  ExtrasMapper._();

  static Weather weather(Map<String, dynamic> j, {bool stale = false}) {
    final c = asMap(j['current']);
    return Weather(
      stale: stale || asBool(j['stale']),
      current: CurrentWeather(
        temperatureC: asDouble(c['temperature_c']),
        windKmh: asDouble(c['wind_kmh']),
        weatherCode: asInt(c['weather_code']),
        description: asString(c['description']),
      ),
      daily: asMapList(j['daily'])
          .map((d) => DailyWeather(
                date: asDateTime(d['date']),
                maxC: asDouble(d['max_c']),
                minC: asDouble(d['min_c']),
                snowCm: asDouble(d['snow_cm']),
                precipMm: asDouble(d['precip_mm']),
                description: asString(d['description']),
              ))
          .toList(),
      alerts: asStringList(j['alerts']),
    );
  }

  static EmergencyInfo emergency(Map<String, dynamic> j, {bool fromCache = false}) => EmergencyInfo(
        numbers: asMapList(j['numbers']).map((n) => EmergencyNumber(asString(n['name']), asString(n['phone']))).toList(),
        nearest: asMapList(j['nearest'])
            .map((n) => EmergencyPlace(
                  id: asInt(n['id']),
                  name: asString(n['name']),
                  category: asString(n['category']),
                  lat: asDouble(n['lat']),
                  lng: asDouble(n['lng']),
                  distanceKm: asDoubleOrNull(n['distance_km']),
                  phone: asStringOrNull(n['phone']),
                ))
            .toList(),
        fromCache: fromCache,
      );

  static InfoGuide guide(Map<String, dynamic> j) => InfoGuide(
        slug: asString(j['slug']),
        title: asString(j['title']),
        category: asString(j['category'], 'safety'),
        body: asString(j['body_markdown'] ?? j['body']),
      );

  static BudgetEstimate budget(Map<String, dynamic> j) => BudgetEstimate(
        hotel: asDouble(j['hotel']),
        transport: asDouble(j['transport']),
        fuel: asDouble(j['fuel']),
        food: asDouble(j['food']),
        other: asDouble(j['other']),
        total: asDouble(j['total']),
        currency: asString(j['currency'], 'PKR'),
      );

  static PackingItem packingItem(Map<String, dynamic> j) =>
      PackingItem(name: asString(j['name']), category: asString(j['category'], 'general'), essential: asBool(j['essential']));

  static FuelInfo fuel(Map<String, dynamic> j) => FuelInfo(
        stations: asMapList(j['stations'])
            .map((s) => FuelStation(
                  name: asString(s['name'], 'Fuel'),
                  lat: asDouble(s['lat']),
                  lng: asDouble(s['lng']),
                  kmFromStart: asDouble(s['km_from_start']),
                ))
            .toList(),
        longestGapKm: asDouble(j['longest_gap_km']),
      );

  static TravelerPost post(Map<String, dynamic> j) => TravelerPost(
        id: asInt(j['id']),
        body: asString(j['body']),
        photos: asStringList(j['photos']),
        kind: asString(j['kind'], 'tip'),
        userName: asStringOrNull(j['author_name'] ?? j['user_name'] ?? j['author']),
        createdAt: asDateTime(j['created_at']),
      );

  static TravelEvent event(Map<String, dynamic> j) => TravelEvent(
        id: asInt(j['id']),
        title: asString(j['title']),
        description: asStringOrNull(j['description']),
        startDate: asDateTime(j['start_date']),
        endDate: asDateTime(j['end_date']),
        placeName: asStringOrNull(j['place_name']),
        lat: asDoubleOrNull(j['lat']),
        lng: asDoubleOrNull(j['lng']),
        photos: asStringList(j['photos']),
      );

  static Phrase phrase(Map<String, dynamic> j) => Phrase(
        english: asString(j['english']),
        urdu: asString(j['urdu']),
        balti: asString(j['balti']),
        burushaski: asString(j['burushaski']),
      );

  static Referral referral(Map<String, dynamic> j) =>
      Referral(code: asString(j['code']), invitedCount: asInt(j['invited_count']), rewardPoints: asInt(j['reward_points']));

  static LostFoundItem lostFound(Map<String, dynamic> j) => LostFoundItem(
        id: asInt(j['id']),
        kind: asString(j['kind'], 'lost'),
        title: asString(j['title']),
        description: asStringOrNull(j['description']),
        placeName: asStringOrNull(j['place_name']),
        lat: asDoubleOrNull(j['lat']),
        lng: asDoubleOrNull(j['lng']),
        bookingId: asIntOrNull(j['booking_id']),
        contact: asStringOrNull(j['contact']),
        photos: asStringList(j['photos']),
        resolved: asBool(j['resolved'] ?? j['is_resolved']),
        createdAt: asDateTime(j['created_at']),
      );
}
