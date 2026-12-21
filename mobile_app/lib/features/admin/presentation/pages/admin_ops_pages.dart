import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/entities/admin_entities.dart';
import '../controllers/admin_controllers.dart';

/// Map link for an SOS position (opens Google Maps / the maps app on the phone).
Uri sosMapUri(double lat, double lng) =>
    Uri.parse('https://www.google.com/maps/search/?api=1&query=${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}');

/// One list on the "Safety & money" screens: loading, error, empty and pull-to-refresh handled the same way.
class _OpsList<T> extends StatelessWidget {
  const _OpsList({
    required this.keyName,
    required this.items,
    required this.onRefresh,
    required this.itemBuilder,
    required this.emptyIcon,
    required this.emptyMessage,
    this.header,
  });

  final String keyName;
  final RxList<T> items;
  final Future<void> Function() onRefresh;
  final Widget Function(BuildContext, T) itemBuilder;
  final IconData emptyIcon;
  final String emptyMessage;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AdminOpsController>();
    return RefreshIndicator(
      onRefresh: () => ApiCache.forceNetwork(onRefresh),
      child: Obx(() {
        final loading = c.loading.contains(keyName);
        final err = c.errors[keyName];
        if (items.isEmpty && loading) return const LoadingView();
        if (items.isEmpty && err != null) return ErrorView(message: err, onRetry: onRefresh);
        if (items.isEmpty) {
          return ListView(children: [
            if (header != null) header!,
            const SizedBox(height: 60),
            EmptyView(icon: emptyIcon, message: emptyMessage, actionLabel: 'refresh'.tr, onAction: onRefresh),
          ]);
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          itemCount: items.length + (header == null ? 0 : 1),
          itemBuilder: (ctx, i) {
            if (header != null) {
              if (i == 0) return header!;
              i--;
            }
            return itemBuilder(ctx, items[i]);
          },
        );
      }),
    );
  }
}

/// SOS alerts: who, where (map link), call, mark handled.
class AdminSosPage extends GetView<AdminOpsController> {
  const AdminSosPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('sos_alerts'.tr)),
        body: _OpsList<SosAlertInfo>(
          keyName: 'sos',
          items: controller.sos,
          onRefresh: controller.loadSos,
          emptyIcon: Icons.health_and_safety_outlined,
          emptyMessage: 'no_sos'.tr,
          itemBuilder: (context, a) => SosAlertCard(alert: a, onHandled: () => controller.markHandled(a)),
        ),
      );
}

class SosAlertCard extends StatelessWidget {
  const SosAlertCard({super.key, required this.alert, required this.onHandled});
  final SosAlertInfo alert;
  final VoidCallback onHandled;

  @override
  Widget build(BuildContext context) {
    final a = alert;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.sos, color: a.isOpen ? scheme.error : scheme.outline),
            const SizedBox(width: 8),
            Expanded(child: Text(a.userName, style: Theme.of(context).textTheme.titleMedium)),
            StatusChip(a.status),
          ]),
          const SizedBox(height: 4),
          Text(Fmt.dateTime(a.createdAt), style: Theme.of(context).textTheme.bodySmall),
          if (a.message != null && a.message!.isNotEmpty) ...[const SizedBox(height: 6), Text(a.message!)],
          const SizedBox(height: 6),
          Text('${a.lat.toStringAsFixed(5)}, ${a.lng.toStringAsFixed(5)}', style: Theme.of(context).textTheme.bodySmall),
          if (a.emergencyContact != null) Text('Emergency contact: ${a.emergencyContact}', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, children: [
            OutlinedButton.icon(
              onPressed: () => launchUrl(sosMapUri(a.lat, a.lng), mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.map_outlined, size: 18),
              label: Text('open_map'.tr),
            ),
            if (a.phone != null)
              OutlinedButton.icon(
                onPressed: () => launchUrl(Uri(scheme: 'tel', path: a.phone)),
                icon: const Icon(Icons.call, size: 18),
                label: Text('call'.tr),
              ),
            if (a.isOpen)
              FilledButton.icon(onPressed: onHandled, icon: const Icon(Icons.check, size: 18), label: Text('mark_handled'.tr)),
          ]),
        ]),
      ),
    );
  }
}

/// Disputes: reason, booking, resolve or refund with a note.
class AdminDisputesPage extends GetView<AdminOpsController> {
  const AdminDisputesPage({super.key});

