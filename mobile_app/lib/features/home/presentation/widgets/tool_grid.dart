import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/widgets/ui_kit.dart';

import '../controllers/shell_controller.dart';

class ToolItem {
  final String labelKey;
  final IconData icon;

  /// Named route to open, or null when [tab] switches a bottom-navigation tab instead.
  final String? route;
  final int? tab;
  final bool danger;
  const ToolItem(this.labelKey, this.icon, this.route, {this.danger = false, this.tab});

  void open() {
    if (tab != null && Get.isRegistered<ShellController>()) {
      Get.find<ShellController>().go(tab!);
    } else if (route != null) {
      Get.toNamed(route!);
    }
  }
}

/// Grid of rounded tool tiles. The home tab shows the 8 [primary] tools; "All tools" shows every one.
class ToolGrid extends StatelessWidget {
  const ToolGrid({super.key, this.items = ToolGrid.all, this.closeFirst = false});
  final List<ToolItem> items;

  /// Closes the sheet the grid sits in before opening a tool.
  final bool closeFirst;

  /// The 4 x 2 grid on the home tab.
  static const primary = [
    ToolItem('hotels', Icons.bed_outlined, Routes.hotels),
    ToolItem('cars', Icons.directions_car_filled_outlined, Routes.rentals),
    ToolItem('tours', Icons.hiking, Routes.tours),
    ToolItem('map', Icons.map_outlined, Routes.roads, tab: ShellController.mapTab),
    ToolItem('roads', Icons.add_road, Routes.roads),
    ToolItem('ask_skardu', Icons.forum_outlined, Routes.assistant),
    ToolItem('currency', Icons.currency_exchange, Routes.currency),
    ToolItem('sos', Icons.phone_in_talk_outlined, Routes.emergency, danger: true),
  ];

  /// Every tool (the "All tools" sheet).
  static const all = [
    ToolItem('hotels', Icons.bed_outlined, Routes.hotels),
    ToolItem('rides', Icons.local_taxi_outlined, Routes.rides),
    ToolItem('rent_a_car', Icons.car_rental, Routes.rentals),
    ToolItem('offers', Icons.local_offer_outlined, Routes.offers),
    ToolItem('tours', Icons.hiking, Routes.tours),
    ToolItem('treks', Icons.terrain_outlined, Routes.treks),
    ToolItem('weather', Icons.cloud_outlined, Routes.weather),
    ToolItem('sos', Icons.phone_in_talk_outlined, Routes.emergency, danger: true),
    ToolItem('ask_skardu', Icons.forum_outlined, Routes.assistant),
    ToolItem('smart_planner', Icons.auto_awesome, Routes.smartPlanner),
    ToolItem('flights', Icons.flight_takeoff, Routes.flights),
    ToolItem('offline_pack', Icons.download_for_offline_outlined, Routes.offlinePack),
    ToolItem('trip_planner', Icons.edit_calendar_outlined, Routes.planner),
    ToolItem('currency', Icons.currency_exchange, Routes.currency),
    ToolItem('budget', Icons.calculate_outlined, Routes.budget),
    ToolItem('packing', Icons.backpack_outlined, Routes.packing),
    ToolItem('events', Icons.celebration_outlined, Routes.events),
    ToolItem('guides', Icons.menu_book_outlined, Routes.guides),
    ToolItem('phrasebook', Icons.translate, Routes.phrasebook),
    ToolItem('lost_found', Icons.search_off, Routes.lostFound),
    ToolItem('road_status', Icons.add_road, Routes.roads),
    ToolItem('fuel_stops', Icons.local_gas_station_outlined, Routes.fuelStops),
    ToolItem('add_place', Icons.add_location_alt_outlined, Routes.addPlace),
  ];

  /// Bottom sheet listing every tool.
  static void showAll() => Get.bottomSheet(
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('all_tools'.tr, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              const Flexible(child: SingleChildScrollView(child: ToolGrid(items: all, closeFirst: true))),
            ]),
          ),
        ),
        isScrollControlled: true,
      );

  @override
  Widget build(BuildContext context) => _Grid(items: items, closeFirst: closeFirst);
}

class _Grid extends StatelessWidget {
  const _Grid({required this.items, required this.closeFirst});
  final List<ToolItem> items;
  final bool closeFirst;

  @override
  Widget build(BuildContext context) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          mainAxisSpacing: 10,
          crossAxisSpacing: 6,
          childAspectRatio: 0.86,
        ),
        itemCount: items.length,
        itemBuilder: (_, i) {
          final t = items[i];
          return ToolTile(
            icon: t.icon,
            label: t.labelKey.tr,
            danger: t.danger,
            onTap: () {
              if (closeFirst) Get.back();
              t.open();
            },
          );
        },
      );
}
