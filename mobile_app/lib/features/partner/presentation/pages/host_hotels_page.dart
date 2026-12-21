import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/badge_chips.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/host_hotels_controller.dart';

class HostHotelsPage extends GetView<HostHotelsController> {
  const HostHotelsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('my_hotels'.tr)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(Routes.hotelForm),
        icon: const Icon(Icons.add),
        label: const Text('Add hotel'),
      ),
      body: Obx(() {
        if (controller.loading.value && controller.hotels.isEmpty) return const LoadingView();
        if (controller.error.value != null && controller.hotels.isEmpty) {
          return ErrorView(message: controller.error.value!, onRetry: controller.load);
        }
        if (controller.hotels.isEmpty) {
          return EmptyView(
            message: 'No hotels yet. Add your first property.',
            icon: Icons.hotel_outlined,
            actionLabel: 'add_hotel_first'.tr,
            onAction: () => Get.toNamed(Routes.hotelForm),
          );
        }
        return RefreshIndicator(
          onRefresh: () => ApiCache.forceNetwork(controller.load),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
            itemCount: controller.hotels.length,
            itemBuilder: (_, i) {
              final h = controller.hotels[i];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      AppNetworkImage(h.cover, width: 64, height: 64),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(h.name, style: Theme.of(context).textTheme.titleMedium),
                          Text('${h.type} · ${h.city ?? ''} · ${h.rooms.length} room type(s)'),
                          if (h.fromPrice != null) Text('from ${Fmt.pkr(h.fromPrice!)}'),
                          // pending / rejected listings are not visible to travelers yet
                          if (h.approval != 'approved') ...[const SizedBox(height: 4), StatusChip(h.approval)],
                        ]),
                      ),
                    ]),
                    BadgeChips(h.badges),
                    Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      TextButton.icon(
                        onPressed: () => Get.toNamed(Routes.hotelForm, arguments: h),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () => Get.toNamed(Routes.hostRooms, arguments: h.id),
                        icon: const Icon(Icons.bed_outlined),
                        label: const Text('Rooms & dates'),
                      ),
                    ]),
                  ]),
                ),
              );
            },
          ),
        );
      }),
    );
  }
}
