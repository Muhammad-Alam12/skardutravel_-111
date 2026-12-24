import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/booking.dart';
import '../controllers/trips_controller.dart';
import '../widgets/booking_tile.dart';

class TripsPage extends GetView<TripsController> {
  const TripsPage({super.key});

  Widget _list(List<Booking> items, String empty) {
    if (items.isEmpty) {
      return EmptyView(
        message: empty,
        icon: Icons.luggage_outlined,
        actionLabel: 'hotels'.tr,
        onAction: () => Get.toNamed(Routes.hotels),
      );
    }
    return RefreshIndicator(
      onRefresh: () => ApiCache.forceNetwork(controller.load),
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: items.length,
        itemBuilder: (_, i) => BookingTile(
          items[i],
          onTap: () async {
            await Get.toNamed(Routes.bookingDetail, arguments: items[i]);
            controller.load();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('trips'.tr),
          actions: [
            IconButton(tooltip: 'messages'.tr, onPressed: () => Get.toNamed(Routes.messages), icon: const Icon(Icons.forum_outlined)),
            IconButton(tooltip: 'Trip planner', onPressed: () => Get.toNamed(Routes.planner), icon: const Icon(Icons.edit_calendar)),
          ],
          bottom: const TabBar(tabs: [Tab(text: 'Upcoming'), Tab(text: 'Past')]),
        ),
        body: Obx(() {
          if (controller.loading.value && controller.bookings.isEmpty) return const LoadingView();
          if (controller.error.value != null && controller.bookings.isEmpty) {
            return ErrorView(message: controller.error.value!, onRetry: controller.load);
          }
          return TabBarView(children: [
            _list(controller.upcoming, 'No upcoming trips. Book a hotel, ride or tour!'),
            _list(controller.past, 'No past trips yet'),
          ]);
        }),
      ),
    );
  }
}
