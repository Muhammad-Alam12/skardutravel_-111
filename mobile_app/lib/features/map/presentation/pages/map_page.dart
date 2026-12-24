import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/ui_kit.dart';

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

  static Color roadColor(String status) => switch (status) {
        'open' => AppColors.success,
        'partial' => AppColors.warning,
        _ => AppColors.danger,
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text('app_name'.tr,
            style: t.titleLarge?.copyWith(color: scheme.primary, fontWeight: FontWeight.w800)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Row(children: [
              Icon(Icons.location_on, color: scheme.primary),
              const SizedBox(width: 4),
              Obx(() => Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(controller.myLocation.value == null ? 'Skardu' : 'your_location'.tr,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    Text('Pakistan', style: t.bodySmall),
                  ])),
            ]),
          ),
          IconButton(
            tooltip: 'offline_maps'.tr,
            onPressed: () async {
              await Get.toNamed(Routes.offlineRegions);
              controller.refreshOfflineState();
            },
            icon: const Icon(Icons.download_for_offline_outlined),
          ),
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
                // road status: green open, amber partly open, red closed / landslide / snow
                ...controller.roads.where((r) => r.lat != null && r.lng != null).map((r) => Marker(
                      point: LatLng(r.lat!, r.lng!),
                      width: 30,
                      height: 30,
                      child: Tooltip(
                        message: '${r.roadName}: ${r.status}',
                        child: Container(
                          decoration: BoxDecoration(
                            color: roadColor(r.status),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.add_road, size: 15, color: Colors.white),
                        ),
                      ),
                    )),
                ...controller.places.map((p) => Marker(
                      point: LatLng(p.lat, p.lng),
                      width: 40,
                      height: 40,
                      child: GestureDetector(
                        onTap: () => controller.select(p),
                        child: _Pin(icon: categoryIcon(p.category), category: p.category, selected: sel?.id == p.id),
                      ),
                    )),
                if (fuel != null)
                  ...fuel.stations.map((s) => Marker(
                        point: LatLng(s.lat, s.lng),
                        width: 30,
                        height: 30,
                        child: const _Pin(icon: Icons.local_gas_station, category: 'fuel', selected: false),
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
        // filter chips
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
                    _FilterChip(
                      icon: Icons.layers_outlined,
                      label: 'all'.tr,
                      selected: controller.category.value == null,
                      onTap: () => controller.setCategory(null),
                    ),
                    ...controller.categories.map((c) => _FilterChip(
                          icon: categoryIcon(c),
                          label: 'cat_$c'.trOr(c.replaceAll('_', ' ').capitalizeFirst!),
                          selected: controller.category.value == c,
                          onTap: () => controller.setCategory(c),
                        )),
                  ],
                )),
          ),
        ),
        Obx(() => controller.loading.value
            ? const Positioned(top: 56, left: 0, right: 0, child: LinearProgressIndicator())
            : const SizedBox.shrink()),
        // offline badge + buttons above the road sheet
        Positioned(
          right: 12,
          bottom: 190,
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            FloatingActionButton.small(
              heroTag: 'add_place',
              tooltip: 'add_place'.tr,
              onPressed: () => Get.toNamed(Routes.addPlace),
              child: const Icon(Icons.add_location_alt_outlined),
            ),
            const SizedBox(height: 6),
            FloatingActionButton.small(
              heroTag: 'locate',
              tooltip: 'your_location'.tr,
              onPressed: controller.locate,
              child: const Icon(Icons.my_location),
            ),
            const SizedBox(height: 6),
            Obx(() => Material(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  elevation: 2,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    onTap: () async {
                      await Get.toNamed(Routes.offlineRegions);
                      controller.refreshOfflineState();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.download, size: 16, color: Colors.white),
                        const SizedBox(width: 6),
                        Text(controller.offlineSaved.value ? 'offline_map_saved'.tr : 'save_map_offline'.tr,
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                        if (controller.offlineSaved.value) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.check, size: 16, color: Colors.white),
                        ],
                      ]),
                    ),
                  ),
                )),
          ]),
        ),
        Obx(() {
          final p = controller.selected.value;
          final route = controller.route.value;
          final fuel = controller.fuel.value;
          if (p == null && route == null) return const _RoadSheet();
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
                      FilledButton.icon(onPressed: () => controller.routeTo(p), icon: const Icon(Icons.directions), label: Text('route'.tr)),
                    const SizedBox(width: 8),
                    if (p != null)
                      OutlinedButton(onPressed: () => Get.toNamed(Routes.placeDetail, arguments: p), child: Text('details'.tr)),
                    const Spacer(),
                    if (route != null) TextButton(onPressed: controller.clearRoute, child: Text('clear'.tr)),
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

/// Round coloured map pin (hotels blue, fuel orange, hospitals red...).
class _Pin extends StatelessWidget {
  const _Pin({required this.icon, required this.category, required this.selected});
  final IconData icon;
  final String category;
  final bool selected;

  static Color colorOf(String c) => switch (c) {
        'fuel' => const Color(0xFFEF7D22),
        'hospital' => AppColors.danger,
        'police' => const Color(0xFF3949AB),
        'hotel' => AppColors.primary,
        'restaurant' || 'cafe' || 'local_food' => const Color(0xFF8D6E63),
        'lake' || 'waterfall' => const Color(0xFF0097A7),
        _ => AppColors.primaryDark,
      };

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: selected ? 36 : 28,
          height: selected ? 36 : 28,
          decoration: BoxDecoration(
            color: selected ? AppColors.accent : colorOf(category),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
          ),
          child: Icon(icon, size: selected ? 20 : 15, color: Colors.white),
        ),
      );
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Material(
          color: selected ? AppColors.accent : AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          elevation: 2,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 18, color: selected ? AppColors.onAccent : Colors.white),
                const SizedBox(width: 6),
                Text(label,
                    style: TextStyle(
                        color: selected ? AppColors.onAccent : Colors.white, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        ),
      );
}

