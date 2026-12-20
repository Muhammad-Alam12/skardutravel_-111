import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/badge_chips.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/feedback/presentation/widgets/favorite_button.dart';
import 'package:skardu_travel/features/feedback/presentation/widgets/reviews_section.dart';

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
                Text(h.name, style: t.headlineSmall),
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
