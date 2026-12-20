import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:skardu_travel/core/map/tile_cache.dart';
import 'package:skardu_travel/core/network/api_client.dart';

/// OSM tiles with our offline disk cache and the attribution the licence requires.
class OsmTileLayer extends StatelessWidget {
  const OsmTileLayer({super.key});

  @override
  Widget build(BuildContext context) => TileLayer(
        urlTemplate: ApiConfig.tileUrl,
        userAgentPackageName: ApiConfig.userAgentPackageName,
        tileProvider: CachedTileProvider(),
        maxNativeZoom: 19,
      );
}

class OsmAttribution extends StatelessWidget {
  const OsmAttribution({super.key});

  @override
  Widget build(BuildContext context) => const SimpleAttributionWidget(source: Text('OpenStreetMap contributors'));
}
