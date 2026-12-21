import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/formatters.dart';

import '../controllers/booking_form_controller.dart';

class BookingFormPage extends StatefulWidget {
  const BookingFormPage({super.key});

  @override
  State<BookingFormPage> createState() => _BookingFormPageState();
}

class _BookingFormPageState extends State<BookingFormPage> {
  final c = Get.find<BookingFormController>();
  final _promo = TextEditingController();
  final _notes = TextEditingController();

  @override
  void dispose() {
    _promo.dispose();
    _notes.dispose();
    super.dispose();
  }

  Widget _stepper(String label, RxInt value, int min, int max) => Row(children: [
        Text(label),
        const Spacer(),
        IconButton(onPressed: () => value.value = (value.value - 1).clamp(min, max), icon: const Icon(Icons.remove_circle_outline)),
        Obx(() => Text('${value.value}', style: const TextStyle(fontSize: 16))),
        IconButton(onPressed: () => value.value = (value.value + 1).clamp(min, max), icon: const Icon(Icons.add_circle_outline)),
      ]);

  @override
  Widget build(BuildContext context) {
    final d = c.draft;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm booking')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(d.title, style: t.titleLarge),
        const SizedBox(height: 4),
        if (d.checkIn != null) Text('${Fmt.date(d.checkIn)} → ${Fmt.date(d.checkOut)}'),
        if (c.isRental)
          Obx(() => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.date_range),
                title: Text('${Fmt.date(c.startDate.value)} → ${Fmt.date(c.endDate.value)}'),
                subtitle: Text('${c.rentalDays} ${'days'.tr} × ${Fmt.pkr(d.unitPrice)}'),
                trailing: const Icon(Icons.edit_calendar),
                onTap: () async {
                  final now = DateTime.now();
                  final today = DateTime(now.year, now.month, now.day);
                  final s0 = c.startDate.value ?? today;
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: today,
                    lastDate: today.add(const Duration(days: 365)),
                    initialDateRange: DateTimeRange(start: s0.isBefore(today) ? today : s0, end: c.endDate.value ?? s0),
                  );
                  if (picked != null) c.setRentalDates(picked.start, picked.end);
                },
              ))
        else if (d.type != 'hotel')
          Obx(() => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event),
                title: Text('Date: ${Fmt.date(c.startDate.value)}'),
                trailing: const Icon(Icons.edit_calendar),
                onTap: () async {
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    firstDate: now,
                    lastDate: now.add(const Duration(days: 365)),
                    initialDate: c.startDate.value ?? now,
                  );
                  if (picked != null) c.startDate.value = picked;
                },
              )),
        const Divider(),
        if (d.type == 'hotel') _stepper('Rooms', c.units, 1, d.maxUnits < 1 ? 1 : d.maxUnits),
        _stepper(d.type == 'ride' || c.isRental ? 'Passengers' : 'Guests', c.guests, 1, 30),
        if (d.extraOptions.isNotEmpty) ...[
          const Divider(),
          Text('extras'.tr, style: t.titleMedium),
          ...d.extraOptions.map((e) => Obx(() => CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: c.selectedExtras.contains(e.name),
                onChanged: (v) => c.toggleExtra(e.name, v ?? false),
                title: Text(e.name),
                secondary: Text(e.price > 0 ? Fmt.pkr(e.price) : 'free'.tr),
              ))),
        ],
        const Divider(),
        Text('Payment', style: t.titleMedium),
        const SizedBox(height: 8),
        Obx(() => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: BookingFormController.paymentMethods.entries
                  .map((e) => ChoiceChip(
                        label: Text(e.value),
                        selected: c.paymentMethod.value == e.key,
                        onSelected: (_) => c.paymentMethod.value = e.key,
                      ))
                  .toList(),
            )),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextField(controller: _promo, decoration: const InputDecoration(labelText: 'Promo code'))),
          const SizedBox(width: 8),
          FilledButton.tonal(onPressed: () => c.applyPromo(_promo.text), child: const Text('Apply')),
        ]),
        Obx(() => c.promoError.value != null
            ? Text(c.promoError.value!, style: TextStyle(color: Theme.of(context).colorScheme.error))
            : c.promo.value != null
                ? Text('${c.promo.value!.percentOff.toStringAsFixed(0)}% off applied', style: const TextStyle(color: Colors.green))
                : const SizedBox.shrink()),
        const SizedBox(height: 12),
        TextField(controller: _notes, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes for the host / driver / guide')),
        const SizedBox(height: 16),
        Obx(() => Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  _row('Subtotal', Fmt.pkr(c.subtotal)),
                  if (c.extrasTotal > 0) _row('extras'.tr, Fmt.pkr(c.extrasTotal)),
                  if (c.discount > 0)
                    _row(c.offerWins ? (d.offerTitle ?? 'offers'.tr) : 'Discount', '- ${Fmt.pkr(c.discount)}'),
                  const Divider(),
                  _row('Estimated total', Fmt.pkr(c.total), bold: true),
                  const SizedBox(height: 4),
                  Text('Final amount is confirmed by the server.', style: t.bodySmall),
                ]),
              ),
            )),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Obx(() => FilledButton(
                onPressed: c.submitting.value ? null : () => c.submit(_notes.text),
                child: c.submitting.value
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Book now'),
              )),
        ),
      ),
    );
  }

  Widget _row(String a, String b, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Text(a),
          const Spacer(),
          Text(b, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.normal)),
        ]),
      );
}