/// Draggable bottom sheet with every road and a coloured status dot.
class _RoadSheet extends GetView<TravelMapController> {
  const _RoadSheet();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return DraggableScrollableSheet(
      initialChildSize: 0.24,
      minChildSize: 0.1,
      maxChildSize: 0.7,
      builder: (context, scroll) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: AppRadius.sheet,
          boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 16, offset: Offset(0, -2))],
        ),
        child: Obx(() {
          final roads = controller.roads;
          final closed = roads.where((r) => r.isProblem).length;
          return ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(color: scheme.outlineVariant, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Text('road_status'.tr, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
              if (roads.isNotEmpty)
                Text('${roads.length - closed} ${'open'.tr} · $closed ${'with_issues'.tr}', style: t.bodySmall),
            ]),
            const SizedBox(height: 6),
            if (roads.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text('no_road_reports'.tr, style: t.bodyMedium),
              ),
            for (final r in roads)
              InkWell(
                onTap: r.lat == null ? () => Get.toNamed(Routes.roads) : () => controller.focus(r.lat!, r.lng!),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(children: [
                    StatusDot(MapPage.roadColor(r.status), size: 11),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text.rich(TextSpan(children: [
                        TextSpan(text: '${r.roadName} - '),
                        TextSpan(
                          text: 'road_${r.status}'.trOr(r.status) +
                              (r.note != null && r.note!.isNotEmpty && r.isProblem ? ' (${r.note})' : ''),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ]), maxLines: 2, overflow: TextOverflow.ellipsis),
                    ),
                    Icon(Icons.add_road, size: 20, color: scheme.onSurfaceVariant),
                  ]),
                ),
              ),
            TextButton(onPressed: () => Get.toNamed(Routes.roads), child: Text('report_road'.tr)),
          ]);
        }),
      ),
    );
  }
}

extension _TrOr on String {
  /// Translation of this key, or [fallback] when there is none.
  String trOr(String fallback) {
    final v = tr;
    return v == this ? fallback : v;
  }
}
