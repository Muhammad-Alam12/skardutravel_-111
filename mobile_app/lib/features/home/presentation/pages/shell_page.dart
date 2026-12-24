import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/widgets/offline_banner.dart';
import 'package:skardu_travel/core/widgets/server_waking_banner.dart';
import 'package:skardu_travel/features/bookings/presentation/pages/trips_page.dart';
import 'package:skardu_travel/features/explore/presentation/pages/explore_tab_page.dart';
import 'package:skardu_travel/features/map/presentation/pages/map_page.dart';
import 'package:skardu_travel/features/profile/presentation/pages/profile_page.dart';

import '../controllers/shell_controller.dart';
import 'home_page.dart';

/// Bottom navigation: Home, Trips, Explore, Map, Profile. Tabs are built on first visit and then kept alive.
class ShellPage extends GetView<ShellController> {
  const ShellPage({super.key});

  static Widget _tab(int i) {
    switch (i) {
      case ShellController.homeTab:
        return const HomePage();
      case ShellController.tripsTab:
        return const TripsPage();
      case ShellController.exploreTab:
        return const ExploreTabPage();
      case ShellController.mapTab:
        return const MapPage();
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
                    ShellController.tabCount, (i) => controller.visited.contains(i) ? _tab(i) : const SizedBox.shrink()),
              ),
            ),
          ]),
          bottomNavigationBar: NavigationBar(
            selectedIndex: controller.index.value,
            onDestinationSelected: controller.go,
            destinations: [
              NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home_rounded), label: 'home'.tr),
              NavigationDestination(icon: const Icon(Icons.calendar_today_outlined), selectedIcon: const Icon(Icons.calendar_today), label: 'trips'.tr),
              NavigationDestination(icon: const Icon(Icons.explore_outlined), selectedIcon: const Icon(Icons.explore), label: 'explore'.tr),
              NavigationDestination(icon: const Icon(Icons.location_on_outlined), selectedIcon: const Icon(Icons.location_on), label: 'map'.tr),
              NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: 'profile'.tr),
            ],
          ),
        ));
  }
}
