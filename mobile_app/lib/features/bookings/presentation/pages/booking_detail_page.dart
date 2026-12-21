import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/feedback/presentation/widgets/review_dialog.dart';

import '../controllers/booking_detail_controller.dart';
import '../widgets/problem_report_section.dart';

class BookingDetailPage extends GetView<BookingDetailController> {
  const BookingDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Booking')),
      body: Obx(() {
        final b = controller.booking.value;
        if (b == null) {
          return controller.error.value != null ? ErrorView(message: controller.error.value!) : const LoadingView();
        }
        return RefreshIndicator(
          onRefresh: () => ApiCache.forceNetwork(controller.refreshBooking),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Text(b.title, style: t.titleLarge),
            const SizedBox(height: 8),
            Row(children: [StatusChip(b.status), const SizedBox(width: 8), StatusChip(b.paymentStatus)]),
            const SizedBox(height: 16),
            if (!b.queued && b.code.isNotEmpty)
              Center(
                child: Column(children: [
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(8),
                    child: QrImageView(data: b.code, size: 200, backgroundColor: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(b.code, style: t.titleMedium?.copyWith(letterSpacing: 2, fontWeight: FontWeight.w700)),
                  Text('Show this code at check-in', style: t.bodySmall),
                ]),
              ),
            if (b.queued)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.cloud_upload_outlined),
                  title: Text('Waiting for signal'),
                  subtitle: Text('This booking is saved on your phone and will be sent automatically when you are online.'),
                ),
              ),
            const SizedBox(height: 16),
            _info('Type', b.type),
            if (b.checkIn != null) _info('Check-in', Fmt.date(b.checkIn)),
            if (b.checkOut != null) _info('Check-out', Fmt.date(b.checkOut)),
            if (b.startDate != null) _info(b.endDate != null ? 'From' : 'Date', Fmt.date(b.startDate)),
            if (b.endDate != null) _info('To', Fmt.date(b.endDate)),
            if (b.extras.isNotEmpty) _info('extras'.tr, b.extras.map((e) => '${e.name} (${Fmt.pkr(e.price)})').join(', ')),
            _info('Guests', '${b.guests}'),
            if (b.amount > 0) _info('Amount', Fmt.pkr(b.amount)),
            if (b.discount > 0) _info('Discount', Fmt.pkr(b.discount)),
            _info('Payment', b.paymentMethod.replaceAll('_', ' ')),
            if (b.partnerName != null) _info('Partner', b.partnerName!),
            if (b.partnerPhone != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.call),
                title: Text(b.partnerPhone!),
                subtitle: const Text('Call the partner'),
                onTap: () => launchUrl(Uri(scheme: 'tel', path: b.partnerPhone)),
              ),
            const SizedBox(height: 16),
            if (b.needsPaymentProof)
              FilledButton.tonalIcon(
                onPressed: controller.busy.value ? null : controller.uploadProof,
                icon: const Icon(Icons.receipt_long),
                label: const Text('Upload payment screenshot'),
              ),
            if (b.paymentProofUrl != null)
              const ListTile(leading: Icon(Icons.check, color: Colors.green), title: Text('Payment proof uploaded')),
            if (!b.queued)
              OutlinedButton.icon(
                onPressed: () => Get.toNamed(Routes.chat, arguments: b),
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('Chat with partner'),
              ),
            if (!b.queued)
              OutlinedButton.icon(
                onPressed: () => Get.toNamed(Routes.tripShare, arguments: b.id),
                icon: const Icon(Icons.share_location),
                label: const Text('Share live trip with family'),
              ),
            if (b.status == 'completed')
              OutlinedButton.icon(
                onPressed: () => ReviewDialog.show(b.id),
                icon: const Icon(Icons.star_outline),
                label: const Text('Write a review'),
              ),
            if (!b.queued) ...[
              const SizedBox(height: 8),
              ProblemReportsSection(controller: controller),
            ],
            if (b.canCancel)
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                onPressed: controller.busy.value
                    ? null
                    : () => Get.defaultDialog(
                          title: 'Cancel booking?',
                          middleText: 'Free cancellation rules of the partner apply.',
                          textCancel: 'Keep',
                          textConfirm: 'Cancel booking',
                          onConfirm: () {
                            Get.back();
                            controller.cancel();
                          },
                        ),
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Cancel booking'),
              ),
          ]),
        );
      }),
    );
  }

  Widget _info(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [SizedBox(width: 110, child: Text(k)), Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600)))]),
      );
}
