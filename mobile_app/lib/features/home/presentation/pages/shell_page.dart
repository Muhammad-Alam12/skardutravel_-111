import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/widgets/offline_banner.dart';
import 'package:skardu_travel/core/widgets/server_waking_banner.dart';
import 'package:skardu_travel/features/bookings/presentation/pages/trips_page.dart';
import 'package:skardu_travel/features/map/presentation/pages/map_page.dart';
import 'package:skardu_travel/features/profile/presentation/pages/profile_page.dart';

import '../controllers/shell_controller.dart';
import 'home_page.dart';

/// Bottom navigation: Home, Map, Trips, Profile. Tabs are built on first visit and then kept alive.
class ShellPage extends GetView<ShellController> {
  const ShellPage({super.key});

  static Widget _tab(int i) {
    switch (i) {
      case 0:
        return const HomePage();
      case 1:
        return const MapPage();
      case 2:
        return const TripsPage();
      default:
        return const ProfilePage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() => Scaffold(
          body: Column(children: [
            const OfflineBanner(),
            const ServerWakingBanner(),
            Expanded(
              child: IndexedStack(
                index: controller.index.value,
                children: List.generate(
                    4, (i) => controller.visited.contains(i) ? _tab(i) : const SizedBox.shrink()),
              ),
            ),
          ]),
          bottomNavigationBar: NavigationBar(
            selectedIndex: controller.index.value,
            onDestinationSelected: controller.go,
            destinations: [
              NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: 'home'.tr),
              NavigationDestination(icon: const Icon(Icons.map_outlined), selectedIcon: const Icon(Icons.map), label: 'map'.tr),
              NavigationDestination(icon: const Icon(Icons.luggage_outlined), selectedIcon: const Icon(Icons.luggage), label: 'trips'.tr),
              NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: 'profile'.tr),
            ],
          ),
        ));
  }
}
