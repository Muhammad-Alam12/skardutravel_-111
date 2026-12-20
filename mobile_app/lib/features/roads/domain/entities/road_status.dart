class RoadStatus {
  final int id;
  final String roadName;
  final String status; // open|closed|partial|landslide|snow
  final String? note;
  final double? lat;
  final double? lng;
  final DateTime? updatedAt;

  const RoadStatus({
    required this.id,
    required this.roadName,
    required this.status,
    this.note,
    this.lat,
    this.lng,
    this.updatedAt,
  });

  bool get isProblem => status != 'open';
}
