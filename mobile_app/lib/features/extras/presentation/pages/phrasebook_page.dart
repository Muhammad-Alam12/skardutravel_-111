import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/info_controllers.dart';

class PhrasebookPage extends GetView<PhrasebookController> {
  const PhrasebookPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text('phrasebook'.tr)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search a phrase'),
            onChanged: (v) => controller.query.value = v,
          ),
        ),
        Expanded(
          child: Obx(() {
            if (controller.loading.value && controller.items.isEmpty) return const LoadingView();
            if (controller.error.value != null && controller.items.isEmpty) {
              return ErrorView(message: controller.error.value!, onRetry: controller.load);
            }
            final list = controller.visible;
            if (list.isEmpty) return const EmptyView(message: 'No phrases found', icon: Icons.translate);
            return RefreshIndicator(
              onRefresh: () => ApiCache.forceNetwork(controller.load),
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final p = list[i];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(p.english, style: t.titleSmall),
                        if (p.urdu.isNotEmpty) Text('Urdu: ${p.urdu}'),
                        if (p.balti.isNotEmpty) Text('Balti: ${p.balti}'),
                        if (p.burushaski.isNotEmpty) Text('Burushaski: ${p.burushaski}'),
                      ]),
                    ),
                  );
                },
              ),
            );
          }),
        ),
      ]),
    );
  }
}
