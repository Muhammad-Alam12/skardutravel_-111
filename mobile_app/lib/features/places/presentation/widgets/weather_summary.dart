import 'package:flutter/material.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/features/extras/domain/entities/extras_entities.dart';

/// Compact current weather + 3 day outlook + snow alerts.
class WeatherSummary extends StatelessWidget {
  const WeatherSummary(this.weather, {super.key, this.days = 3});
  final Weather weather;
  final int days;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = weather.current;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.thermostat, size: 28),
            const SizedBox(width: 8),
            Text('${c.temperatureC.toStringAsFixed(0)}°C', style: t.headlineSmall),
            const SizedBox(width: 12),
            Expanded(child: Text('${c.description}\nWind ${c.windKmh.toStringAsFixed(0)} km/h', style: t.bodySmall)),
          ]),
          if (weather.hasSnowAlert || weather.alerts.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...weather.alerts.map((a) => _alert(a)),
            if (weather.alerts.isEmpty) _alert('Heavy snow expected in the next days. Roads may close.'),
          ],
          if (weather.daily.isNotEmpty) ...[
            const Divider(),
            ...weather.daily.take(days).map((d) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(children: [
                    SizedBox(width: 90, child: Text(Fmt.date(d.date), style: t.bodySmall)),
                    Expanded(child: Text(d.description, style: t.bodySmall, overflow: TextOverflow.ellipsis)),
                    if (d.snowCm > 0) Text('❄ ${d.snowCm.toStringAsFixed(0)} cm  ', style: t.bodySmall?.copyWith(color: Colors.blue)),
                    Text('${d.minC.toStringAsFixed(0)}° / ${d.maxC.toStringAsFixed(0)}°', style: t.bodySmall),
                  ]),
                )),
          ],
        ]),
      ),
    );
  }

  Widget _alert(String text) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
        child: Row(children: [
          const Icon(Icons.ac_unit, color: Colors.blue, size: 18),
          const SizedBox(width: 6),
          Expanded(child: Text(text)),
        ]),
      );
}
