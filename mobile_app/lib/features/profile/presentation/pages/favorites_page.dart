import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/favorites_list_controller.dart';

class FavoritesPage extends GetView<FavoritesListController> {
  const FavoritesPage({super.key});

  static IconData _icon(String type) => switch (type) {
        'hotel' => Icons.hotel,
        'tour' => Icons.tour,
        'place' => Icons.place,
        'trek' => Icons.hiking,
        _ => Icons.favorite,
      };

  static String? _route(String type) => switch (type) {
        'hotel' => Routes.hotelDetail,
        'tour' => Routes.tourDetail,
        'place' => Routes.placeDetail,
        'trek' => Routes.trekDetail,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('favorites'.tr)),
      body: Obx(() {
        if (controller.loading.value && controller.items.isEmpty) return const LoadingView();
        if (controller.error.value != null && controller.items.isEmpty) {
          return ErrorView(message: controller.error.value!, onRetry: controller.load);
        }
        if (controller.items.isEmpty) {
          return EmptyView(
            message: 'Tap the heart on a hotel, tour or place to save it here',
            icon: Icons.favorite_border,
            actionLabel: 'hotels'.tr,
            onAction: () => Get.toNamed(Routes.hotels),
          );
        }
        return RefreshIndicator(
          onRefresh: () => ApiCache.forceNetwork(controller.load),
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: controller.items.length,
            itemBuilder: (_, i) {
              final f = controller.items[i];
              final route = _route(f.itemType);
              return Card(
                child: ListTile(
                  leading: Icon(_icon(f.itemType)),
                  title: Text('${f.itemType.capitalizeFirst} #${f.itemId}'),
                  onTap: route == null ? null : () => Get.toNamed(route, arguments: f.itemId),
                  trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => controller.remove(f)),
                ),
              );
            },
          ),
        );
      }),
    );
  }
}
