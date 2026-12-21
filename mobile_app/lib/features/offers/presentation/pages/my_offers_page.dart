import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/offer.dart';
import '../controllers/my_offers_controller.dart';
import '../widgets/offer_widgets.dart';

/// Partner / admin: the offers I published.
class MyOffersPage extends GetView<MyOffersController> {
  const MyOffersPage({super.key});

  void _confirmDelete(Offer o) => Get.dialog(AlertDialog(
        title: Text('delete'.tr),
        content: Text('Delete "${o.title}"?'),
        actions: [
          TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
          FilledButton(
            onPressed: () {
              Get.back();
              controller.delete(o);
            },
            child: Text('delete'.tr),
          ),
        ],
      ));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('my_offers'.tr)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(Routes.offerForm),
        icon: const Icon(Icons.add),
        label: Text('new_offer'.tr),
      ),
      body: Obx(() {
        if (controller.loading.value && controller.offers.isEmpty) return const LoadingView();
        if (controller.error.value != null && controller.offers.isEmpty) {
          return ErrorView(message: controller.error.value!, onRetry: controller.load);
        }
        if (controller.offers.isEmpty) {
          return EmptyView(
            message: 'no_offers_yet'.tr,
            icon: Icons.local_offer_outlined,
            actionLabel: 'Create an offer',
            onAction: () => Get.toNamed(Routes.offerForm),
          );
        }
        return RefreshIndicator(
          onRefresh: () => ApiCache.forceNetwork(controller.load),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
            itemCount: controller.offers.length,
            itemBuilder: (_, i) {
              final o = controller.offers[i];
              return OfferCard(
                o,
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  StatusChip(o.isLive ? 'approved' : (o.isActive ? 'pending' : 'off')),
                  PopupMenuButton<String>(
                    onSelected: (v) => v == 'edit' ? Get.toNamed(Routes.offerForm, arguments: o) : _confirmDelete(o),
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'edit', child: Text('edit'.tr)),
                      PopupMenuItem(value: 'delete', child: Text('delete'.tr)),
                    ],
                  ),
                ]),
              );
            },
          ),
        );
      }),
    );
  }
}
