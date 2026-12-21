import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/repositories/hotels_repository.dart';
import '../controllers/hotel_list_controller.dart';
import '../widgets/hotel_card.dart';

class HotelListPage extends GetView<HotelListController> {
  const HotelListPage({super.key});

  void _filters(BuildContext context) {
    final f = controller.filter.value;
    final min = TextEditingController(text: f.minPrice?.toStringAsFixed(0) ?? '');
    final max = TextEditingController(text: f.maxPrice?.toStringAsFixed(0) ?? '');
    final sort = (f.sort ?? 'rating').obs;
    final amenity = RxnString(f.amenity);
    final freeCancel = f.freeCancellation.obs;
    final guests = (f.guests ?? 2).obs;
    Get.bottomSheet(
      SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Obx(() => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text('Filters', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: TextField(controller: min, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Min Rs'))),
                  const SizedBox(width: 12),
                  Expanded(child: TextField(controller: max, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Max Rs'))),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  const Text('Guests'),
                  const Spacer(),
                  IconButton(onPressed: () => guests.value = (guests.value - 1).clamp(1, 20), icon: const Icon(Icons.remove)),
                  Text('${guests.value}'),
                  IconButton(onPressed: () => guests.value = (guests.value + 1).clamp(1, 20), icon: const Icon(Icons.add)),
                ]),
                const Text('Sort by'),
                Wrap(spacing: 8, children: [
                  for (final s in ['rating', 'price', 'distance'])
                    ChoiceChip(label: Text(s), selected: sort.value == s, onSelected: (_) => sort.value = s),
                ]),
                const SizedBox(height: 8),
                const Text('Amenity'),
                Wrap(spacing: 8, children: [
                  for (final a in HotelListController.amenities)
                    FilterChip(
                      label: Text(a.replaceAll('_', ' ')),
                      selected: amenity.value == a,
                      onSelected: (v) => amenity.value = v ? a : null,
                    ),
                ]),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Free cancellation only'),
                  value: freeCancel.value,
                  onChanged: (v) => freeCancel.value = v,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      controller.apply(HotelFilter(
                        q: f.q,
                        minPrice: double.tryParse(min.text),
                        maxPrice: double.tryParse(max.text),
                        sort: sort.value,
                        amenity: amenity.value,
                        freeCancellation: freeCancel.value,
                        guests: guests.value,
                        lat: f.lat,
                        lng: f.lng,
                      ));
                      Get.back();
                    },
                    child: const Text('Apply'),
                  ),
                ),
              ])),
        ),
      ),
      backgroundColor: Theme.of(context).colorScheme.surface,
      isScrollControlled: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('hotels'.tr),
        actions: [IconButton(onPressed: () => _filters(context), icon: const Icon(Icons.tune))],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            controller: TextEditingController(text: controller.filter.value.q ?? ''),
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Hotel name or city'),
            onSubmitted: controller.search,
          ),
        ),
        Expanded(
          child: Obx(() {
            if (controller.loading.value && controller.hotels.isEmpty) return const LoadingView();
            if (controller.error.value != null && controller.hotels.isEmpty) {
              return ErrorView(message: controller.error.value!, onRetry: controller.load);
            }
            if (controller.hotels.isEmpty) return const EmptyView(message: 'No hotels match your filters', icon: Icons.hotel_outlined);
            return RefreshIndicator(
              onRefresh: () => ApiCache.forceNetwork(controller.load),
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: controller.hotels.length + 1,
                itemBuilder: (_, i) {
                  if (i >= controller.hotels.length - 3) WidgetsBinding.instance.addPostFrameCallback((_) => controller.loadMore());
                  if (i == controller.hotels.length) {
                    return Obx(() => controller.loadingMore.value
                        ? const Padding(padding: EdgeInsets.all(16), child: LoadingView.spinner())
                        : const SizedBox(height: 24));
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: HotelCard(controller.hotels[i]),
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