  void _resolve(DisputeInfo d) {
    final note = TextEditingController();
    final refund = false.obs;
    Get.dialog(AlertDialog(
      title: Text('${'resolve'.tr} #${d.id}'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(d.reason),
        const SizedBox(height: 12),
        TextField(
          controller: note,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(labelText: 'resolution_note'.tr),
        ),
        Obx(() => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: refund.value,
              onChanged: (v) => refund.value = v,
              title: Text('refund'.tr),
              subtitle: Text('refund_hint'.tr),
            )),
      ]),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        FilledButton(
          onPressed: () async {
            if (note.text.trim().isEmpty) return;
            if (await controller.resolve(d, refund: refund.value, resolution: note.text.trim())) Get.back();
          },
          child: Text('save'.tr),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('disputes'.tr)),
        body: _OpsList<DisputeInfo>(
          keyName: 'disputes',
          items: controller.disputes,
          onRefresh: controller.loadDisputes,
          emptyIcon: Icons.gavel_outlined,
          emptyMessage: 'no_disputes'.tr,
          itemBuilder: (context, d) => Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text('${'booking'.tr} ${d.bookingCode ?? '#${d.bookingId}'}',
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                  StatusChip(d.status),
                ]),
                const SizedBox(height: 4),
                Text([
                  if (d.raisedByName != null) d.raisedByName!,
                  Fmt.dateTime(d.createdAt),
                  if (d.bookingAmount != null) Fmt.pkr(d.bookingAmount!),
                ].join(' · '), style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 8),
                Text(d.reason),
                if (d.resolution != null) ...[
                  const SizedBox(height: 8),
                  Text('↳ ${d.resolution}', style: TextStyle(color: Theme.of(context).colorScheme.primary)),
                ],
                if (d.isOpen) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonalIcon(
                      onPressed: () => _resolve(d),
                      icon: const Icon(Icons.task_alt, size: 18),
                      label: Text('resolve'.tr),
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ),
      );
}

/// Partner payouts: what is owed for completed bookings, mark as paid.
class AdminPayoutsPage extends GetView<AdminOpsController> {
  const AdminPayoutsPage({super.key});

  void _markPaid(PayoutRow p) {
    final note = TextEditingController();
    Get.dialog(AlertDialog(
      title: Text('mark_paid'.tr),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${p.name}: ${Fmt.pkr(p.net)}'),
        if (p.payoutAccount != null) Text(p.payoutAccount!, style: Theme.of(Get.context!).textTheme.bodySmall),
        const SizedBox(height: 12),
        TextField(controller: note, decoration: InputDecoration(labelText: 'payout_ref'.tr)),
      ]),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        FilledButton(
          onPressed: () async {
            if (await controller.markPaid(p, note: note.text)) Get.back();
          },
          child: Text('mark_paid'.tr),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text('payouts'.tr)),
      body: _OpsList<PayoutRow>(
        keyName: 'payouts',
        items: controller.payouts,
        onRefresh: controller.loadPayouts,
        emptyIcon: Icons.account_balance_wallet_outlined,
        emptyMessage: 'no_payouts'.tr,
        header: Obx(() => Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: Text('total_owed'.tr),
                trailing: Text(Fmt.pkr(controller.totalOwed), style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              ),
            )),
        itemBuilder: (context, p) => Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.name, style: t.titleMedium),
                  Text('${p.bookings} booking(s) · gross ${Fmt.pkr(p.gross)} · fee ${Fmt.pkr(p.commission)}', style: t.bodySmall),
                  if (p.payoutAccount != null) Text(p.payoutAccount!, style: t.bodySmall),
                ]),
              ),
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(Fmt.pkr(p.net), style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                FilledButton.tonal(onPressed: () => _markPaid(p), child: Text('mark_paid'.tr)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Every booking in the app, filtered by status.
class AdminBookingsPage extends GetView<AdminOpsController> {
  const AdminBookingsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('all_bookings'.tr)),
        body: Column(children: [
          SizedBox(
            height: 52,
            child: Obx(() {
              final selected = controller.bookingStatus.value;
              return ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                children: [
                  for (final s in <String?>[null, ...AdminOpsController.bookingStatuses])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(s == null ? 'all'.tr : s.replaceAll('_', ' ')),
                        selected: selected == s,
                        onSelected: (_) => controller.filterBookings(s),
                      ),
                    ),
                ],
              );
            }),
          ),
          Expanded(
            child: _OpsList<Booking>(
              keyName: 'bookings',
              items: controller.bookings,
              onRefresh: controller.loadBookings,
              emptyIcon: Icons.receipt_long_outlined,
              emptyMessage: 'no_bookings'.tr,
              itemBuilder: (context, b) => AdminBookingCard(booking: b),
            ),
          ),
        ]),
      );
}

class AdminBookingCard extends StatelessWidget {
  const AdminBookingCard({super.key, required this.booking});
  final Booking booking;

  static IconData iconFor(String type) => switch (type) {
        'hotel' => Icons.hotel_outlined,
        'tour' => Icons.hiking,
        'rental' => Icons.car_rental,
        _ => Icons.directions_car_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final t = Theme.of(context).textTheme;
    return Card(
      child: ListTile(
        leading: CircleAvatar(child: Icon(iconFor(b.type), size: 20)),
        title: Text(b.title.isEmpty ? b.type : b.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          [b.code, if (b.guestName != null) b.guestName!, Fmt.date(b.checkIn ?? b.startDate ?? b.createdAt)].join(' · '),
          style: t.bodySmall,
        ),
        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(Fmt.pkr(b.payable), style: t.labelLarge),
          const SizedBox(height: 4),
          StatusChip(b.status),
        ]),
      ),
    );
  }
}
