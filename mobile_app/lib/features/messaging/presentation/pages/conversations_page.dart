import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/widgets/skeleton.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/message.dart';
import '../controllers/chat_controller.dart';

/// "Messages": every booking conversation (staff see all of them), newest first, with unread counts.
class ConversationsPage extends GetView<ConversationsController> {
  const ConversationsPage({super.key});

  static IconData typeIcon(String type) => switch (type) {
        'hotel' => Icons.bed_outlined,
        'tour' => Icons.hiking,
        'rental' => Icons.directions_car_filled_outlined,
        _ => Icons.forum_outlined,
      };

  static String when(DateTime? d) {
    if (d == null) return '';
    final l = d.toLocal();
    final now = DateTime.now();
    return l.year == now.year && l.month == now.month && l.day == now.day
        ? DateFormat('HH:mm').format(l)
        : DateFormat('d MMM').format(l);
  }

  Future<void> _open(Conversation c) async {
    await Get.toNamed(Routes.chat, arguments: {'booking_id': c.bookingId, 'title': c.title});
    controller.load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text('messages'.tr)),
      body: Obx(() {
        if (controller.loading.value && controller.items.isEmpty) return const SkeletonList();
        if (controller.error.value != null && controller.items.isEmpty) {
          return ErrorView(message: controller.error.value!, onRetry: controller.load);
        }
        return RefreshIndicator(
          onRefresh: controller.load,
          child: controller.items.isEmpty
              ? ListView(children: [EmptyView(message: 'no_messages_yet'.tr, icon: Icons.forum_outlined)])
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: controller.items.length,
                  separatorBuilder: (_, __) => const Divider(indent: 72, height: 1),
                  itemBuilder: (_, i) {
                    final c = controller.items[i];
                    final unread = c.unread > 0;
                    return ListTile(
                      onTap: () => _open(c),
                      leading: CircleAvatar(
                        backgroundColor: scheme.primaryContainer,
                        child: Icon(typeIcon(c.type), color: scheme.onPrimaryContainer),
                      ),
                      title: Text(c.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleSmall?.copyWith(fontWeight: unread ? FontWeight.w800 : FontWeight.w600)),
                      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text([c.otherName ?? c.travelerName, c.code].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall),
                        Text(c.lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodyMedium?.copyWith(fontWeight: unread ? FontWeight.w700 : null)),
                      ]),
                      isThreeLine: true,
                      trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(when(c.lastAt), style: t.labelSmall),
                        const SizedBox(height: 4),
                        if (unread) Badge(label: Text('${c.unread}')),
                      ]),
                    );
                  },
                ),
        );
      }),
    );
  }
}
