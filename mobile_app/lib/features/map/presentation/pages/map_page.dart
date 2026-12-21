import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';

import '../controllers/travel_map_controller.dart';
import '../widgets/osm_tile_layer.dart';

IconData categoryIcon(String c) {
  switch (c) {
    case 'hotel':
      return Icons.hotel;
    case 'restaurant':
    case 'local_food':
      return Icons.restaurant;
    case 'cafe':
      return Icons.local_cafe;
    case 'handicraft':
      return Icons.storefront;
    case 'lake':
      return Icons.water;
    case 'fort':
    case 'museum':
      return Icons.account_balance;
    case 'hospital':
      return Icons.local_hospital;
    case 'police':
      return Icons.local_police;
    case 'fuel':
      return Icons.local_gas_station;
    case 'atm':
      return Icons.atm;
    case 'mosque':
      return Icons.mosque;
    case 'camping':
    case 'campsite':
      return Icons.cabin;
    case 'waterfall':
      return Icons.water_drop;
    case 'viewpoint':
      return Icons.landscape;
    case 'meadow':
      return Icons.grass;
    default:
      return Icons.place;
  }
}

class MapPage extends GetView<TravelMapController> {
  const MapPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text('map'.tr),
        actions: [
          IconButton(tooltip: 'Offline maps', onPressed: () => Get.toNamed(Routes.offlineRegions), icon: const Icon(Icons.download_for_offline_outlined)),
        ],
      ),
      body: Stack(children: [
        Obx(() {
          final sel = controller.selected.value;
          final route = controller.route.value;
          final fuel = controller.fuel.value;
          return FlutterMap(
            mapController: controller.mapController,
            options: MapOptions(
              initialCenter: sel != null ? LatLng(sel.lat, sel.lng) : TravelMapController.skardu,
              initialZoom: sel != null ? 13 : 10,
              minZoom: 5,
              maxZoom: 18,
              onTap: (_, __) => controller.select(null),
            ),
            children: [
              const OsmTileLayer(),
              if (route != null && route.geometry.length > 1)
                PolylineLayer(polylines: [
                  Polyline(
                    points: route.geometry.map((e) => LatLng(e[0], e[1])).toList(),
                    strokeWidth: 5,
                    color: scheme.primary,
                  ),
                ]),
              MarkerLayer(markers: [
                ...controller.places.map((p) => Marker(
                      point: LatLng(p.lat, p.lng),
                      width: 40,
                      height: 40,
                      child: GestureDetector(
                        onTap: () => controller.select(p),
                        child: Icon(categoryIcon(p.category),
                            color: sel?.id == p.id ? Colors.red : scheme.primary, size: sel?.id == p.id ? 38 : 30),
                      ),
                    )),
                if (fuel != null)
                  ...fuel.stations.map((s) => Marker(
                        point: LatLng(s.lat, s.lng),
                        width: 30,
                        height: 30,
                        child: const Icon(Icons.local_gas_station, color: Colors.deepOrange),
                      )),
                if (controller.myLocation.value != null)
                  Marker(
                    point: controller.myLocation.value!,
                    width: 24,
                    height: 24,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                    ),
                  ),
              ]),
              const OsmAttribution(),
            ],
          );
        }),
        Positioned(
          top: 8,
          left: 0,
          right: 0,
          child: SizedBox(
            height: 44,
            child: Obx(() => ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: const Text('All'),
                        selected: controller.category.value == null,
                        onSelected: (_) => controller.setCategory(null),
                      ),
                    ),
                    ...controller.categories.map((c) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            avatar: Icon(categoryIcon(c), size: 16),
                            label: Text(c.replaceAll('_', ' ')),
                            selected: controller.category.value == c,
                            onSelected: (_) => controller.setCategory(c),
                          ),
                        )),
                  ],
                )),
          ),
        ),
        Obx(() => controller.loading.value
            ? const Positioned(top: 56, left: 0, right: 0, child: LinearProgressIndicator())
            : const SizedBox.shrink()),
        Positioned(
          right: 12,
          bottom: 236,
          child: FloatingActionButton.small(
            heroTag: 'add_place',
            tooltip: 'add_place'.tr,
            onPressed: () => Get.toNamed(Routes.addPlace),
            child: const Icon(Icons.add_location_alt_outlined),
          ),
        ),
        Positioned(
          right: 12,
          bottom: 180,
          child: FloatingActionButton.small(
            heroTag: 'locate',
            onPressed: controller.locate,
            child: const Icon(Icons.my_location),
          ),
        ),
        Obx(() {
          final p = controller.selected.value;
          final route = controller.route.value;
          final fuel = controller.fuel.value;
          if (p == null && route == null) return const SizedBox.shrink();
          return Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (p != null) ...[
                    Row(children: [
                      Icon(categoryIcon(p.category)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(p.name, style: Theme.of(context).textTheme.titleMedium)),
                      IconButton(onPressed: () => controller.select(null), icon: const Icon(Icons.close)),
                    ]),
                    if (p.description != null) Text(p.description!, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                  if (route != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('${Fmt.km(route.distanceKm)} · ${Fmt.duration(route.durationMin)}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  if (fuel != null)
                    Text('${fuel.stations.length} fuel stop(s) on the way · longest gap ${Fmt.km(fuel.longestGapKm)}'
                        '${fuel.longestGapKm > 100 ? ' - fill up before leaving!' : ''}'),
                  const SizedBox(height: 8),
                  Row(children: [
                    if (p != null)
                      FilledButton.icon(onPressed: () => controller.routeTo(p), icon: const Icon(Icons.directions), label: const Text('Route')),
                    const SizedBox(width: 8),
                    if (p != null)
                      OutlinedButton(onPressed: () => Get.toNamed(Routes.placeDetail, arguments: p), child: const Text('Details')),
                    const Spacer(),
                    if (route != null) TextButton(onPressed: controller.clearRoute, child: const Text('Clear')),
                  ]),
                ]),
              ),
            ),
          );
        }),
      ]),
    );
  }
}
