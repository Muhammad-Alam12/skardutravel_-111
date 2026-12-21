import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/rental_filter.dart';
import '../controllers/rentals_controller.dart';
import '../widgets/rental_card.dart';

/// "Rent a car": cars, jeeps and 4x4s by the day, with or without a driver.
class RentalsPage extends GetView<RentalsController> {
  const RentalsPage({super.key});

  Future<void> _pickDates(BuildContext context) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final f = controller.filter.value;
    final r = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      initialDateRange: f.startDate != null && f.endDate != null ? DateTimeRange(start: f.startDate!, end: f.endDate!) : null,
    );
    if (r != null) controller.apply(f.copyWith(startDate: r.start, endDate: r.end));
  }

  void _moreFilters(BuildContext context) {
    final f = controller.filter.value;
    final city = TextEditingController(text: f.city ?? '');
    final seats = TextEditingController(text: f.seats?.toString() ?? '');
    final price = TextEditingController(text: f.maxPrice?.toStringAsFixed(0) ?? '');
    Get.bottomSheet(
      Container(
        color: Theme.of(context).colorScheme.surface,
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('filters'.tr, style: Theme.of(context).textTheme.titleMedium),
            TextField(controller: city, decoration: InputDecoration(labelText: 'city'.tr, hintText: 'Skardu, Gilgit, Hunza...')),
            TextField(controller: seats, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'min_seats'.tr)),
            TextField(controller: price, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: '${'max_price_day'.tr} (Rs)')),
            const SizedBox(height: 12),
            Row(children: [
              TextButton(
                onPressed: () {
                  Get.back();
                  controller.apply(const RentalFilter());
                },
                child: Text('clear'.tr),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () {
                  Get.back();
                  final s = int.tryParse(seats.text.trim());
                  final p = double.tryParse(price.text.trim());
                  controller.apply(controller.filter.value.copyWith(
                    city: city.text.trim(),
                    seats: s,
                    maxPrice: p,
                    clearSeats: s == null,
                    clearPrice: p == null,
                  ));
                },
                child: Text('apply'.tr),
              ),
            ]),
          ]),
        ),
      ),
      isScrollControlled: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('rent_a_car'.tr),
        actions: [IconButton(tooltip: 'filters'.tr, onPressed: () => _moreFilters(context), icon: const Icon(Icons.tune))],
      ),
      body: Column(children: [
        Obx(() {
          final f = controller.filter.value;
          return SizedBox(
            height: 52,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), children: [
              ActionChip(
                avatar: const Icon(Icons.date_range, size: 18),
                label: Text(f.startDate == null ? 'any_dates'.tr : '${Fmt.date(f.startDate)} → ${Fmt.date(f.endDate)}'),
                onPressed: () => _pickDates(context),
              ),
              if (f.startDate != null)
                IconButton(visualDensity: VisualDensity.compact, onPressed: () => controller.apply(f.copyWith(clearDates: true)), icon: const Icon(Icons.clear, size: 18)),
              const SizedBox(width: 6),
              ChoiceChip(label: Text('with_driver'.tr), selected: controller.driveMode == 'driver', onSelected: (v) => controller.setDrive(v ? 'driver' : null)),
              const SizedBox(width: 6),
              ChoiceChip(label: Text('self_drive'.tr), selected: controller.driveMode == 'self', onSelected: (v) => controller.setDrive(v ? 'self' : null)),
              const SizedBox(width: 6),
              ...RentalFilter.types.map((t) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(t),
                      selected: f.type == t,
                      onSelected: (v) => controller.apply(v ? f.copyWith(type: t) : f.copyWith(clearType: true)),
                    ),
                  )),
              PopupMenuButton<String>(
                tooltip: 'sort'.tr,
                icon: const Icon(Icons.sort),
                onSelected: (s) => controller.apply(f.copyWith(sort: s)),
                itemBuilder: (_) => [
                  CheckedPopupMenuItem(value: 'price', checked: f.sort == 'price', child: Text('cheapest_first'.tr)),
                  CheckedPopupMenuItem(value: 'seats', checked: f.sort == 'seats', child: Text('most_seats'.tr)),
                ],
              ),
            ]),
          );
        }),
        Expanded(
          child: Obx(() {
            if (controller.loading.value && controller.cars.isEmpty) return const LoadingView();
            if (controller.error.value != null && controller.cars.isEmpty) {
              return ErrorView(message: controller.error.value!, onRetry: controller.load);
            }
            if (controller.cars.isEmpty) return EmptyView(message: 'no_rentals'.tr, icon: Icons.car_rental);
            final days = controller.filter.value.days;
            return RefreshIndicator(
              onRefresh: () => ApiCache.forceNetwork(controller.load),
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: controller.cars.length,
                itemBuilder: (_, i) => RentalCard(controller.cars[i], days: days),
              ),
            );
          }),
        ),
      ]),
    );
  }
}
