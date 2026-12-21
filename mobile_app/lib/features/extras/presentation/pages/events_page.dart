import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:intl/intl.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/info_controllers.dart';

class EventsPage extends GetView<EventsController> {
  const EventsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('events'.tr)),
      body: Column(children: [
        Obx(() => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                      label: const Text('All'),
                      selected: controller.month.value == null,
                      onSelected: (_) => controller.setMonth(null)),
                ),
                for (var m = 1; m <= 12; m++)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(DateFormat.MMM().format(DateTime(2026, m))),
                      selected: controller.month.value == m,
                      onSelected: (_) => controller.setMonth(m),
                    ),
                  ),
              ]),
            )),
        Expanded(
          child: Obx(() {
            if (controller.loading.value && controller.items.isEmpty) return const LoadingView();
            if (controller.error.value != null && controller.items.isEmpty) {
              return ErrorView(message: controller.error.value!, onRetry: controller.load);
            }
            if (controller.items.isEmpty) {
              return const EmptyView(message: 'No events this month', icon: Icons.celebration_outlined);
            }
            return RefreshIndicator(
              onRefresh: () => ApiCache.forceNetwork(controller.load),
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                itemCount: controller.items.length,
                itemBuilder: (_, i) {
                  final e = controller.items[i];
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (e.photos.isNotEmpty) AppNetworkImage(e.photos.first, height: 140, width: double.infinity, radius: 0),
                      ListTile(
                        title: Text(e.title),
                        subtitle: Text([
                          '${Fmt.date(e.startDate)}${e.endDate != null ? ' → ${Fmt.date(e.endDate)}' : ''}',
                          if (e.placeName != null) e.placeName!,
                          if (e.description != null) e.description!,
                        ].join('\n')),
                      ),
                    ]),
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
