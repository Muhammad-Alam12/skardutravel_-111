/// A destination card: one region of Gilgit-Baltistan with what makes it worth the trip.
class Destination {
  final String slug;
  final int? regionId;
  final String title;
  final String tagline;
  final String? cover;
  final String? photoCredit;
  final int altitudeM;
  final List<int> bestMonths;
  final int idealDays;
  final String gettingThere;
  final List<String> highlights;
  final double lat;
  final double lng;
  final bool inSeason;
  final int sightsCount;
  final int openNowCount;
  final int hotelsCount;
  final List<DestinationPlace> topPlaces;

  const Destination({
    required this.slug,
    this.regionId,
    required this.title,
    required this.tagline,
    this.cover,
    this.photoCredit,
    this.altitudeM = 0,
    this.bestMonths = const [],
    this.idealDays = 1,
    this.gettingThere = '',
    this.highlights = const [],
    this.lat = 35.2971,
    this.lng = 75.6333,
    this.inSeason = true,
    this.sightsCount = 0,
    this.openNowCount = 0,
    this.hotelsCount = 0,
    this.topPlaces = const [],
  });

  /// "Apr - Oct" style label for the best months.
  String get seasonLabel {
    if (bestMonths.isEmpty || bestMonths.length == 12) return 'All year';
    const names = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final m = [...bestMonths]..sort();
    return '${names[m.first - 1]} - ${names[m.last - 1]}';
  }
}

class DestinationPlace {
  final int id;
  final String name;
  final String category;
  const DestinationPlace(this.id, this.name, this.category);
}

/// What the traveller asks the smart planner for.
class PlanRequest {
  final int days;
  final List<String> regions;
  final int month;
  final List<String> interests;
  final String pace; // relaxed | balanced | packed
  final int people;
  final String hotelLevel; // budget | mid | luxury
  final DateTime? startDate;

  const PlanRequest({
    this.days = 5,
    this.regions = const ['skardu'],
    required this.month,
    this.interests = const [],
    this.pace = 'balanced',
    this.people = 2,
    this.hotelLevel = 'mid',
    this.startDate,
  });
}

class PlanItem {
  final String time;
  final String kind; // travel | sight | free | buffer
  final String title;
  final int? placeId;
  final String? category;
  final String? notes;
  const PlanItem({required this.time, required this.kind, required this.title, this.placeId, this.category, this.notes});
}

class PlanDay {
  final int day;
  final String region;
  final String regionTitle;
  final List<PlanItem> items;
  final String? stayName;
  final int? stayHotelId;
  const PlanDay({
    required this.day,
    required this.region,
    required this.regionTitle,
    required this.items,
    this.stayName,
    this.stayHotelId,
  });
}

class ItineraryPlan {
  final String title;
  final int daysCount;
  final int distanceKm;
  final List<PlanDay> days;
  final List<String> warnings;
  final double budgetTotal;
  final double budgetPerPerson;
  final Map<String, double> budgetParts;
  const ItineraryPlan({
    required this.title,
    required this.daysCount,
    required this.distanceKm,
    required this.days,
    required this.warnings,
    required this.budgetTotal,
    required this.budgetPerPerson,
    this.budgetParts = const {},
  });
}

/// Exchange rates against [base] (e.g. USD -> PKR 276.5).
class FxRates {
  final String base;
  final Map<String, double> rates;
  final String? updated;
  final bool cached;
  const FxRates({required this.base, required this.rates, this.updated, this.cached = false});

  /// Converts [amount] of [from] into [to] using these rates (any pair, via the base).
  double convert(double amount, String from, String to) {
    final f = from == base ? 1.0 : rates[from];
    final t = to == base ? 1.0 : rates[to];
    if (f == null || t == null || f == 0) return 0;
    return amount / f * t;
  }
}

/// Flying weather at one airport and the chance of delays for the morning flights.
class AirportOutlook {
  final String code;
  final String name;
  final bool unavailable;
  final double? temperatureC;
  final double? cloudCover;
  final double? visibilityKm;
  final double? gustsKmh;
  final String description;
  final String riskNow; // low | medium | high
  final List<String> reasonsNow;
  final String nextDate;
  final String riskNext;
  final List<String> reasonsNext;
  const AirportOutlook({
    required this.code,
    required this.name,
    this.unavailable = false,
    this.temperatureC,
    this.cloudCover,
    this.visibilityKm,
    this.gustsKmh,
    this.description = '',
    this.riskNow = 'low',
    this.reasonsNow = const [],
    this.nextDate = '',
    this.riskNext = 'low',
    this.reasonsNext = const [],
  });
}

class FlightConditions {
  final List<AirportOutlook> airports;
  final String note;
  const FlightConditions(this.airports, this.note);
}

class AssistantAction {
  final String label;
  final String route;
  final Object? arguments;
  const AssistantAction(this.label, this.route, [this.arguments]);
}

class AssistantReply {
  final String intent;
  final String reply;
  final List<AssistantAction> actions;
  const AssistantReply({required this.intent, required this.reply, this.actions = const []});
}
