import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/rides_controller.dart';

class RidesPage extends GetView<RidesController> {
  const RidesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final fromC = TextEditingController();
    final toC = TextEditingController();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('rides'.tr),
          bottom: const TabBar(tabs: [Tab(text: 'Fixed routes'), Tab(text: 'My requests')]),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            await Get.toNamed(Routes.createRide);
            controller.loadRequests();
          },
          icon: const Icon(Icons.local_taxi),
          label: const Text('Request a ride'),
        ),
        body: TabBarView(children: [
          Column(children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(child: TextField(controller: fromC, decoration: const InputDecoration(labelText: 'From', isDense: true))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: toC, decoration: const InputDecoration(labelText: 'To', isDense: true))),
                IconButton.filled(
                  onPressed: () => controller.searchRoutes(from: fromC.text.trim(), to: toC.text.trim()),
                  icon: const Icon(Icons.search),
                ),
              ]),
            ),
            Expanded(
              child: Obx(() {
                if (controller.loading.value && controller.routes.isEmpty) return const LoadingView();
                if (controller.error.value != null && controller.routes.isEmpty) {
                  return ErrorView(message: controller.error.value!, onRetry: () => controller.searchRoutes(from: controller.from, to: controller.to));
                }
                if (controller.routes.isEmpty) return const EmptyView(message: 'No fixed routes found. Try requesting a ride.', icon: Icons.alt_route);
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
                  itemCount: controller.routes.length,
                  itemBuilder: (_, i) {
                    final r = controller.routes[i];
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.route)),
                        title: Text('${r.fromName} → ${r.toName}'),
                        subtitle: Text([
                          if (r.driverName != null) r.driverName!,
                          if (r.vehicle != null) r.vehicle!.label,
                          if (r.driverRating > 0) '★ ${r.driverRating.toStringAsFixed(1)}',
                          if (r.notes != null && r.notes!.isNotEmpty) r.notes!,
                        ].join(' · ')),
                        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(Fmt.pkr(r.fare), style: const TextStyle(fontWeight: FontWeight.w700)),
                          const Text('Book', style: TextStyle(fontSize: 12)),
                        ]),
                        onTap: () => controller.bookRoute(r),
                      ),
                    );
                  },
                );
              }),
            ),
          ]),
          Obx(() => controller.requests.isEmpty
              ? const EmptyView(message: 'No ride requests yet', icon: Icons.local_taxi_outlined)
              : RefreshIndicator(
                  onRefresh: () => ApiCache.forceNetwork(controller.loadRequests),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                    itemCount: controller.requests.length,
                    itemBuilder: (_, i) {
                      final r = controller.requests[i];
                      return Card(
                        child: ListTile(
                          title: Text('${r.pickupName} → ${r.dropName}'),
                          subtitle: Text('${Fmt.pkr(r.proposedFare)} · ${r.vehicleType} · ${r.offersCount} offer(s)'),
                          trailing: StatusChip(r.status),
                          onTap: r.isOpen ? () => Get.toNamed(Routes.rideOffers, arguments: r) : null,
                        ),
                      );
                    },
                  ),
                )),
        ]),
      ),
    );
  }
}
