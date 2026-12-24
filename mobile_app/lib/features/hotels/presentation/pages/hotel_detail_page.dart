import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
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

  static const amenityIcons = <String, IconData>{
    'heater': Icons.hvac,
    'hot_water': Icons.shower_outlined,
    'wifi': Icons.wifi,
    'parking': Icons.local_parking,
    'restaurant': Icons.restaurant,
    'backup_power': Icons.bolt_outlined,
    'bonfire': Icons.local_fire_department_outlined,
    'home_food': Icons.soup_kitchen_outlined,
    'breakfast': Icons.free_breakfast_outlined,
    'laundry': Icons.local_laundry_service_outlined,
    'room_service': Icons.room_service_outlined,
  };

  static String ratingWord(double r) => r >= 4.5
      ? 'rating_excellent'.tr
      : r >= 4
          ? 'rating_very_good'.tr
          : r >= 3
              ? 'rating_good'.tr
              : 'rating_ok'.tr;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final sheet = Theme.of(context).cardTheme.color ?? scheme.surface;
    return Scaffold(
      backgroundColor: sheet,
      bottomNavigationBar: Obx(() {
        final h = controller.hotel.value;
        if (h == null || h.rooms.isEmpty) return const SizedBox.shrink();
        final room = controller.selectedRoom;
        return _BookBar(
          dates: '${DateFormat('d MMM').format(controller.checkIn.value)} - ${DateFormat('d MMM').format(controller.checkOut.value)}',
          details: '${controller.nights} ${'nights'.tr}, ${controller.guests.value} ${'guests'.tr}',
          onDates: () => _pickDates(context),
          onBook: room == null ? null : () => controller.book(room),
        );
      }),
      body: Obx(() {
        final h = controller.hotel.value;
        if (h == null) {
          if (controller.error.value != null) {
            return Scaffold(appBar: AppBar(), body: ErrorView(message: controller.error.value!, onRetry: controller.load));
          }
          return const LoadingView(hero: true);
        }
        return CustomScrollView(slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            centerTitle: true,
            foregroundColor: Colors.white,
            backgroundColor: AppColors.primaryDark,
            title: Text('app_name'.tr, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            actions: [
              IconButton(
                tooltip: 'share'.tr,
                icon: const Icon(Icons.share_outlined),
                onPressed: () => SharePlus.instance.share(ShareParams(
                    text: '${h.name}, ${h.address ?? h.city ?? ''} - Skardu Travel')),
              ),
              Theme(
                data: Theme.of(context).copyWith(iconTheme: const IconThemeData(color: Colors.white)),
                child: FavoriteButton(itemType: 'hotel', itemId: h.id),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(background: _PhotoCarousel(h.photos)),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(22),
              child: Container(
                height: 22,
                decoration: BoxDecoration(color: sheet, borderRadius: AppRadius.sheet),
                alignment: Alignment.topCenter,
                padding: const EdgeInsets.only(top: 8),
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(color: scheme.outlineVariant, borderRadius: BorderRadius.circular(2)),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(h.name, style: t.headlineSmall),
                      const SizedBox(height: 6),
                      if (h.ratingCount > 0)
                        Row(children: [
                          const Icon(Icons.star_rounded, size: 18, color: Colors.amber),
                          const SizedBox(width: 2),
                          Text(h.ratingAvg.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('  ${ratingWord(h.ratingAvg)} • ${h.ratingCount} ${'reviews'.tr}', style: t.bodyMedium),
                        ])
                      else
                        Text('new_listing'.tr, style: t.bodyMedium),
                      const SizedBox(height: 4),
                      Row(children: [
                        Icon(Icons.location_on_outlined, size: 18, color: scheme.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(h.address ?? h.city ?? h.type,
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodyMedium),
                        ),
                      ]),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  Column(children: [
                    OfferBadge(targetType: 'hotel', targetId: h.id),
                    const SizedBox(height: 4),
                    Material(
                      color: AppDecor.tileTint(context),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        onTap: () => launchUrl(Uri.parse('https://maps.google.com/?q=${h.lat},${h.lng}'),
                            mode: LaunchMode.externalApplication),
                        child: const SizedBox(width: 48, height: 48, child: Icon(Icons.map_outlined, color: Colors.redAccent)),
                      ),
                    ),
                  ]),
                ]),
                if (h.amenities.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 76,
                    child: ListView(scrollDirection: Axis.horizontal, children: [
                      for (final a in h.amenities)
                        SizedBox(
                          width: 72,
                          child: Column(children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppDecor.tileTint(context),
                                borderRadius: BorderRadius.circular(AppRadius.sm),
                              ),
                              child: Icon(amenityIcons[a] ?? Icons.check_circle_outline, color: scheme.onSurface),
                            ),
                            const SizedBox(height: 6),
                            Text(a.replaceAll('_', ' ').capitalizeFirst!,
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall),
                          ]),
                        ),
                    ]),
                  ),
                ],
                BadgeChips(h.badges),
                if (h.hasFreeCancellation)
                  Text('Free cancellation up to ${h.freeCancellationHours} h before check-in',
                      style: t.bodySmall?.copyWith(color: AppColors.success)),
                Obx(() {
                  final list = controller.offers;
                  if (list.isEmpty) return const SizedBox.shrink();
                  return Column(
                    children: list
                        .map((o) => Card(
                              color: AppColors.dangerSoft,
                              child: ListTile(
                                leading: const Icon(Icons.local_offer, color: AppColors.danger),
                                title: Text(o.title),
                                subtitle: Text(o.description ?? 'offer_auto_applied'.tr),
                                trailing: OfferBadge.chip(o),
                              ),
                            ))
                        .toList(),
                  );
                }),
                SectionHeaderPlain('available_rooms'.tr, t),
                Row(children: [
                  Text('guests'.tr.capitalizeFirst!, style: t.bodyMedium),
                  IconButton(
                      onPressed: () => controller.guests.value = (controller.guests.value - 1).clamp(1, 20),
                      icon: const Icon(Icons.remove_circle_outline)),
                  Text('${controller.guests.value}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  IconButton(
                      onPressed: () => controller.guests.value = (controller.guests.value + 1).clamp(1, 20),
                      icon: const Icon(Icons.add_circle_outline)),
                  if (controller.loading.value)
                    const Padding(
                        padding: EdgeInsets.only(left: 8),
                        child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))),
                ]),
                if (h.rooms.isEmpty) Text('no_rooms_yet'.tr),
                ...h.rooms.map((r) => _RoomTile(
                      room: r,
                      total: controller.estimate(r),
                      selected: controller.selectedRoom?.id == r.id,
                      onSelect: () => controller.selectRoom(r),
                    )),
                if (h.description != null) ...[
                  SectionHeaderPlain('about'.tr, t),
                  Text(h.description!),
                ],
                if (h.phone != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: OutlinedButton.icon(
                      onPressed: () => launchUrl(Uri(scheme: 'tel', path: h.phone)),
                      icon: const Icon(Icons.call),
                      label: Text('call'.tr),
                    ),
                  ),
                _HotelContact(h),
                if (h.hasExtraDetails) _HotelExtras(h),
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

