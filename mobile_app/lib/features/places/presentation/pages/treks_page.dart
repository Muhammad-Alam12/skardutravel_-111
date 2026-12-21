import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/treks_controller.dart';

class TreksPage extends GetView<TreksController> {
  const TreksPage({super.key});

  static const difficulties = ['easy', 'moderate', 'hard', 'extreme'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('treks'.tr)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: TextField(
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search treks'),
            onSubmitted: controller.search,
          ),
        ),
        Obx(() => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: difficulties
                    .map((d) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            label: Text(d),
                            selected: controller.difficulty.value == d,
                            onSelected: (v) => controller.difficulty.value = v ? d : null,
                          ),
                        ))
                    .toList(),
              ),
            )),
        Expanded(
          child: Obx(() {
            if (controller.loading.value && controller.treks.isEmpty) return const LoadingView();
            if (controller.error.value != null && controller.treks.isEmpty) {
              return ErrorView(message: controller.error.value!, onRetry: controller.load);
            }
            final list = controller.visible;
            if (list.isEmpty) return const EmptyView(message: 'No treks found', icon: Icons.hiking);
            return RefreshIndicator(
              onRefresh: () => ApiCache.forceNetwork(controller.load),
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final t = list[i];
                  return Card(
                    child: ListTile(
                      leading: AppNetworkImage(t.cover, width: 56, height: 56),
                      title: Text(t.name),
                      subtitle: Text([
                        t.difficulty,
                        '${t.days} day(s)',
                        if (t.maxAltitudeM != null) '${t.maxAltitudeM} m',
                        if (t.distanceKm != null) Fmt.km(t.distanceKm),
                      ].join(' · ')),
                      trailing: t.altitudeRisk ? const Icon(Icons.warning_amber_rounded, color: Colors.orange) : null,
                      onTap: () => Get.toNamed(Routes.trekDetail, arguments: t),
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
