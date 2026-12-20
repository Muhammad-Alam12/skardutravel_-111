import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/planning_controllers.dart';

class PackingPage extends GetView<PackingController> {
  const PackingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('packing'.tr),
        actions: [IconButton(tooltip: 'Uncheck all', onPressed: controller.reset, icon: const Icon(Icons.restart_alt))],
      ),
      body: Obx(() {
        final byCat = <String, List<int>>{};
        for (var i = 0; i < controller.items.length; i++) {
          byCat.putIfAbsent(controller.items[i].category, () => []).add(i);
        }
        return ListView(padding: const EdgeInsets.all(12), children: [
          Wrap(spacing: 6, children: [
            for (final s in PackingController.seasons)
              ChoiceChip(label: Text(s), selected: controller.season.value == s, onSelected: (_) => controller.setSeason(s)),
          ]),
          Wrap(spacing: 6, children: [
            for (final a in PackingController.activities)
              ChoiceChip(label: Text(a.replaceAll('_', ' ')), selected: controller.activity.value == a, onSelected: (_) => controller.setActivity(a)),
          ]),
          const SizedBox(height: 8),
          if (controller.loading.value && controller.items.isEmpty) const LoadingView(),
          if (controller.error.value != null && controller.items.isEmpty) ErrorView(message: controller.error.value!, onRetry: controller.load),
          if (controller.items.isNotEmpty)
            LinearProgressIndicator(value: controller.done / controller.items.length, minHeight: 8, borderRadius: BorderRadius.circular(6)),
          if (controller.items.isNotEmpty) Text('${controller.done} of ${controller.items.length} packed'),
          for (final e in byCat.entries) ...[
            SectionHeader(e.key.replaceAll('_', ' ')),
            ...e.value.map((i) {
              final item = controller.items[i];
              return CheckboxListTile(
                dense: true,
                value: controller.checks[item.name] ?? false,
                onChanged: (v) => controller.toggle(item, v ?? false),
                title: Text(item.name),
                secondary: item.essential ? const Icon(Icons.priority_high, color: Colors.red, size: 18) : null,
              );
            }),
          ],
        ]);
      }),
    );
  }
}
