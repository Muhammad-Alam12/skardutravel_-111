import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/widgets/simple_markdown.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/info_controllers.dart';

class GuidesPage extends GetView<GuidesController> {
  const GuidesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('guides'.tr)),
      body: Obx(() {
        if (controller.loading.value && controller.items.isEmpty) return const LoadingView();
        if (controller.error.value != null && controller.items.isEmpty) {
          return ErrorView(message: controller.error.value!, onRetry: controller.load);
        }
        if (controller.items.isEmpty) return const EmptyView(message: 'No guides yet', icon: Icons.menu_book_outlined);
        final list = controller.visible;
        return Column(children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(children: [
              for (final c in controller.categories)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(c.replaceAll('_', ' ')),
                    selected: controller.category.value == c,
                    onSelected: (v) => controller.category.value = v ? c : null,
                  ),
                ),
            ]),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ApiCache.forceNetwork(controller.load),
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final g = list[i];
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.article_outlined),
                      title: Text(g.title),
                      subtitle: Text(g.category.replaceAll('_', ' ')),
                      onTap: () => Get.toNamed(Routes.guideDetail, arguments: g),
                    ),
                  );
                },
              ),
            ),
          ),
        ]);
      }),
    );
  }
}

class GuideDetailPage extends GetView<GuideDetailController> {
  const GuideDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final g = controller.guide.value;
      return Scaffold(
        appBar: AppBar(title: Text(g?.title ?? 'guides'.tr)),
        body: g == null
            ? (controller.error.value != null
                ? ErrorView(message: controller.error.value!, onRetry: controller.load)
                : const LoadingView())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: g.body.isEmpty ? const Text('Loading...') : SimpleMarkdown(g.body),
              ),
      );
    });
  }
}
