class Tour {
  final int id;
  final int? guideId;
  final String? guideName;
  final String title;
  final String kind;
  final String? description;
  final int days;
  final double pricePerPerson;
  final int maxGroup;
  final List<String> languages;
  final List<String> photos;
  final double ratingAvg;
  final int ratingCount;
  final int? trekId;
  final List<String> badges;

  /// pending | approved | rejected (only "approved" tours are listed for travelers).
  final String approval;

  const Tour({
    required this.id,
    required this.title,
    this.guideId,
    this.guideName,
    this.kind = 'tour',
    this.description,
    this.days = 1,
    this.pricePerPerson = 0,
    this.maxGroup = 10,
    this.languages = const [],
    this.photos = const [],
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.trekId,
    this.badges = const [],
    this.approval = 'approved',
  });

  String? get cover => photos.isEmpty ? null : photos.first;
}

class Trek {
  final int id;
  final String name;
  final int? regionId;
  final String difficulty;
  final int days;
  final int? maxAltitudeM;
  final double? distanceKm;
  final String? description;
  final List<String> photos;
  final double? lat;
  final double? lng;
  final String? bestSeason;

  const Trek({
    required this.id,
    required this.name,
    this.regionId,
    this.difficulty = 'moderate',
    this.days = 1,
    this.maxAltitudeM,
    this.distanceKm,
    this.description,
    this.photos = const [],
    this.lat,
    this.lng,
    this.bestSeason,
  });

  /// Above ~3000 m altitude sickness becomes a real risk.
  bool get altitudeRisk => (maxAltitudeM ?? 0) > 3000;
  String? get cover => photos.isEmpty ? null : photos.first;
}
