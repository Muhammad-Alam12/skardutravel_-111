import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/partner_bookings_controller.dart';

class PartnerBookingsPage extends GetView<PartnerBookingsController> {
  const PartnerBookingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('incoming_bookings'.tr),
        actions: [IconButton(onPressed: () => Get.toNamed(Routes.scanCheckIn), icon: const Icon(Icons.qr_code_scanner))],
      ),
      body: Column(children: [
        Obx(() => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: PartnerBookingsController.filters
                    .map((f) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(f.replaceAll('_', ' ')),
                            selected: controller.filter.value == f,
                            onSelected: (_) => controller.filter.value = f,
                          ),
                        ))
                    .toList(),
              ),
            )),
        Expanded(
          child: Obx(() {
            if (controller.loading.value && controller.bookings.isEmpty) return const LoadingView();
            if (controller.error.value != null && controller.bookings.isEmpty) {
              return ErrorView(message: controller.error.value!, onRetry: controller.load);
            }
            final list = controller.visible;
            if (list.isEmpty) return const EmptyView(message: 'No bookings here', icon: Icons.inbox_outlined);
            return RefreshIndicator(
              onRefresh: () => ApiCache.forceNetwork(controller.load),
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: list.length,
                itemBuilder: (_, i) => _BookingCard(list[i], controller),
              ),
            );
          }),
        ),
      ]),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard(this.b, this.c);
  final Booking b;
  final PartnerBookingsController c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Obx(() {
          final busy = c.busyId.value == b.id;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(b.title.isEmpty ? b.code : b.title, style: t.titleSmall)),
              StatusChip(b.status),
            ]),
            const SizedBox(height: 4),
            Text([
              b.code,
              if (b.guestName != null) b.guestName!,
              if (b.checkIn != null) '${Fmt.date(b.checkIn)} → ${Fmt.date(b.checkOut)}',
              if (b.startDate != null) Fmt.date(b.startDate),
              '${b.guests} guest(s)',
              Fmt.pkr(b.payable),
              '${b.paymentMethod.replaceAll('_', ' ')} (${b.paymentStatus})',
            ].join(' · '), style: t.bodySmall),
            const SizedBox(height: 8),
            if (busy) const LinearProgressIndicator(),
            Wrap(spacing: 6, runSpacing: 6, children: [
              if (b.status == 'pending') ...[
                FilledButton(onPressed: busy ? null : () => c.confirm(b), child: const Text('Confirm')),
                OutlinedButton(onPressed: busy ? null : () => c.reject(b), child: const Text('Reject')),
              ],
              if (b.status == 'confirmed' || b.status == 'checked_in')
                FilledButton.tonal(onPressed: busy ? null : () => c.complete(b), child: const Text('Complete')),
              if (b.paymentStatus != 'paid' && b.status != 'cancelled' && b.status != 'rejected')
                OutlinedButton(onPressed: busy ? null : () => c.markPaid(b), child: const Text('Mark paid')),
              if (b.paymentProofUrl != null)
                TextButton(onPressed: () => launchUrl(Uri.parse(ApiConfig.resolveUrl(b.paymentProofUrl!))), child: const Text('Proof')),
              IconButton(onPressed: () => Get.toNamed(Routes.chat, arguments: b), icon: const Icon(Icons.chat_bubble_outline)),
              if (b.guestPhone != null)
                IconButton(onPressed: () => launchUrl(Uri(scheme: 'tel', path: b.guestPhone)), icon: const Icon(Icons.call)),
            ]),
          ]);
        }),
      ),
    );
  }
}
