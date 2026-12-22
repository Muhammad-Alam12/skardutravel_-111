import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/explore_entities.dart';
import '../controllers/explore_controllers.dart';
import '../widgets/risk_badge.dart';

/// Chance of weather delays for the morning flights at Skardu, Gilgit and Islamabad.
class FlightsPage extends GetView<FlightsController> {
  const FlightsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text('flight_conditions'.tr), actions: [
        IconButton(onPressed: controller.load, icon: const Icon(Icons.refresh)),
      ]),
      body: Obx(() {
        final d = controller.data.value;
        if (d == null) {
          if (controller.loading.value) return const LoadingView.spinner();
          return EmptyView(message: controller.error.value ?? 'nothing_here'.tr, icon: Icons.flight,
              actionLabel: 'retry'.tr, onAction: controller.load);
        }
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Text('flights_intro'.tr, style: t.bodyMedium),
            const SizedBox(height: 12),
            ...d.airports.where((a) => !a.unavailable).map((a) => _AirportCard(a)),
            const SizedBox(height: 8),
            Text(d.note, style: t.bodySmall?.copyWith(color: Theme.of(context).colorScheme.outline)),
          ]),
        );
      }),
    );
  }
}

class _AirportCard extends StatelessWidget {
  const _AirportCard(this.a);
  final AirportOutlook a;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(a.code, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w900, color: scheme.primary)),
            const SizedBox(width: 10),
            Expanded(child: Text(a.name, style: t.titleMedium)),
            if (a.temperatureC != null) Text('${a.temperatureC!.round()}°C', style: t.titleMedium),
          ]),
          const SizedBox(height: 4),
          Text(a.description, style: t.bodySmall),
          const Divider(height: 20),
          _Row('now'.tr, a.riskNow, a.reasonsNow),
          const SizedBox(height: 8),
          _Row('${'next_morning'.tr} (${a.nextDate})', a.riskNext, a.reasonsNext),
          const SizedBox(height: 10),
          Wrap(spacing: 12, children: [
            if (a.cloudCover != null) _Mini(Icons.cloud_outlined, '${a.cloudCover!.round()}%'),
            if (a.visibilityKm != null) _Mini(Icons.visibility_outlined, '${a.visibilityKm} km'),
            if (a.gustsKmh != null) _Mini(Icons.air, '${a.gustsKmh!.round()} km/h'),
          ]),
        ]),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.risk, this.reasons);
  final String label;
  final String risk;
  final List<String> reasons;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            if (reasons.isNotEmpty) Text(reasons.join(', '), style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
        RiskBadge(risk),
      ]);
}

class _Mini extends StatelessWidget {
  const _Mini(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: Theme.of(context).colorScheme.outline),
        const SizedBox(width: 4),
        Text(text, style: Theme.of(context).textTheme.bodySmall),
      ]);
}
