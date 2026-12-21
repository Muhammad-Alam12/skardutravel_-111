import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/badge_chips.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/feedback/presentation/widgets/favorite_button.dart';
import 'package:skardu_travel/features/feedback/presentation/widgets/reviews_section.dart';
import 'package:skardu_travel/features/offers/presentation/widgets/offer_widgets.dart';

import '../../domain/entities/hotel.dart';
import '../controllers/hotel_detail_controller.dart';

class HotelDetailPage extends GetView<HotelDetailController> {
  const HotelDetailPage({super.key});

  Future<void> _pickDates(BuildContext context) async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: controller.checkIn.value, end: controller.checkOut.value),
    );
    if (range != null) controller.setDates(range.start, range.end);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: Obx(() {
        final h = controller.hotel.value;
        if (h == null) {
          if (controller.error.value != null) {
            return Scaffold(appBar: AppBar(), body: ErrorView(message: controller.error.value!, onRetry: controller.load));
          }
          return const LoadingView();
        }
        return CustomScrollView(slivers: [
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            actions: [FavoriteButton(itemType: 'hotel', itemId: h.id)],
            flexibleSpace: FlexibleSpaceBar(
              background: h.photos.length <= 1
                  ? AppNetworkImage(h.cover, radius: 0)
                  : PageView(children: h.photos.map((p) => AppNetworkImage(p, radius: 0)).toList()),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(h.name, style: t.headlineSmall)),
                  OfferBadge(targetType: 'hotel', targetId: h.id),
                ]),
                const SizedBox(height: 4),
                Text([h.type, h.address ?? h.city ?? ''].where((s) => s.isNotEmpty).join(' · '), style: t.bodyMedium),
                const SizedBox(height: 8),
                Row(children: [
                  if (h.ratingCount > 0) RatingStars(rating: h.ratingAvg, count: h.ratingCount),
                  const Spacer(),
                  if (h.phone != null)
                    TextButton.icon(
                      onPressed: () => launchUrl(Uri(scheme: 'tel', path: h.phone)),
                      icon: const Icon(Icons.call),
                      label: const Text('Call'),
                    ),
                ]),
                BadgeChips(h.badges),
                if (h.hasFreeCancellation)
                  Text('Free cancellation up to ${h.freeCancellationHours} h before check-in',
                      style: t.bodySmall?.copyWith(color: Colors.green.shade700)),
                if (h.description != null) ...[const SizedBox(height: 12), Text(h.description!)],
                _HotelContact(h),
                Obx(() {
                  final list = controller.offers;
                  if (list.isEmpty) return const SizedBox.shrink();
                  return Column(
                    children: list
                        .map((o) => Card(
                              color: Colors.red.shade50,
                              child: ListTile(
                                leading: const Icon(Icons.local_offer, color: Colors.red),
                                title: Text(o.title),
                                subtitle: Text(o.description ?? 'offer_auto_applied'.tr),
                                trailing: OfferBadge.chip(o),
                              ),
                            ))
                        .toList(),
                  );
                }),
                if (h.hasExtraDetails) _HotelExtras(h),
                if (h.amenities.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(spacing: 6, runSpacing: 6, children: h.amenities.map((a) => Chip(label: Text(a.replaceAll('_', ' ')))).toList()),
                ],
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.date_range),
                    title: Text('${Fmt.date(controller.checkIn.value)} → ${Fmt.date(controller.checkOut.value)}'),
                    subtitle: Text('${controller.nights} night(s) · ${controller.guests.value} guest(s)'),
                    trailing: const Icon(Icons.edit_calendar),
                    onTap: () => _pickDates(context),
                  ),
                ),
                Row(children: [
                  const Text('Guests'),
                  IconButton(onPressed: () => controller.guests.value = (controller.guests.value - 1).clamp(1, 20), icon: const Icon(Icons.remove_circle_outline)),
                  Text('${controller.guests.value}'),
                  IconButton(onPressed: () => controller.guests.value = (controller.guests.value + 1).clamp(1, 20), icon: const Icon(Icons.add_circle_outline)),
                  if (controller.loading.value) const Padding(padding: EdgeInsets.only(left: 8), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))),
                ]),
                SectionHeaderPlain('Rooms', t),
                if (h.rooms.isEmpty) const Text('No room info yet (pull up to refresh when online).'),
                ...h.rooms.map((r) => _RoomTile(room: r, total: controller.estimate(r), onBook: () => controller.book(r))),
                const SizedBox(height: 16),
                ReviewsSection(targetType: 'hotel', targetId: h.id),
              ]),
            ),
          ),
        ]);
      }),
    );
  }
}

