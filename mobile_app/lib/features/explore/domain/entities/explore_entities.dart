const _wm = 'https://upload.wikimedia.org/wikipedia/commons/thumb';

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

  /// "Skardu" from "Skardu, Shigar & Khaplu" (photo cards on the home tab).
  String get shortTitle => title.split(RegExp(r'\s*[,&]\s*')).first.trim();

  /// Basic facts bundled with the app, shown (and labelled as offline) when the server cannot be reached
  /// and nothing is cached yet. Same slugs and facts as the server's destination list.
  static const offlineBasics = <Destination>[
    Destination(slug: 'skardu', cover: '$_wm/8/88/Lower_Kachura_Lake_%28Shangrila_Lake%29%2C_Skardu.jpg/1280px-Lower_Kachura_Lake_%28Shangrila_Lake%29%2C_Skardu.jpg', photoCredit: 'Wikimedia Commons',
        title: 'Skardu, Shigar & Khaplu', tagline: 'Gateway to K2: mirror lakes, cold desert and royal forts',
        altitudeM: 2228, bestMonths: [4, 5, 6, 7, 8, 9, 10], idealDays: 4,
        highlights: ['Shangrila & Upper Kachura lakes', 'Sarfaranga cold desert', 'Shigar Fort', 'Khaplu Palace'],
        gettingThere: 'Weather-dependent flights from Islamabad (about 1 h), or the S-1 road from the KKH near Gilgit (about 5-6 h).'),
    Destination(slug: 'hunza-nagar', cover: '$_wm/8/8d/Hunza_Valley_from_Eagle%27s_Nest.jpg/1280px-Hunza_Valley_from_Eagle%27s_Nest.jpg', photoCredit: 'Wikimedia Commons',
        title: 'Hunza & Nagar', tagline: 'Turquoise Attabad, ancient forts and Rakaposhi views',
        altitudeM: 2438, bestMonths: [3, 4, 5, 6, 7, 8, 9, 10, 11], idealDays: 4, lat: 36.3167, lng: 74.65,
        highlights: ['Baltit & Altit forts', 'Attabad Lake', 'Passu Cones', 'Khunjerab Pass (May-Nov)'],
        gettingThere: 'Karakoram Highway: about 2-3 h from Gilgit.'),
    Destination(slug: 'astore-deosai', cover: '$_wm/d/de/Deosai_Plateau_2.jpg/1280px-Deosai_Plateau_2.jpg', photoCredit: 'Wikimedia Commons',
        title: 'Deosai & Astore', tagline: "The Land of Giants: the world's second-highest plateau",
        altitudeM: 4114, bestMonths: [6, 7, 8, 9], idealDays: 2, lat: 35.03, lng: 75.44,
        highlights: ['Sheosar Lake', 'Bara Pani', 'Wildflowers in July', 'Rama Meadows'],
        gettingThere: 'Jeep from Skardu (Sadpara road) or from Astore/Chilim. Road open about June to September.'),
    Destination(slug: 'fairy-meadows', cover: '$_wm/3/35/Fairy_Meadows_and_the_view_of_Nanga_Parbat.jpg/1280px-Fairy_Meadows_and_the_view_of_Nanga_Parbat.jpg', photoCredit: 'Wikimedia Commons',
        title: 'Fairy Meadows', tagline: 'Face-to-face with Nanga Parbat (8,126 m)',
        altitudeM: 3300, bestMonths: [5, 6, 7, 8, 9, 10], idealDays: 2, lat: 35.388, lng: 74.586,
        highlights: ['Nanga Parbat views', 'Beyal Camp', 'Base camp trek'],
        gettingThere: 'Local jeep from Raikot Bridge to Tato (about 1.5 h), then a 2-3 h hike.'),
    Destination(slug: 'gilgit', cover: '$_wm/1/1d/Rakaposhi_view_from_Gilgit.jpg/1280px-Rakaposhi_view_from_Gilgit.jpg', photoCredit: 'Wikimedia Commons',
        title: 'Gilgit & Naltar', tagline: "The hub of the north, with Naltar's lakes and ski slopes",
        altitudeM: 1500, bestMonths: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12], idealDays: 1, lat: 35.9208, lng: 74.308,
        highlights: ['Naltar lakes', 'Kargah Buddha', 'Gilgit bazaar'],
        gettingThere: 'Flights from Islamabad, or the KKH (about 14-18 h by road).'),
    Destination(slug: 'ghizer', cover: '$_wm/5/5e/Phander_Lake_in_June_2017.jpg/1280px-Phander_Lake_in_June_2017.jpg', photoCredit: 'Wikimedia Commons',
        title: 'Ghizer & Phander', tagline: 'Quiet blue lakes and the Shandur polo ground',
        altitudeM: 2900, bestMonths: [5, 6, 7, 8, 9, 10], idealDays: 2, lat: 36.166, lng: 72.942,
        highlights: ['Phander Lake', 'Khalti Lake', 'Shandur Polo Festival (July)'],
        gettingThere: 'About 4-5 h west of Gilgit on the Gilgit-Shandur road.'),
  ];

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
