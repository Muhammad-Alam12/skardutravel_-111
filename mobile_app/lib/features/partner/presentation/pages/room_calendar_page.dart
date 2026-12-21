import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/hotels/domain/entities/room_day.dart';

import '../controllers/room_calendar_controller.dart';

/// Month view of one room type: free / booked / blocked each night. Tap days, then Block or Reopen.
class RoomCalendarPage extends GetView<RoomCalendarController> {
  const RoomCalendarPage({super.key});

  static const blockedColor = Color(0xFFFB8C00);
  static const bookedColor = Color(0xFF1E88E5);
  static const fullColor = Color(0xFFE53935);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text('${'room_calendar'.tr} · ${controller.room.name}', overflow: TextOverflow.ellipsis),
        actions: [IconButton(onPressed: controller.load, icon: const Icon(Icons.refresh))],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: Obx(() => Row(children: [
                IconButton(
                  onPressed: controller.canGoBack ? () => controller.changeMonth(-1) : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(DateFormat('MMMM yyyy').format(controller.month.value),
                      textAlign: TextAlign.center, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  onPressed: controller.canGoForward ? () => controller.changeMonth(1) : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ])),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text('calendar_hint'.tr, style: t.bodySmall, textAlign: TextAlign.center),
        ),
        const SizedBox(height: 8),
        const _WeekdayHeader(),
        Expanded(
          child: Obx(() {
            if (controller.days.isEmpty && controller.loading.value) return const LoadingView.spinner();
            if (controller.days.isEmpty && controller.error.value != null) {
              return ErrorView(message: controller.error.value!, onRetry: controller.load);
            }
            return _MonthGrid(controller: controller);
          }),
        ),
        const _Legend(),
      ]),
      bottomNavigationBar: Obx(() {
        final n = controller.selected.length;
        if (n == 0) return const SizedBox.shrink();
        final busy = controller.saving.value;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(children: [
              IconButton(
                tooltip: 'cancel'.tr,
                onPressed: busy ? null : controller.clearSelection,
                icon: const Icon(Icons.close),
              ),
              Expanded(child: Text('$n day(s)', style: t.titleSmall)),
              OutlinedButton(onPressed: busy ? null : controller.unblockSelected, child: Text('unblock'.tr)),
              const SizedBox(width: 8),
              FilledButton(
                key: const Key('block_selected'),
                onPressed: busy ? null : () => _block(context),
                child: Text('block'.tr),
              ),
            ]),
          ),
        );
      }),
    );
  }

  /// One room type: block it straight away; several: ask how many.
  Future<void> _block(BuildContext context) async {
    final qty = controller.room.quantity;
    if (qty <= 1) {
      await controller.blockSelected(1);
      return;
    }
    final count = qty.obs;
    await Get.dialog(AlertDialog(
      title: const Text('How many rooms to block?'),
      content: Obx(() => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(onPressed: () => count.value = (count.value - 1).clamp(1, qty), icon: const Icon(Icons.remove)),
            Text('${count.value} of $qty'),
            IconButton(onPressed: () => count.value = (count.value + 1).clamp(1, qty), icon: const Icon(Icons.add)),
          ])),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        FilledButton(
          onPressed: () async {
            Get.back();
            await controller.blockSelected(count.value);
          },
          child: Text('block'.tr),
        ),
      ],
    ));
  }
}

class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader();

  static const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(children: [
          for (final n in names)
            Expanded(child: Text(n, textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall)),
        ]),
      );
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.controller});
  final RoomCalendarController controller;

  @override
  Widget build(BuildContext context) {
    final m = controller.month.value;
    final lead = DateTime(m.year, m.month, 1).weekday - 1; // Monday first
    final count = RoomCalendarController.daysIn(m);
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, childAspectRatio: 0.8),
      itemCount: lead + count,
      itemBuilder: (_, i) {
        if (i < lead) return const SizedBox.shrink();
        final day = DateTime(m.year, m.month, i - lead + 1);
        return Obx(() => DayCell(
              day: day,
              info: controller.days[day],
              selected: controller.selected.contains(day),
              past: controller.isPast(day),
              onTap: () => controller.toggle(day),
            ));
      },
    );
  }
}

/// One day on the calendar: number, rooms free, colored by state.
class DayCell extends StatelessWidget {
  const DayCell({super.key, required this.day, this.info, this.selected = false, this.past = false, this.onTap});
  final DateTime day;
  final RoomDay? info;
  final bool selected;
  final bool past;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final i = info;
    Color? bg;
    if (i != null) {
      if (i.isFull) {
        bg = i.hasBlock && !i.hasBooking ? RoomCalendarPage.blockedColor : RoomCalendarPage.fullColor;
      } else if (i.hasBlock) {
        bg = RoomCalendarPage.blockedColor;
      } else if (i.hasBooking) {
        bg = RoomCalendarPage.bookedColor;
      }
    }
    final fill = bg?.withValues(alpha: 0.18);
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: selected ? scheme.primaryContainer : fill ?? scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: selected ? scheme.primary : bg ?? Colors.transparent, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: past ? null : onTap,
          child: Opacity(
            opacity: past ? 0.4 : 1,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('${day.day}', style: const TextStyle(fontWeight: FontWeight.w700)),
              if (i != null)
                Text('${i.available}/${i.quantity}', style: TextStyle(fontSize: 10, color: bg ?? scheme.outline)),
              if (i != null && i.hasBlock) const Icon(Icons.block, size: 10, color: RoomCalendarPage.blockedColor),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget dot(Color c, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ]);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Wrap(spacing: 16, runSpacing: 4, alignment: WrapAlignment.center, children: [
        dot(RoomCalendarPage.bookedColor, 'booked'.tr),
        dot(RoomCalendarPage.blockedColor, 'blocked'.tr),
        dot(RoomCalendarPage.fullColor, 'Full'),
        Text('free / total', style: Theme.of(context).textTheme.bodySmall),
      ]),
    );
  }
}
