import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/explore_controllers.dart';

/// Converts between PKR and the currencies visitors carry. Rates are refreshed daily and kept for offline use.
class CurrencyPage extends GetView<CurrencyController> {
  const CurrencyPage({super.key});

  static final _fmt = NumberFormat('#,##0.##');

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text('currency'.tr), actions: [
        IconButton(onPressed: controller.load, icon: const Icon(Icons.refresh)),
      ]),
      body: Obx(() {
        final r = controller.rates.value;
        if (r == null) {
          if (controller.loading.value) return const LoadingView.spinner();
          return EmptyView(
            message: controller.error.value ?? 'nothing_here'.tr,
            icon: Icons.currency_exchange,
            actionLabel: 'retry'.tr,
            onAction: controller.load,
          );
        }
        return ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(
            initialValue: _fmt.format(controller.amount.value),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: t.headlineSmall,
            decoration: InputDecoration(labelText: 'amount'.tr, prefixIcon: const Icon(Icons.payments_outlined)),
            onChanged: (v) => controller.amount.value = double.tryParse(v.replaceAll(',', '')) ?? 0,
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _CurrencyPicker(value: controller.from.value, onChanged: (v) => controller.from.value = v)),
            IconButton.filledTonal(onPressed: controller.swap, icon: const Icon(Icons.swap_horiz)),
            Expanded(child: _CurrencyPicker(value: controller.to.value, onChanged: (v) => controller.to.value = v)),
          ]),
          const SizedBox(height: 20),
          Card(
            color: scheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                Text('${_fmt.format(controller.amount.value)} ${controller.from.value} =', style: t.bodyLarge),
                const SizedBox(height: 6),
                Text('${_fmt.format(controller.result)} ${controller.to.value}',
                    style: t.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: scheme.onPrimaryContainer)),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Text('quick_pkr'.tr, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ...['USD', 'EUR', 'GBP', 'CNY', 'AED'].map((c) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('1 $c'),
                trailing: Text('Rs ${_fmt.format(r.convert(1, c, 'PKR'))}', style: t.titleSmall),
              )),
          const SizedBox(height: 12),
          Text(
            '${r.cached ? '${'offline_rates'.tr} · ' : ''}${'updated'.tr}: ${r.updated ?? '-'} · open.er-api.com',
            style: t.bodySmall?.copyWith(color: scheme.outline),
          ),
          const SizedBox(height: 4),
          Text('cash_tip'.tr, style: t.bodySmall?.copyWith(color: scheme.outline)),
        ]);
      }),
    );
  }
}

class _CurrencyPicker extends StatelessWidget {
  const _CurrencyPicker({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        initialValue: value,
        items: [for (final c in CurrencyController.currencies) DropdownMenuItem(value: c, child: Text(c))],
        onChanged: (v) => v == null ? null : onChanged(v),
      );
}
