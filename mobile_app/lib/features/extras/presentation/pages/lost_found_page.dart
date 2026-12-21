import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/info_controllers.dart';

class LostFoundPage extends GetView<LostFoundController> {
  const LostFoundPage({super.key});

  void _add(BuildContext context) {
    final kind = 'lost'.obs;
    final title = TextEditingController();
    final desc = TextEditingController();
    final place = TextEditingController();
    final contact = TextEditingController();
    final photo = Rxn<File>();
    Get.bottomSheet(
      Container(
        color: Theme.of(context).colorScheme.surface,
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Obx(() => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  SegmentedButton<String>(
                    segments: const [ButtonSegment(value: 'lost', label: Text('I lost')), ButtonSegment(value: 'found', label: Text('I found'))],
                    selected: {kind.value},
                    onSelectionChanged: (s) => kind.value = s.first,
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: title, decoration: const InputDecoration(labelText: 'What? (e.g. black backpack)')),
                  const SizedBox(height: 8),
                  TextField(controller: desc, maxLines: 2, decoration: const InputDecoration(labelText: 'Details')),
                  const SizedBox(height: 8),
                  TextField(controller: place, decoration: const InputDecoration(labelText: 'Where?')),
                  const SizedBox(height: 8),
                  TextField(controller: contact, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Contact phone')),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async => photo.value = await controller.pickPhoto(),
                    icon: Icon(photo.value == null ? Icons.add_photo_alternate_outlined : Icons.check_circle),
                    label: Text(photo.value == null ? 'Add photo' : 'Photo selected'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: controller.saving.value
                        ? null
                        : () async {
                            if (title.text.trim().isEmpty) return;
                            final ok = await controller.add({
                              'kind': kind.value,
                              'title': title.text.trim(),
                              'description': desc.text.trim(),
                              'place_name': place.text.trim(),
                              'contact': contact.text.trim(),
                            }, photo.value);
                            if (ok) Get.back();
                          },
                    child: const Text('Post'),
                  ),
                ])),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('lost_found'.tr)),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _add(context), icon: const Icon(Icons.add), label: const Text('Post')),
      body: Obx(() {
        if (controller.loading.value && controller.items.isEmpty) return const LoadingView();
        if (controller.error.value != null && controller.items.isEmpty) {
          return ErrorView(message: controller.error.value!, onRetry: controller.load);
        }
        if (controller.items.isEmpty) return const EmptyView(message: 'Nothing reported. Lost something? Post it here.', icon: Icons.search_off);
        return RefreshIndicator(
          onRefresh: () => ApiCache.forceNetwork(controller.load),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
            itemCount: controller.items.length,
            itemBuilder: (_, i) {
              final it = controller.items[i];
              return Card(
                child: ListTile(
                  leading: it.photos.isEmpty
                      ? CircleAvatar(child: Icon(it.kind == 'lost' ? Icons.help_outline : Icons.inventory_2_outlined))
                      : AppNetworkImage(it.photos.first, width: 56, height: 56),
                  title: Text('${it.kind.toUpperCase()}: ${it.title}'),
                  subtitle: Text([
                    if (it.placeName != null && it.placeName!.isNotEmpty) it.placeName!,
                    if (it.description != null && it.description!.isNotEmpty) it.description!,
                    Fmt.date(it.createdAt),
                    if (it.resolved) 'Resolved',
                  ].join(' · ')),
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'call' && it.contact != null) launchUrl(Uri(scheme: 'tel', path: it.contact));
                      if (v == 'resolve') controller.resolve(it);
                    },
                    itemBuilder: (_) => [
                      if (it.contact != null && it.contact!.isNotEmpty) const PopupMenuItem(value: 'call', child: Text('Call')),
                      if (!it.resolved) const PopupMenuItem(value: 'resolve', child: Text('Mark resolved')),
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