/// Full-width photos you can swipe, with a "1 / 4" counter.
class _PhotoCarousel extends StatefulWidget {
  const _PhotoCarousel(this.photos);
  final List<String> photos;

  @override
  State<_PhotoCarousel> createState() => _PhotoCarouselState();
}

class _PhotoCarouselState extends State<_PhotoCarousel> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    return Stack(fit: StackFit.expand, children: [
      if (photos.length <= 1)
        AppNetworkImage(photos.isEmpty ? null : photos.first, radius: 0)
      else
        PageView.builder(
          itemCount: photos.length,
          onPageChanged: (i) => setState(() => _i = i),
          itemBuilder: (_, i) => AppNetworkImage(photos[i], radius: 0),
        ),
      const IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x88000000), Colors.transparent],
              stops: [0, 0.4],
            ),
          ),
        ),
      ),
      if (photos.length > 1)
        Positioned(
          right: 14,
          bottom: 34,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(10)),
            child: Text('${_i + 1} / ${photos.length}', style: const TextStyle(color: Colors.white, fontSize: 12)),
          ),
        ),
    ]);
  }
}

/// Sticky bottom bar: dates and nights on the left, "Book now" on the right.
class _BookBar extends StatelessWidget {
  const _BookBar({required this.dates, required this.details, required this.onDates, required this.onBook});
  final String dates;
  final String details;
  final VoidCallback onDates;
  final VoidCallback? onBook;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 12, offset: Offset(0, -2))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(children: [
            Expanded(
              child: InkWell(
                key: const Key('pick_dates'),
                onTap: onDates,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(dates, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  Text(details, style: t.bodySmall),
                ]),
              ),
            ),
            FilledButton(
              onPressed: onBook,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text('book_now'.tr),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, size: 20),
              ]),
            ),
          ]),
        ),
      ),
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
  const _RoomTile({required this.room, required this.total, required this.selected, required this.onSelect});
  final Room room;
  final double total;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: selected ? scheme.primary : scheme.outlineVariant, width: selected ? 1.6 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(width: 92, child: AppNetworkImage(room.photos.isEmpty ? null : room.photos.first, radius: 0)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Text(room.name, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
                  Text.rich(TextSpan(children: [
                    TextSpan(text: Fmt.pkr(room.pricePerNight), style: const TextStyle(fontWeight: FontWeight.w700)),
                    TextSpan(text: ' / ${'night'.tr}', style: t.bodySmall),
                  ])),
                ]),
                const SizedBox(height: 4),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${'max_guests'.tr} ${room.capacity}', style: t.bodySmall),
                      Text('${'total'.tr} ${Fmt.pkr(total)}', style: t.bodySmall),
                      if (room.scarcityLabel != null)
                        Text(room.scarcityLabel!,
                            style: t.bodySmall?.copyWith(color: AppColors.danger, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(72, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      backgroundColor: selected ? AppColors.success : null,
                    ),
                    onPressed: room.soldOut ? null : onSelect,
                    child: Text(room.soldOut ? 'full'.tr : (selected ? 'selected'.tr : 'select'.tr)),
                  ),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
