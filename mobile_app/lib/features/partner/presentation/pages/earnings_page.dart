import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/earnings_controller.dart';

class EarningsPage extends GetView<EarningsController> {
  const EarningsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text('earnings'.tr)),
      body: Obx(() {
        final e = controller.earnings.value;
        if (controller.loading.value && e == null) return const LoadingView();
        if (e == null) return ErrorView(message: controller.error.value ?? 'No data', onRetry: controller.load);
        final maxNet = e.byMonth.fold<double>(1, (m, x) => x.net > m ? x.net : m);
        return RefreshIndicator(
          onRefresh: () => ApiCache.forceNetwork(controller.load),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Net earnings', style: t.titleSmall),
                  Text(Fmt.pkr(e.net), style: t.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text('${e.totalBookings} bookings · gross ${Fmt.pkr(e.gross)} · commission ${Fmt.pkr(e.commission)}'),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            Text('By month', style: t.titleMedium),
            const SizedBox(height: 8),
            if (e.byMonth.isEmpty) const Text('No completed bookings yet'),
            ...e.byMonth.reversed.map((m) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    SizedBox(width: 72, child: Text(m.month)),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: (m.net / maxNet).clamp(0, 1).toDouble(),
                        minHeight: 10,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(width: 96, child: Text(Fmt.pkr(m.net), textAlign: TextAlign.end)),
                  ]),
                )),
          ]),
        );
      }),
    );
  }
}
