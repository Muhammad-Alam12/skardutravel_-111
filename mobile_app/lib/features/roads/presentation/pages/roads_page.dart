import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/roads_controller.dart';

class RoadsPage extends GetView<RoadsController> {
  const RoadsPage({super.key});

  void _reportDialog(BuildContext context) {
    final name = TextEditingController();
    final note = TextEditingController();
    final status = 'open'.obs;
    Get.dialog(AlertDialog(
      title: Text('report_road'.tr),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Road (e.g. Skardu Road, Babusar Pass)')),
          const SizedBox(height: 12),
          Obx(() => DropdownButtonFormField<String>(
                initialValue: status.value,
                decoration: const InputDecoration(labelText: 'Status'),
                items: RoadsController.statuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                onChanged: (v) => status.value = v ?? 'open',
              )),
          const SizedBox(height: 12),
          TextField(controller: note, maxLines: 2, decoration: const InputDecoration(labelText: 'Note')),
        ]),
      ),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            if (name.text.trim().isEmpty) return;
            final ok = await controller.report(name.text.trim(), status.value, note.text.trim());
            if (ok) Get.back();
          },
          child: const Text('Send'),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('road_status'.tr)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _reportDialog(context),
        icon: const Icon(Icons.campaign_outlined),
        label: Text('report_road'.tr),
      ),
      body: Obx(() {
        if (controller.loading.value && controller.roads.isEmpty) return const LoadingView();
        if (controller.error.value != null && controller.roads.isEmpty) {
          return ErrorView(message: controller.error.value!, onRetry: controller.load);
        }
        if (controller.roads.isEmpty) return const EmptyView(message: 'No road reports yet', icon: Icons.add_road);
        return RefreshIndicator(
          onRefresh: () => ApiCache.forceNetwork(controller.load),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
            itemCount: controller.roads.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final r = controller.roads[i];
              return Card(
                child: ListTile(
                  leading: Icon(r.isProblem ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                      color: r.isProblem ? Colors.orange : Colors.green),
                  title: Text(r.roadName),
                  subtitle: Text([if (r.note != null && r.note!.isNotEmpty) r.note!, 'Updated ${Fmt.dateTime(r.updatedAt)}'].join('\n')),
                  isThreeLine: r.note != null && r.note!.isNotEmpty,
                  trailing: StatusChip(r.status),
                ),
              );
            },
          ),
        );
      }),
    );
  }
}
