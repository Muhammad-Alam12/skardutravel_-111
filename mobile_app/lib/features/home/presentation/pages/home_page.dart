import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';
import 'package:skardu_travel/features/hotels/presentation/widgets/hotel_card.dart';
import 'package:skardu_travel/features/offers/presentation/widgets/offer_widgets.dart';
import 'package:skardu_travel/features/places/domain/entities/place.dart';

import 'package:skardu_travel/features/explore/presentation/controllers/explore_controllers.dart';
import 'package:skardu_travel/features/explore/presentation/widgets/destination_card.dart';
import 'package:skardu_travel/features/explore/presentation/widgets/flight_status_card.dart';
import 'package:skardu_travel/features/explore/presentation/widgets/plan_trip_banner.dart';

import '../controllers/home_controller.dart';
import '../controllers/shell_controller.dart';
import '../widgets/tool_grid.dart';

class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = Get.find<SessionController>();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'ask_skardu',
        onPressed: () => Get.toNamed(Routes.assistant),
        icon: const Icon(Icons.auto_awesome),
        label: Text('ask_skardu'.tr),
      ),
      body: RefreshIndicator(
        onRefresh: () => ApiCache.forceNetwork(() async {
          await controller.load();
          if (Get.isRegistered<DestinationsController>()) await Get.find<DestinationsController>().load();
          if (Get.isRegistered<FlightsController>()) await Get.find<FlightsController>().load();
        }),
        child: ListView(padding: const EdgeInsets.only(bottom: 96), children: [
          _HomeHeader(session: session),
          const SizedBox(height: 8),
          const FlightStatusCard(),
          Obx(() => _RoadBanner(problems: controller.roadProblems.length, loaded: controller.roads.isNotEmpty)),
          const PlanTripBanner(),
          SectionHeader('explore_destinations'.tr),
          const DestinationStrip(),
          SectionHeader('quick_tools'.tr),
          const ToolGrid(),
          const OffersStrip(),
          SectionHeader('featured_hotels'.tr, action: 'see_all'.tr, onAction: () => Get.toNamed(Routes.hotels)),
          Obx(() {
            if (controller.loading.value && controller.featured.isEmpty) return const LoadingView();
            if (controller.featured.isEmpty) {
              return EmptyView(message: controller.error.value ?? 'nothing_here'.tr, icon: Icons.hotel_outlined);
            }
            return SizedBox(
              height: 230,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: controller.featured.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => HotelCard(controller.featured[i], compact: true),
              ),
            );
          }),
          SectionHeader('nearby_places'.tr, action: 'map'.tr, onAction: () => Get.find<ShellController>().go(1)),
          Obx(() {
            if (controller.nearby.isEmpty) {
              return controller.loading.value ? const LoadingView() : EmptyView(message: 'nothing_here'.tr, icon: Icons.place_outlined);
            }
            return SizedBox(
              height: 170,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: controller.nearby.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => _PlaceCard(controller.nearby[i]),
              ),
            );
          }),
        ]),
      ),
    );
  }
}

class _RoadBanner extends StatelessWidget {
  const _RoadBanner({required this.problems, required this.loaded});
  final int problems;
  final bool loaded;

  @override
  Widget build(BuildContext context) {
    if (!loaded) return const SizedBox.shrink();
    final ok = problems == 0;
    final color = ok ? Colors.green : Colors.orange;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          leading: Icon(ok ? Icons.check_circle_outline : Icons.warning_amber_rounded, color: color.shade800),
          title: Text(ok ? 'all_roads_open'.tr : '$problems ${'roads_with_issues'.tr}'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Get.toNamed(Routes.roads),
        ),
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard(this.place);
  final Place place;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SizedBox(
      width: 160,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Get.toNamed(Routes.placeDetail, arguments: place),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AppNetworkImage(place.cover, height: 100, width: double.infinity, radius: 0),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(place.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                Text(
                  [place.category.replaceAll('_', ' '), if (place.distanceKm != null) Fmt.km(place.distanceKm)].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySmall,
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Gradient header: greeting, notifications and the search pill.
class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.session});
  final SessionController session;

  static String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'good_morning'.tr;
    if (h < 17) return 'good_afternoon'.tr;
    return 'good_evening'.tr;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      padding: EdgeInsets.fromLTRB(20, top + 12, 12, 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, Color.lerp(scheme.primary, scheme.tertiary, 0.55)!],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Obx(() {
              final name = session.user.value?.fullName.split(' ').first;
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_greeting(), style: t.bodyMedium?.copyWith(color: Colors.white70)),
                Text(name == null || name.isEmpty ? 'app_name'.tr : 'Salaam, $name',
                    style: t.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
              ]);
            }),
          ),
          IconButton(
            tooltip: 'notifications'.tr,
            onPressed: () => Get.toNamed(Routes.notifications),
            icon: const Icon(Icons.notifications_outlined, color: Colors.white),
          ),
        ]),
        const SizedBox(height: 4),
        Text('home_tagline'.tr, style: t.bodySmall?.copyWith(color: Colors.white70)),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            elevation: 2,
            child: InkWell(
              borderRadius: BorderRadius.circular(30),
              onTap: () => Get.toNamed(Routes.search),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(children: [
                  Icon(Icons.search, color: scheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('search_hint'.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodyMedium?.copyWith(color: Colors.black54)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
