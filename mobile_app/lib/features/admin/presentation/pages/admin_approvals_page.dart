import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/admin_entities.dart';
import '../controllers/admin_controllers.dart';

/// Pending hotels, vehicles, tours, places, road reports and posts.
class AdminApprovalsPage extends GetView<AdminApprovalsController> {
  const AdminApprovalsPage({super.key});

  @override
  Widget build(BuildContext context) {
    const kinds = AdminKinds.approvals;
    return DefaultTabController(
      length: kinds.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text('approvals'.tr),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: kinds.map((k) => Tab(text: 'kind_$k'.tr)).toList(),
          ),
        ),
        body: TabBarView(children: kinds.map((k) => _Queue(kind: k)).toList()),
      ),
    );
  }
}

class _Queue extends StatefulWidget {
  const _Queue({required this.kind});
  final String kind;

  @override
  State<_Queue> createState() => _QueueState();
}

class _QueueState extends State<_Queue> {
  final controller = Get.find<AdminApprovalsController>();
  String get kind => widget.kind;

  @override
  void initState() {
    super.initState();
    // tabs load the first time they are shown
    if (controller.items[kind] == null && !controller.loading.contains(kind)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => controller.load(kind));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final list = controller.items[kind];
      if (list == null) {
        return controller.error.value != null && !controller.loading.contains(kind)
            ? ErrorView(message: controller.error.value!, onRetry: () => controller.load(kind))
            : const LoadingView();
      }
      if (list.isEmpty) {
        return RefreshIndicator(
          onRefresh: () => ApiCache.forceNetwork(() => controller.load(kind)),
          child: ListView(children: [EmptyView(message: 'nothing_pending'.tr, icon: Icons.done_all)]),
        );
      }
      return RefreshIndicator(
        onRefresh: () => ApiCache.forceNetwork(() => controller.load(kind)),
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: list.length,
          itemBuilder: (_, i) => _PendingTile(list[i]),
        ),
      );
    });
  }
}

class _PendingTile extends GetView<AdminApprovalsController> {
  const _PendingTile(this.item);
  final AdminItem item;

  @override
  Widget build(BuildContext context) {
    final raw = item.raw;
    final extra = [
      if (raw['description'] != null) raw['description'].toString(),
      if (raw['lat'] != null && raw['lng'] != null) '📍 ${raw['lat']}, ${raw['lng']}',
    ].join('\n');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (item.image != null) ...[AppNetworkImage(item.image, width: 56, height: 56), const SizedBox(width: 10)],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.title, maxLines: 3, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
                if (item.subtitle.isNotEmpty) Text(item.subtitle, style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ]),
          if (extra.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(extra, maxLines: 4, overflow: TextOverflow.ellipsis)),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton.icon(
              onPressed: () => controller.decide(item, approve: false),
              icon: const Icon(Icons.close, color: Colors.red),
              label: Text('reject'.tr),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => controller.decide(item, approve: true),
              icon: const Icon(Icons.check),
              label: Text('approve'.tr),
            ),
          ]),
        ]),
      ),
    );
  }
}
