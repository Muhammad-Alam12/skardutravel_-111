import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/feedback/presentation/widgets/favorite_button.dart';

import '../../domain/entities/place.dart';
import '../controllers/place_detail_controller.dart';
import '../widgets/weather_summary.dart';

class PlaceDetailPage extends GetView<PlaceDetailController> {
  const PlaceDetailPage({super.key});

  void _addPost(BuildContext context) {
    final text = TextEditingController();
    final photo = Rxn<File>();
    Get.bottomSheet(
      Container(
        color: Theme.of(context).colorScheme.surface,
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('add_post'.tr, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(controller: text, maxLines: 4, decoration: const InputDecoration(hintText: 'Road condition, best spot, local food...')),
            const SizedBox(height: 8),
            Obx(() => OutlinedButton.icon(
                  onPressed: () async => photo.value = await controller.pickPhoto(),
                  icon: Icon(photo.value == null ? Icons.add_photo_alternate_outlined : Icons.check_circle),
                  label: Text(photo.value == null ? 'Add a photo (optional)' : 'Photo selected'),
                )),
            const SizedBox(height: 8),
            Obx(() => FilledButton(
                  onPressed: controller.posting.value
                      ? null
                      : () async {
                          if (await controller.addPost(text.text, photo.value)) Get.back();
                        },
                  child: Text('send'.tr),
                )),
          ]),
        ),
      ),
      isScrollControlled: true,
    );
  }

  static String _months(List<int> months) =>
      months.map((m) => DateFormat.MMM().format(DateTime(2026, m))).join(', ');

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Obx(() {
      final p = controller.place.value;
      if (p == null) {
        return Scaffold(
          appBar: AppBar(),
          body: controller.error.value != null ? ErrorView(message: controller.error.value!, onRetry: controller.load) : const LoadingView(),
        );
      }
      return Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: controller.directions,
          icon: const Icon(Icons.directions),
          label: Text('directions'.tr),
        ),
        body: CustomScrollView(slivers: [
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            actions: [FavoriteButton(itemType: 'place', itemId: p.id)],
            flexibleSpace: FlexibleSpaceBar(
              background: p.photos.length <= 1
                  ? AppNetworkImage(p.cover, radius: 0)
                  : PageView(children: p.photos.map((u) => AppNetworkImage(u, radius: 0)).toList()),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Text(p.name, style: t.headlineSmall),
                if (p.nameUr != null && p.nameUr!.isNotEmpty) Text(p.nameUr!, style: t.titleMedium),
                const SizedBox(height: 4),
                Text([p.category.replaceAll('_', ' '), if (p.distanceKm != null) Fmt.km(p.distanceKm)].join(' · '), style: t.bodyMedium),
                if (p.description != null) ...[const SizedBox(height: 12), Text(p.description!)],
                if (p.hasPracticalInfo) ...[const SizedBox(height: 12), _practicalCard(p)],
                const SizedBox(height: 12),
                _seasonCard(t),
                Obx(() => controller.weather.value == null ? const SizedBox.shrink() : WeatherSummary(controller.weather.value!)),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: Text('traveler_posts'.tr, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                  TextButton.icon(onPressed: () => _addPost(context), icon: const Icon(Icons.add_comment_outlined), label: Text('add_post'.tr)),
                ]),
                Obx(() => controller.posts.isEmpty
                    ? const Padding(padding: EdgeInsets.all(8), child: Text('No tips yet. Be the first to share one!'))
                    : Column(children: controller.posts.map((post) => _PostTile(post.body, post.photos, post.userName, post.createdAt)).toList())),
              ]),
            ),
          ),
        ]),
      );
    });
  }

  /// Address, entry fee and opening hours (filled in by whoever added the place).
  Widget _practicalCard(Place p) => Card(
        child: Column(children: [
          if (p.address?.isNotEmpty ?? false)
            ListTile(dense: true, leading: const Icon(Icons.location_on_outlined), title: Text('address'.tr), subtitle: Text(p.address!)),
          if (p.entryFee != null)
            ListTile(
              dense: true,
              leading: const Icon(Icons.confirmation_number_outlined),
              title: Text('entry_fee'.tr),
              subtitle: Text(p.entryFee! <= 0 ? 'free_entry'.tr : Fmt.pkr(p.entryFee!)),
            ),
          if (p.openingHours?.isNotEmpty ?? false)
            ListTile(dense: true, leading: const Icon(Icons.schedule), title: Text('opening_hours'.tr), subtitle: Text(p.openingHours!)),
        ]),
      );

  Widget _seasonCard(TextTheme t) => Obx(() {
        final s = controller.season.value;
        final Place? p = controller.place.value;
        final months = s?.bestMonths ?? p?.bestMonths ?? const <int>[];
        if (months.isEmpty && s?.note == null) return const SizedBox.shrink();
        final closed = s?.openNow == false && months.isNotEmpty;
        return Card(
          child: ListTile(
            leading: Icon(closed ? Icons.event_busy : Icons.event_available, color: closed ? Colors.red : Colors.green),
            title: Text('best_months'.tr),
            subtitle: Text([
              if (months.isNotEmpty) _months(months),
              if (s?.note != null) s!.note!,
              if (closed) 'Not the usual season right now',
            ].join('\n')),
          ),
        );
      });
}

class _PostTile extends StatelessWidget {
  const _PostTile(this.body, this.photos, this.author, this.createdAt);
  final String body;
  final List<String> photos;
  final String? author;
  final DateTime? createdAt;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text([author ?? 'Traveler', Fmt.date(createdAt)].join(' · '), style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(body),
            if (photos.isNotEmpty) ...[
              const SizedBox(height: 8),
              AppNetworkImage(photos.first, height: 160, width: double.infinity),
            ],
          ]),
        ),
      );
}
