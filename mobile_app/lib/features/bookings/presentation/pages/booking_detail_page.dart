import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/core/widgets/ui_kit.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/feedback/presentation/widgets/review_dialog.dart';

import '../controllers/booking_detail_controller.dart';
import '../widgets/problem_report_section.dart';

class BookingDetailPage extends GetView<BookingDetailController> {
  const BookingDetailPage({super.key});

  static String _range(DateTime? a, DateTime? b) {
    if (a == null) return '';
    if (b == null) return DateFormat('d MMM yyyy').format(a);
    final nights = b.difference(a).inDays;
    return '${DateFormat('d MMM').format(a)} - ${DateFormat('d MMM yyyy').format(b)}'
        '${nights > 0 ? ' ($nights ${nights == 1 ? 'night'.tr : 'nights'.tr})' : ''}';
  }

  static IconData _typeIcon(String type) => switch (type) {
        'hotel' => Icons.apartment,
        'tour' => Icons.hiking,
        'rental' => Icons.directions_car_filled_outlined,
        'ride' || 'route' => Icons.local_taxi_outlined,
        _ => Icons.confirmation_number_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: Obx(() {
        final b = controller.booking.value;
        if (b == null) {
          return Scaffold(
            appBar: AppBar(title: Text('ticket_details'.tr)),
            body: controller.error.value != null ? ErrorView(message: controller.error.value!) : const LoadingView(hero: true),
          );
        }
        final ok = const ['confirmed', 'checked_in', 'completed'].contains(b.status);
        final headline = b.queued
            ? 'waiting_for_signal'.tr
            : ok
                ? 'booking_confirmed'.tr
                : const ['pending', 'cancelled', 'rejected'].contains(b.status)
                    ? 'booking_${b.status}'.tr
                    : b.status.replaceAll('_', ' ').capitalizeFirst!;
        final guest = b.guestName ??
            (Get.isRegistered<SessionController>() ? Get.find<SessionController>().user.value?.fullName : null);
        return RefreshIndicator(
          onRefresh: () => ApiCache.forceNetwork(controller.refreshBooking),
          child: Stack(children: [
            Container(height: top + 230, decoration: const BoxDecoration(gradient: AppColors.headerGradient)),
            ListView(padding: EdgeInsets.fromLTRB(16, top + 4, 16, 32), children: [
              Row(children: [
                IconButton(
                  tooltip: 'back'.tr,
                  onPressed: Get.back,
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                const Icon(Icons.landscape_rounded, color: Colors.white),
                const SizedBox(width: 6),
                Text('app_name'.tr, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                const Spacer(),
                if (!b.queued && b.code.isNotEmpty)
                  IconButton(
                    tooltip: 'share'.tr,
                    onPressed: () => SharePlus.instance.share(ShareParams(
                        text: '${b.title}\n${_range(b.checkIn ?? b.startDate, b.checkOut ?? b.endDate)}\n${'booking_id'.tr}: ${b.code}')),
                    icon: const Icon(Icons.share_outlined, color: Colors.white),
                  ),
              ]),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 14),
                child: Text('ticket_details'.tr,
                    style: t.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
              ),
              _Ticket(
                top: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(ok ? Icons.check_circle : Icons.schedule, color: ok ? Colors.black87 : AppColors.warning),
                    const SizedBox(width: 8),
                    Expanded(child: Text(headline, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
                  ]),
                  const Divider(height: 24),
                  Row(children: [
                    Icon(_typeIcon(b.type), color: Colors.black54),
                    const SizedBox(width: 8),
                    Expanded(child: Text(b.title, style: t.titleLarge)),
                  ]),
                  const SizedBox(height: 8),
                  if (b.partnerName != null) _line(Icons.storefront_outlined, b.partnerName!),
                  if ((b.checkIn ?? b.startDate) != null)
                    _line(Icons.calendar_today_outlined, _range(b.checkIn ?? b.startDate, b.checkOut ?? b.endDate)),
                  _line(Icons.people_outline, '${b.guests} ${b.guests == 1 ? 'guest'.tr : 'guests'.tr}'),
                  const SizedBox(height: 10),
                  if (!b.queued && b.code.isNotEmpty)
                    Center(
                      child: Stack(clipBehavior: Clip.none, children: [
                        Container(
                          color: Colors.white,
                          padding: const EdgeInsets.all(6),
                          child: QrImageView(data: b.code, size: 180, backgroundColor: Colors.white),
                        ),
                        Positioned(
                          right: -64,
                          bottom: 6,
                          child: StatusPill(
                            b.paymentStatus == 'paid' ? 'paid'.tr.toUpperCase() : b.paymentStatus.replaceAll('_', ' '),
                            color: AppColors.status(b.paymentStatus),
                            dense: true,
                          ),
                        ),
                      ]),
                    )
                  else
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.cloud_upload_outlined),
                      title: Text('waiting_for_signal'.tr),
                      subtitle: Text('queued_booking_note'.tr),
                    ),
                  if (!b.queued)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Center(
                        child: Text('ticket_valid_offline'.tr, style: t.bodySmall, textAlign: TextAlign.center),
                      ),
                    ),
                ]),
                bottom: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('booking_id'.tr, style: t.bodySmall),
                      SelectableText(b.code.isEmpty ? '-' : b.code,
                          style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 1)),
                    ]),
                  ),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text('guest_name'.tr, style: t.bodySmall),
                      Text(guest ?? '-',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 14),
              if (!b.queued)
                Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Get.toNamed(Routes.chat, arguments: b),
                      icon: const Icon(Icons.chat_outlined, size: 20),
                      label: Text('chat_with_host'.tr, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => launchUrl(
                          Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(b.title)}'),
                          mode: LaunchMode.externalApplication),
                      icon: const Icon(Icons.map_outlined, size: 20),
                      label: Text('directions'.tr, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ]),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [StatusChip(b.status), const SizedBox(width: 8), StatusChip(b.paymentStatus)]),
                    const SizedBox(height: 8),
                    _info('type'.tr, b.type),
                    if (b.extras.isNotEmpty) _info('extras'.tr, b.extras.map((e) => '${e.name} (${Fmt.pkr(e.price)})').join(', ')),
                    if (b.amount > 0) _info('amount'.tr, Fmt.pkr(b.amount)),
                    if (b.discount > 0) _info('discount'.tr, Fmt.pkr(b.discount)),
                    _info('payment'.tr, b.paymentMethod.replaceAll('_', ' ')),
                    if (b.partnerPhone != null)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.call),
                        title: Text(b.partnerPhone!),
                        subtitle: Text('call_partner'.tr),
                        onTap: () => launchUrl(Uri(scheme: 'tel', path: b.partnerPhone)),
                      ),
                  ]),
                ),
              ),
              const SizedBox(height: 8),
              if (b.needsPaymentProof)
                FilledButton.tonalIcon(
                  onPressed: controller.busy.value ? null : controller.uploadProof,
                  icon: const Icon(Icons.receipt_long),
                  label: Text('upload_payment_proof'.tr),
                ),
              if (b.paymentProofUrl != null)
                ListTile(leading: const Icon(Icons.check, color: AppColors.success), title: Text('payment_proof_uploaded'.tr)),
              if (!b.queued)
                OutlinedButton.icon(
                  onPressed: () => Get.toNamed(Routes.tripShare, arguments: b.id),
                  icon: const Icon(Icons.share_location),
                  label: Text('share_live_trip'.tr),
                ),
              if (b.status == 'completed')
                OutlinedButton.icon(
                  onPressed: () => ReviewDialog.show(b.id),
                  icon: const Icon(Icons.star_outline),
                  label: Text('write_review'.tr),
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
                            title: 'cancel_booking_q'.tr,
                            middleText: 'cancel_rules'.tr,
                            textCancel: 'keep'.tr,
                            textConfirm: 'cancel_booking'.tr,
                            onConfirm: () {
                              Get.back();
                              controller.cancel();
                            },
                          ),
                  icon: const Icon(Icons.cancel_outlined),
                  label: Text('cancel_booking'.tr),
                ),
            ]),
          ]),
        );
      }),
    );
  }

  Widget _line(IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Icon(icon, size: 20, color: Colors.black54),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: Colors.black87))),
        ]),
      );

  Widget _info(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [SizedBox(width: 110, child: Text(k)), Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600)))]),
      );
}

/// White ticket with notches on both sides and a dashed tear line between [top] and [bottom].
/// It is always white (like a paper ticket), also in dark mode, so the QR code scans well.
class _Ticket extends StatelessWidget {
  const _Ticket({required this.top, required this.bottom});
  final Widget top;
  final Widget bottom;

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return Theme(
      data: AppTheme.light(),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.black87),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 18, offset: Offset(0, 8))],
          ),
          child: Column(children: [
            Padding(padding: const EdgeInsets.fromLTRB(18, 16, 18, 14), child: top),
            SizedBox(
              height: 22,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned(left: -11, top: 0, child: _Notch(bg)),
                Positioned(right: -11, top: 0, child: _Notch(bg)),
                const Positioned(left: 18, right: 18, top: 10, child: _Dashes()),
              ]),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(18, 6, 18, 16), child: bottom),
          ]),
        ),
      ),
    );
  }
}

class _Notch extends StatelessWidget {
  const _Notch(this.color);
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Container(width: 22, height: 22, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

class _Dashes extends StatelessWidget {
  const _Dashes();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, c) {
          final n = (c.maxWidth / 10).floor();
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(n, (_) => Container(width: 5, height: 1.5, color: Colors.black26)),
          );
        },
      );
}
