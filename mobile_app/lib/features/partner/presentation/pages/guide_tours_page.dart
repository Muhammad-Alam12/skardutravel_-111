import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/badge_chips.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/guide_tours_controller.dart';

class GuideToursPage extends GetView<GuideToursController> {
  const GuideToursPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('my_tours'.tr)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(Routes.tourForm),
        icon: const Icon(Icons.add),
        label: const Text('Add tour'),
      ),
      body: Obx(() {
        if (controller.loading.value && controller.tours.isEmpty) return const LoadingView();
        if (controller.error.value != null && controller.tours.isEmpty) {
          return ErrorView(message: controller.error.value!, onRetry: controller.load);
        }
        if (controller.tours.isEmpty) {
          return EmptyView(
            message: 'No tours yet. Publish your first one.',
            icon: Icons.tour_outlined,
            actionLabel: 'Publish a tour',
            onAction: () => Get.toNamed(Routes.tourForm),
          );
        }
        return RefreshIndicator(
          onRefresh: () => ApiCache.forceNetwork(controller.load),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
            itemCount: controller.tours.length,
            itemBuilder: (_, i) {
              final t = controller.tours[i];
              return Card(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ListTile(
                    leading: AppNetworkImage(t.cover, width: 56, height: 56),
                    title: Text(t.title),
                    subtitle: Text('${t.kind} · ${t.days} day(s) · ${Fmt.pkr(t.pricePerPerson)}/person · max ${t.maxGroup}'),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () => Get.toNamed(Routes.tourForm, arguments: t),
                  ),
                  if (t.approval != 'approved')
                    Padding(padding: const EdgeInsets.fromLTRB(16, 0, 12, 4), child: StatusChip(t.approval)),
                  Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 8), child: BadgeChips(t.badges)),
                ]),
              );
            },
          ),
        );
      }),
    );
  }
}
