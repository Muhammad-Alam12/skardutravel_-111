import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/notifications_controller.dart';

class NotificationsPage extends GetView<NotificationsController> {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('notifications'.tr),
        actions: [IconButton(tooltip: 'Mark all read', onPressed: controller.markAll, icon: const Icon(Icons.done_all))],
      ),
      body: Obx(() {
        if (controller.loading.value && controller.items.isEmpty) return const LoadingView();
        if (controller.error.value != null && controller.items.isEmpty) {
          return ErrorView(message: controller.error.value!, onRetry: controller.load);
        }
        if (controller.items.isEmpty) return const EmptyView(message: 'No notifications', icon: Icons.notifications_none);
        return RefreshIndicator(
          onRefresh: () => ApiCache.forceNetwork(controller.load),
          child: ListView.separated(
            itemCount: controller.items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final n = controller.items[i];
              final bookingId = asIntOrNull(n.data['booking_id']);
              return ListTile(
                leading: CircleAvatar(
                  child: Icon(n.isRead ? Icons.notifications_none : Icons.notifications_active),
                ),
                title: Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.normal : FontWeight.w700)),
                subtitle: Text('${n.body}\n${Fmt.dateTime(n.createdAt)}'),
                isThreeLine: true,
                onTap: () {
                  controller.markRead(n);
                  if (bookingId != null) Get.toNamed(Routes.bookingDetail, arguments: bookingId);
                },
              );
            },
          ),
        );
      }),
    );
  }
}
