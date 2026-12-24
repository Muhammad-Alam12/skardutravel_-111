import 'package:dio/dio.dart';

/// Weather straight from Open-Meteo on the phone (free, no key). Every phone has its own IP address, so this
/// does not share the server's daily Open-Meteo quota. The results use the same JSON shape as our API's
/// `/api/weather` and `/api/flights/conditions`, so the app parses both the same way; the repositories fall
/// back to the API (which itself falls back to MET Norway) when this fails.
class DirectWeather {
  DirectWeather({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 10),
              headers: {'User-Agent': 'SkarduTravel/1.3 (Android app)'},
            ));
  final Dio _dio;

  static const url = 'https://api.open-meteo.com/v1/forecast';

  static const wmo = <int, String>{
    0: 'Clear', 1: 'Mostly clear', 2: 'Partly cloudy', 3: 'Overcast', 45: 'Fog', 48: 'Fog',
    51: 'Light drizzle', 53: 'Drizzle', 55: 'Heavy drizzle', 61: 'Light rain', 63: 'Rain', 65: 'Heavy rain',
    66: 'Freezing rain', 67: 'Freezing rain', 71: 'Light snow', 73: 'Snow', 75: 'Heavy snow', 77: 'Snow grains',
    80: 'Showers', 81: 'Showers', 82: 'Violent showers', 85: 'Snow showers', 86: 'Heavy snow showers',
    95: 'Thunderstorm', 96: 'Thunderstorm, hail', 99: 'Thunderstorm, hail',
  };

  static double _r2(double v) => (v * 100).round() / 100;
  static num _n(dynamic v) => v is num ? v : 0;

  Future<Map<String, dynamic>> _get(Map<String, dynamic> query) async {
    final r = await _dio.get<dynamic>(url, queryParameters: query);
    final data = r.data;
    if (data is! Map) throw const FormatException('Open-Meteo: unexpected response');
    return Map<String, dynamic>.from(data);
  }

  /// `/api/weather` shape: current, 7 days and snow / heavy-rain alerts.
  Future<Map<String, dynamic>> weather(double lat, double lng) async {
    final d = await _get({
      'latitude': _r2(lat),
      'longitude': _r2(lng),
      'current': 'temperature_2m,wind_speed_10m,weather_code',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min,snowfall_sum,precipitation_sum',
      'timezone': 'Asia/Karachi',
      'forecast_days': 7,
    });
    return weatherFromOpenMeteo(d);
  }

  static Map<String, dynamic> weatherFromOpenMeteo(Map<String, dynamic> d) {
    final cur = Map<String, dynamic>.from(d['current'] as Map? ?? const {});
    final day = Map<String, dynamic>.from(d['daily'] as Map? ?? const {});
    final times = List<dynamic>.from(day['time'] as List? ?? const []);
    dynamic at(String k, int i) {
      final l = day[k];
      return l is List && i < l.length ? l[i] : null;
    }

    final daily = <Map<String, dynamic>>[];
    final alerts = <String>[];
    for (var i = 0; i < times.length; i++) {
      final snow = _n(at('snowfall_sum', i));
      final precip = _n(at('precipitation_sum', i));
      daily.add({
        'date': times[i],
        'max_c': at('temperature_2m_max', i),
        'min_c': at('temperature_2m_min', i),
        'snow_cm': snow,
        'precip_mm': precip,
        'description': wmo[at('weather_code', i)] ?? '—',
      });
      if (snow >= 5) {
        alerts.add('Heavy snow (${snow.round()} cm) expected on ${times[i]}. Passes may close.');
      } else if (precip >= 20) {
        alerts.add('Heavy rain on ${times[i]}. Landslide risk on KKH and jeep tracks.');
      }
    }
    if (cur['temperature_2m'] == null) throw const FormatException('Open-Meteo: no current weather');
    return {
      'available': true,
      'source': 'open-meteo',
      'current': {
        'temperature_c': cur['temperature_2m'],
        'wind_kmh': cur['wind_speed_10m'],
        'weather_code': cur['weather_code'],
        'description': wmo[cur['weather_code']] ?? '—',
      },
      'daily': daily,
      'alerts': alerts,
    };
  }

  // ------------------------------------------------ flight-delay predictor (same rules as the server)
  static const airports = [
    (code: 'KDU', name: 'Skardu', lat: 35.335, lng: 75.536),
    (code: 'GIL', name: 'Gilgit', lat: 35.919, lng: 74.334),
    (code: 'ISB', name: 'Islamabad', lat: 33.549, lng: 72.825),
  ];
  static const _bad = {45, 48, 65, 67, 73, 75, 77, 82, 86, 95, 96, 99};
  static const _meh = {51, 53, 55, 61, 63, 66, 71, 80, 81, 85};

  /// Visual-approach mountain airports (Skardu, Gilgit) need clear skies; Islamabad is far more tolerant.
  static (String, List<String>) flyingRisk(num cloud, num visM, num gust, int code, bool mountain) {
    final reasons = <String>[];
    var score = 0;
    final visKm = visM / 1000;
    if (mountain) {
      if (cloud >= 70) {
        score += 2;
        reasons.add('cloud cover ${cloud.round()}%');
      } else if (cloud >= 40) {
        score += 1;
        reasons.add('cloud cover ${cloud.round()}%');
      }
      if (visKm < 5) {
        score += 2;
        reasons.add('visibility ${visKm.toStringAsFixed(1)} km');
      } else if (visKm < 10) {
        score += 1;
        reasons.add('visibility ${visKm.toStringAsFixed(1)} km');
      }
    } else if (visKm < 1.5) {
      score += 2;
      reasons.add('fog, visibility ${visKm.toStringAsFixed(1)} km');
    }
    if (gust >= 50) {
      score += 2;
      reasons.add('gusts ${gust.round()} km/h');
    } else if (gust >= 35) {
      score += 1;
      reasons.add('gusts ${gust.round()} km/h');
    }
    if (_bad.contains(code)) {
      score += 2;
      reasons.add((wmo[code] ?? 'bad weather').toLowerCase());
    } else if (_meh.contains(code) && mountain) {
      score += 1;
      reasons.add((wmo[code] ?? 'showers').toLowerCase());
    }
    return (score >= 3 ? 'high' : (score >= 1 ? 'medium' : 'low'), reasons);
  }

  static Map<String, dynamic> airportFromOpenMeteo(
      ({String code, String name, double lat, double lng}) a, Map<String, dynamic> d, DateTime nowPkt) {
    final mountain = a.code != 'ISB';
    final cur = Map<String, dynamic>.from(d['current'] as Map? ?? const {});
    if (cur['temperature_2m'] == null) throw const FormatException('Open-Meteo: no current weather');
    final vis = cur['visibility'];
    final now = flyingRisk(_n(cur['cloud_cover']), vis is num ? vis : 20000, _n(cur['wind_gusts_10m']),
        _n(cur['weather_code']).toInt(), mountain);
    final h = Map<String, dynamic>.from(d['hourly'] as Map? ?? const {});
    final times = List<dynamic>.from(h['time'] as List? ?? const []);
    final target = nowPkt.hour < 9 ? nowPkt : nowPkt.add(const Duration(days: 1));
    final targetDate = '${target.year.toString().padLeft(4, '0')}-${target.month.toString().padLeft(2, '0')}-'
        '${target.day.toString().padLeft(2, '0')}';
    const rank = {'low': 0, 'medium': 1, 'high': 2};
    var worst = 'low';
    var worstWhy = <String>[];
    dynamic at(String k, int i) {
      final l = h[k];
      return l is List && i < l.length ? l[i] : null;
    }

    for (var i = 0; i < times.length; i++) {
      final t = times[i].toString();
      if (!t.startsWith(targetDate) || t.length < 13) continue;
      final hour = int.tryParse(t.substring(11, 13)) ?? 0;
      if (hour < 7 || hour > 11) continue;
      final hv = at('visibility', i);
      final r = flyingRisk(_n(at('cloud_cover', i)), hv is num ? hv : 20000, _n(at('wind_gusts_10m', i)),
          _n(at('weather_code', i)).toInt(), mountain);
      if (rank[r.$1]! > rank[worst]!) {
        worst = r.$1;
        worstWhy = r.$2;
      }
    }
    return {
      'code': a.code,
      'name': a.name,
      'source': 'open-meteo',
      'now': {
        'temperature_c': cur['temperature_2m'],
        'cloud_cover': cur['cloud_cover'],
        'visibility_km': ((vis is num ? vis : 0) / 100).round() / 10,
        'gusts_kmh': cur['wind_gusts_10m'],
        'description': wmo[cur['weather_code']] ?? '—',
        'risk': now.$1,
        'reasons': now.$2,
      },
      'next_morning': {'date': targetDate, 'risk': worst, 'reasons': worstWhy},
    };
  }

  /// `/api/flights/conditions` shape. Throws when no airport could be read.
  Future<Map<String, dynamic>> flights() async {
    final nowPkt = DateTime.now().toUtc().add(const Duration(hours: 5));
    final out = await Future.wait(airports.map((a) async {
      try {
        final d = await _get({
          'latitude': a.lat,
          'longitude': a.lng,
          'timezone': 'Asia/Karachi',
          'forecast_days': 2,
          'current': 'temperature_2m,cloud_cover,visibility,wind_gusts_10m,weather_code',
          'hourly': 'cloud_cover,visibility,wind_gusts_10m,weather_code',
        });
        return airportFromOpenMeteo(a, d, nowPkt);
      } catch (_) {
        return <String, dynamic>{'code': a.code, 'name': a.name, 'unavailable': true};
      }
    }));
    if (out.every((a) => a['unavailable'] == true)) throw const FormatException('Open-Meteo unavailable');
    return {
      'airports': out,
      'note': 'Estimate from Open-Meteo weather. Skardu and Gilgit need clear skies; always confirm with PIA. '
          'Keep a spare day in your plan.',
    };
  }
}