/// WhatsApp, email and website buttons (shown only when the host filled them in).
class _HotelContact extends StatelessWidget {
  const _HotelContact(this.h);
  final Hotel h;

  @override
  Widget build(BuildContext context) {
    final wa = h.whatsappUrl;
    if (wa == null && h.email == null && h.website == null) return const SizedBox.shrink();
    final site = h.website;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(spacing: 8, runSpacing: 4, children: [
        if (wa != null)
          FilledButton.tonalIcon(
            onPressed: () => launchUrl(Uri.parse(wa), mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.chat),
            label: const Text('WhatsApp'),
          ),
        if (h.email != null)
          OutlinedButton.icon(
            onPressed: () => launchUrl(Uri(scheme: 'mailto', path: h.email)),
            icon: const Icon(Icons.email_outlined),
            label: Text('email'.tr),
          ),
        if (site != null)
          OutlinedButton.icon(
            onPressed: () => launchUrl(Uri.parse(site.startsWith('http') ? site : 'https://$site'), mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.language),
            label: Text('website'.tr),
          ),
      ]),
    );
  }
}

/// Check-in/out times, house policies, meal plans and extra services.
class _HotelExtras extends StatelessWidget {
  const _HotelExtras(this.h);
  final Hotel h;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget options(String title, List<PricedOption> list) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),
          Text(title, style: t.titleSmall),
          ...list.map((o) => Row(children: [
                const Icon(Icons.check, size: 16),
                const SizedBox(width: 6),
                Expanded(child: Text(o.name)),
                Text(o.price > 0 ? Fmt.pkr(o.price) : 'free'.tr, style: const TextStyle(fontWeight: FontWeight.w600)),
              ])),
        ]);
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (h.checkInTime != null || h.checkOutTime != null)
            Row(children: [
              const Icon(Icons.schedule, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text([
                  if (h.checkInTime != null) '${'check_in_time'.tr}: ${h.checkInTime}',
                  if (h.checkOutTime != null) '${'check_out_time'.tr}: ${h.checkOutTime}',
                ].join('   ')),
              ),
            ]),
          if (h.mealPlans.isNotEmpty) options('meal_plans'.tr, h.mealPlans),
          if (h.extraServices.isNotEmpty) options('extra_services'.tr, h.extraServices),
          if (h.policies?.isNotEmpty ?? false) ...[
            const SizedBox(height: 8),
            Text('policies'.tr, style: t.titleSmall),
            Text(h.policies!),
          ],
          if (h.extras.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 6), child: Text('extras_at_booking'.tr, style: t.bodySmall)),
        ]),
      ),
    );
  }
}

class SectionHeaderPlain extends StatelessWidget {
  const SectionHeaderPlain(this.title, this.t, {super.key});
  final String title;
  final TextTheme t;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 8),
        child: Text(title, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      );
}

class _RoomTile extends StatelessWidget {
  const _RoomTile({required this.room, required this.total, required this.onBook});
  final Room room;
  final double total;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          AppNetworkImage(room.photos.isEmpty ? null : room.photos.first, width: 72, height: 72),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(room.name, style: t.titleSmall),
              Text('Sleeps ${room.capacity} · ${Fmt.pkr(room.pricePerNight)}/night', style: t.bodySmall),
              Text('Total ${Fmt.pkr(total)}', style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              if (room.scarcityLabel != null)
                Text(room.scarcityLabel!, style: t.bodySmall?.copyWith(color: Colors.red.shade700, fontWeight: FontWeight.w700)),
            ]),
          ),
          FilledButton(onPressed: room.soldOut ? null : onBook, child: Text(room.soldOut ? 'Full' : 'Book')),
        ]),
      ),
    );
  }
}
