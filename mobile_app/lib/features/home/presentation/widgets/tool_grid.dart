import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';

class ToolItem {
  final String labelKey;
  final IconData icon;
  final String route;
  final Color? color;
  const ToolItem(this.labelKey, this.icon, this.route, {this.color});
}

/// Quick access grid on the home tab.
class ToolGrid extends StatelessWidget {
  const ToolGrid({super.key});

  static const items = [
    ToolItem('hotels', Icons.hotel_outlined, Routes.hotels),
    ToolItem('rides', Icons.directions_car_outlined, Routes.rides),
    ToolItem('rent_a_car', Icons.car_rental, Routes.rentals),
    ToolItem('offers', Icons.local_offer_outlined, Routes.offers, color: Colors.redAccent),
    ToolItem('tours', Icons.tour_outlined, Routes.tours),
    ToolItem('treks', Icons.hiking, Routes.treks),
    ToolItem('weather', Icons.cloud_outlined, Routes.weather),
    ToolItem('sos', Icons.sos, Routes.emergency, color: Colors.red),
    ToolItem('ask_skardu', Icons.chat_bubble_outline, Routes.assistant, color: Colors.indigo),
    ToolItem('smart_planner', Icons.auto_awesome, Routes.smartPlanner, color: Colors.deepPurple),
    ToolItem('flights', Icons.flight_takeoff, Routes.flights, color: Colors.blue),
    ToolItem('offline_pack', Icons.download_for_offline_outlined, Routes.offlinePack, color: Colors.green),
    ToolItem('trip_planner', Icons.edit_calendar_outlined, Routes.planner),
    ToolItem('currency', Icons.currency_exchange, Routes.currency, color: Colors.teal),
    ToolItem('budget', Icons.calculate_outlined, Routes.budget),
    ToolItem('packing', Icons.backpack_outlined, Routes.packing),
    ToolItem('events', Icons.celebration_outlined, Routes.events),
    ToolItem('guides', Icons.menu_book_outlined, Routes.guides),
    ToolItem('phrasebook', Icons.translate, Routes.phrasebook),
    ToolItem('lost_found', Icons.search_off, Routes.lostFound),
    ToolItem('road_status', Icons.traffic_outlined, Routes.roads),
    ToolItem('fuel_stops', Icons.local_gas_station_outlined, Routes.fuelStops),
    ToolItem('add_place', Icons.add_location_alt_outlined, Routes.addPlace),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.85,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final t = items[i];
        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Get.toNamed(t.route),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: (t.color ?? scheme.primary).withValues(alpha: 0.12),
              child: Icon(t.icon, color: t.color ?? scheme.primary),
            ),
            const SizedBox(height: 6),
            Text(t.labelKey.tr,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12)),
          ]),
        );
      },
    );
  }
}
