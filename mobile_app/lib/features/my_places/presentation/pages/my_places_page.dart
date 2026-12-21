import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/places/domain/entities/place.dart';

import '../controllers/my_places_controller.dart';

class MyPlacesPage extends GetView<MyPlacesController> {
  const MyPlacesPage({super.key});

  Future<void> _open(String route, {Place? place}) async {
    final r = await Get.toNamed(route, arguments: place);
    if (r != null) controller.load();
  }

  void _confirmDelete(Place p) => Get.dialog(AlertDialog(
        title: Text('delete'.tr),
        content: Text('Delete "${p.name}"?'),
        actions: [
          TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
          FilledButton(
            onPressed: () {
              Get.back();
              controller.delete(p);
            },
            child: Text('delete'.tr),
          ),
        ],
      ));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('my_places'.tr)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(Routes.addPlace),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: Text('add_place'.tr),
      ),
      body: Obx(() {
        if (controller.loading.value && controller.places.isEmpty) return const LoadingView();
        if (controller.error.value != null && controller.places.isEmpty) {
          return ErrorView(message: controller.error.value!, onRetry: controller.load);
        }
        if (controller.places.isEmpty) {
          return EmptyView(
            message: 'no_places_yet'.tr,
            icon: Icons.add_location_alt_outlined,
            actionLabel: 'add_place'.tr,
            onAction: () => _open(Routes.addPlace),
          );
        }
        return RefreshIndicator(
          onRefresh: () => ApiCache.forceNetwork(controller.load),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
            itemCount: controller.places.length,
            itemBuilder: (_, i) {
              final p = controller.places[i];
              return Card(
                child: ListTile(
                  leading: AppNetworkImage(p.cover, width: 56, height: 56),
                  title: Text(p.name),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(children: [
                      StatusChip(p.approval),
                      const SizedBox(width: 6),
                      Flexible(child: Text(p.category, overflow: TextOverflow.ellipsis)),
                    ]),
                  ),
                  onTap: p.approval == 'approved' ? () => Get.toNamed(Routes.placeDetail, arguments: p) : null,
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) => v == 'edit' ? _open(Routes.addPlace, place: p) : _confirmDelete(p),
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'edit', child: Text('edit'.tr)),
                      PopupMenuItem(value: 'delete', child: Text('delete'.tr)),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      }),
    );
  }
}
