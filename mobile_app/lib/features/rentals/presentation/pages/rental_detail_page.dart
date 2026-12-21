import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/badge_chips.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/offers/presentation/widgets/offer_widgets.dart';

import '../controllers/rental_detail_controller.dart';

class RentalDetailPage extends GetView<RentalDetailController> {
  const RentalDetailPage({super.key});

  Future<void> _pickDates(BuildContext context) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final s = controller.start.value.isBefore(today) ? today : controller.start.value;
    final r = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: s, end: controller.end.value.isBefore(s) ? s : controller.end.value),
    );
    if (r != null) controller.setDates(r.start, r.end);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Obx(() {
      final c = controller.car.value;
      if (c == null) {
        return Scaffold(
          appBar: AppBar(),
          body: controller.error.value != null ? ErrorView(message: controller.error.value!, onRetry: controller.load) : const LoadingView(),
        );
      }
      final offer = c.bestOffer;
      return Scaffold(
        appBar: AppBar(title: Text(c.makeModel)),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          SizedBox(
            height: 210,
            child: c.photos.length <= 1
                ? AppNetworkImage(c.cover, height: 210, width: double.infinity)
                : PageView(children: c.photos.map((p) => AppNetworkImage(p, height: 210)).toList()),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: Text(c.makeModel, style: t.headlineSmall)),
            OfferBadge(offers: c.offers),
          ]),
          Text([c.type, '${c.seats} seats', if (c.city != null) c.city!].join(' · ')),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            Chip(avatar: const Icon(Icons.person_pin, size: 18), label: Text(c.driveLabel)),
            if (c.fuelIncluded) Chip(avatar: const Icon(Icons.local_gas_station, size: 18), label: Text('fuel_included'.tr)),
            ...c.features.map((f) => Chip(label: Text(f.replaceAll('_', ' ')))),
          ]),
          if (c.description != null && c.description!.isNotEmpty) ...[const SizedBox(height: 8), Text(c.description!)],
          if (c.ownerName != null) ...[
            const SizedBox(height: 12),
            ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.badge_outlined), title: Text(c.ownerName!), subtitle: Text('owner'.tr)),
            BadgeChips(c.ownerBadges),
          ],
          if (offer != null)
            Card(
              color: Colors.red.shade50,
              child: ListTile(
                leading: const Icon(Icons.local_offer, color: Colors.red),
                title: Text(offer.title),
                subtitle: Text(offer.description ?? 'offer_auto_applied'.tr),
              ),
            ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.date_range),
              title: Text('${Fmt.date(controller.start.value)} → ${Fmt.date(controller.end.value)}'),
              subtitle: Text('${controller.days} ${'days'.tr} × ${Fmt.pkr(c.dailyRate)}'),
              trailing: controller.loading.value
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.edit_calendar),
              onTap: () => _pickDates(context),
            ),
          ),
          if (!controller.available)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('not_available_dates'.tr, style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w700)),
            ),
        ]),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(Fmt.pkr(controller.total), style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                Text('${controller.days} ${'days'.tr}', style: t.bodySmall),
              ]),
              const Spacer(),
              FilledButton(onPressed: controller.available ? controller.book : null, child: Text('book_now'.tr)),
            ]),
          ),
        ),
      );
    });
  }
}
