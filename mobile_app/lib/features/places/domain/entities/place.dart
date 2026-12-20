class Place {
  final int id;
  final String name;
  final String? nameUr;
  final String category;
  final String? description;
  final double lat;
  final double lng;
  final int? regionId;
  final List<String> photos;
  final Map<String, dynamic> tags;
  final bool isFeatured;
  final double? distanceKm;

  const Place({
    required this.id,
    required this.name,
    required this.category,
    required this.lat,
    required this.lng,
    this.nameUr,
    this.description,
    this.regionId,
    this.photos = const [],
    this.tags = const {},
    this.isFeatured = false,
    this.distanceKm,
  });

  String? get cover => photos.isEmpty ? null : photos.first;

  /// Month numbers (1-12) from tags.best_months.
  List<int> get bestMonths {
    final v = tags['best_months'];
    if (v is List) return v.map((e) => int.tryParse(e.toString()) ?? 0).where((m) => m >= 1 && m <= 12).toList();
    return const [];
  }

  String? get seasonNote => tags['season_note']?.toString();
}

/// Result of GET /places/{id}/season.
class PlaceSeason {
  final List<int> bestMonths;
  final String? note;
  final bool openNow;
  const PlaceSeason({this.bestMonths = const [], this.note, this.openNow = true});
}
