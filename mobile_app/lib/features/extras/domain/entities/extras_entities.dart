class CurrentWeather {
  final double temperatureC;
  final double windKmh;
  final int weatherCode;
  final String description;
  const CurrentWeather({this.temperatureC = 0, this.windKmh = 0, this.weatherCode = 0, this.description = ''});
}

class DailyWeather {
  final DateTime? date;
  final double maxC;
  final double minC;
  final double snowCm;
  final double precipMm;
  final String description;
  const DailyWeather({this.date, this.maxC = 0, this.minC = 0, this.snowCm = 0, this.precipMm = 0, this.description = ''});
}

class Weather {
  final CurrentWeather current;
  final List<DailyWeather> daily;
  final List<String> alerts;

  /// An older saved copy (no fresh weather could be loaded).
  final bool stale;
  const Weather({required this.current, this.daily = const [], this.alerts = const [], this.stale = false});

  bool get hasSnowAlert =>
      alerts.any((a) => a.toLowerCase().contains('snow')) || daily.take(3).any((d) => d.snowCm >= 5);
}

class EmergencyNumber {
  final String name;
  final String phone;
  const EmergencyNumber(this.name, this.phone);
}

class EmergencyPlace {
  final int id;
  final String name;
  final String category;
  final double lat;
  final double lng;
  final double? distanceKm;
  final String? phone;
  const EmergencyPlace({required this.id, required this.name, required this.category, required this.lat, required this.lng, this.distanceKm, this.phone});
}

class EmergencyInfo {
  final List<EmergencyNumber> numbers;
  final List<EmergencyPlace> nearest;
  final bool fromCache;
  const EmergencyInfo({this.numbers = const [], this.nearest = const [], this.fromCache = false});

  /// Pakistan national numbers, always available even with no cache.
  static const fallback = EmergencyInfo(numbers: [
    EmergencyNumber('Rescue 1122', '1122'),
    EmergencyNumber('Police', '15'),
    EmergencyNumber('Edhi Ambulance', '115'),
    EmergencyNumber('Motorway / Highway Police', '130'),
  ], fromCache: true);
}

class ShareLink {
  final String token;
  final String url;
  const ShareLink(this.token, this.url);
}

class InfoGuide {
  final String slug;
  final String title;
  final String category;
  final String body;
  const InfoGuide({required this.slug, required this.title, required this.category, this.body = ''});
}

class BudgetEstimate {
  final double hotel, transport, fuel, food, other, total;
  final String currency;
  const BudgetEstimate({this.hotel = 0, this.transport = 0, this.fuel = 0, this.food = 0, this.other = 0, this.total = 0, this.currency = 'PKR'});
}

class BudgetInput {
  final int days;
  final int people;
  final String hotelLevel; // budget|mid|luxury
  final String vehicle; // none|car|jeep|4x4
  final double distanceKm;
  final int mealsPerDay;
  const BudgetInput({required this.days, required this.people, required this.hotelLevel, required this.vehicle, required this.distanceKm, this.mealsPerDay = 3});

  Map<String, dynamic> toJson() => {
        'days': days,
        'people': people,
        'hotel_level': hotelLevel,
        'vehicle': vehicle,
        'distance_km': distanceKm,
        'meals_per_day': mealsPerDay,
      };
}

class PackingItem {
  final String name;
  final String category;
  final bool essential;
  const PackingItem({required this.name, required this.category, this.essential = false});
}

class FuelStation {
  final String name;
  final double lat;
  final double lng;
  final double kmFromStart;
  const FuelStation({required this.name, required this.lat, required this.lng, this.kmFromStart = 0});
}

class FuelInfo {
  final List<FuelStation> stations;
  final double longestGapKm;
  const FuelInfo({this.stations = const [], this.longestGapKm = 0});
}

class TravelerPost {
  final int id;
  final String body;
  final List<String> photos;
  final String kind; // tip|photo
  final String? userName;
  final DateTime? createdAt;
  const TravelerPost({required this.id, required this.body, this.photos = const [], this.kind = 'tip', this.userName, this.createdAt});
}

class TravelEvent {
  final int id;
  final String title;
  final String? description;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? placeName;
  final double? lat;
  final double? lng;
  final List<String> photos;
  const TravelEvent({required this.id, required this.title, this.description, this.startDate, this.endDate, this.placeName, this.lat, this.lng, this.photos = const []});
}

class Phrase {
  final String english;
  final String urdu;
  final String balti;
  final String burushaski;
  const Phrase({required this.english, this.urdu = '', this.balti = '', this.burushaski = ''});
}

class Referral {
  final String code;
  final int invitedCount;
  final int rewardPoints;
  const Referral({required this.code, this.invitedCount = 0, this.rewardPoints = 0});
}

class LostFoundItem {
  final int id;
  final String kind; // lost|found
  final String title;
  final String? description;
  final String? placeName;
  final double? lat;
  final double? lng;
  final int? bookingId;
  final String? contact;
  final List<String> photos;
  final bool resolved;
  final DateTime? createdAt;
  const LostFoundItem({
    required this.id,
    required this.kind,
    required this.title,
    this.description,
    this.placeName,
    this.lat,
    this.lng,
    this.bookingId,
    this.contact,
    this.photos = const [],
    this.resolved = false,
    this.createdAt,
  });
}
