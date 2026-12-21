import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:skardu_travel/core/utils/formatters.dart';

/// Short label for a big rupee amount on a chart axis: 950, 12k, 1.2M.
String compactPkr(num v) {
  if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(v >= 10000000 ? 0 : 1)}M';
  if (v >= 1000) return '${(v / 1000).toStringAsFixed(v >= 10000 ? 0 : 1)}k';
  return v.round().toString();
}

/// A "nice" axis step so there are about [ticks] grid lines up to [max].
double niceInterval(double max, {int ticks = 4}) {
  if (max <= 0) return 1;
  final raw = max / ticks;
  final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final n = raw / mag;
  final step = n <= 1 ? 1 : n <= 2 ? 2 : n <= 5 ? 5 : 10;
  return math.max(1, step * mag);
}

/// Colors for pie slices, readable on light and dark themes.
const chartPalette = <Color>[
  Color(0xFF1E88E5),
  Color(0xFF43A047),
  Color(0xFFFB8C00),
  Color(0xFF8E24AA),
  Color(0xFFE53935),
  Color(0xFF00ACC1),
  Color(0xFF6D4C41),
];

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child, this.subtitle, this.height = 200});
  final String title;
  final String? subtitle;
  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          if (subtitle != null) Text(subtitle!, style: t.bodySmall),
          const SizedBox(height: 12),
          SizedBox(height: height, child: child),
        ]),
      ),
    );
  }
}

/// Bookings per day (bar chart), oldest day on the left.
class DailyBookingsChart extends StatelessWidget {
  const DailyBookingsChart({super.key, required this.title, required this.days});
  final String title;
  final List<({String day, int bookings, double gross})> days;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final maxY = days.fold<int>(0, (m, d) => math.max(m, d.bookings)).toDouble();
    final interval = niceInterval(maxY);
    final total = days.fold<int>(0, (a, d) => a + d.bookings);
    return _ChartCard(
      title: title,
      subtitle: '$total total · ${Fmt.pkr(days.fold<double>(0, (a, d) => a + d.gross))}',
      child: BarChart(BarChartData(
        maxY: math.max(maxY, 1) + interval * 0.2,
        alignment: BarChartAlignment.spaceBetween,
        gridData: FlGridData(drawVerticalLine: false, horizontalInterval: interval),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (g, _, rod, __) {
              final d = days[g.x];
              return BarTooltipItem('${d.day.substring(5)}\n${d.bookings} · ${Fmt.pkr(d.gross)}',
                  const TextStyle(color: Colors.white, fontSize: 12));
            },
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: interval,
              getTitlesWidget: (v, meta) => Text(v.toInt().toString(), style: const TextStyle(fontSize: 10)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (v, meta) {
                final i = v.toInt();
                if (i < 0 || i >= days.length || (i % 7 != 0 && i != days.length - 1)) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(days[i].day.substring(5), style: const TextStyle(fontSize: 10)),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < days.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(toY: days[i].bookings.toDouble(), color: color, width: 6, borderRadius: BorderRadius.circular(2)),
            ]),
        ],
      )),
    );
  }
}

/// Revenue (gross) per month (line chart).
class MonthlyRevenueChart extends StatelessWidget {
  const MonthlyRevenueChart({super.key, required this.title, required this.months});
  final String title;
  final List<({String month, int bookings, double gross})> months;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.tertiary;
    final shown = months.length > 12 ? months.sublist(months.length - 12) : months;
    final maxY = shown.fold<double>(0, (m, e) => math.max(m, e.gross));
    final interval = niceInterval(maxY);
    return _ChartCard(
      title: title,
      subtitle: shown.isEmpty ? null : '${shown.first.month} – ${shown.last.month}',
      child: LineChart(LineChartData(
        minY: 0,
        maxY: math.max(maxY, 1) + interval * 0.2,
        minX: 0,
        maxX: math.max(shown.length - 1, 1).toDouble(),
        gridData: FlGridData(drawVerticalLine: false, horizontalInterval: interval),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (spots) => spots
                .map((s) => LineTooltipItem('${shown[s.x.toInt()].month}\n${Fmt.pkr(s.y)}',
                    const TextStyle(color: Colors.white, fontSize: 12)))
                .toList(),
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              interval: interval,
              getTitlesWidget: (v, meta) => Text(compactPkr(v), style: const TextStyle(fontSize: 10)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 22,
              getTitlesWidget: (v, meta) {
                final i = v.toInt();
                if (i < 0 || i >= shown.length || v != i.toDouble()) return const SizedBox.shrink();
                if (shown.length > 6 && i.isOdd && i != shown.length - 1) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(shown[i].month.length >= 7 ? shown[i].month.substring(2) : shown[i].month,
                      style: const TextStyle(fontSize: 10)),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [for (var i = 0; i < shown.length; i++) FlSpot(i.toDouble(), shown[i].gross)],
            isCurved: true,
            preventCurveOverShooting: true,
            color: color,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.15)),
          ),
        ],
      )),
    );
  }
}

/// Bookings by type (pie) with a legend.
class BookingsByTypeChart extends StatelessWidget {
  const BookingsByTypeChart({super.key, required this.title, required this.byType});
  final String title;
  final Map<String, int> byType;

  @override
  Widget build(BuildContext context) {
    final entries = byType.entries.where((e) => e.value > 0).toList()..sort((a, b) => b.value.compareTo(a.value));
    final total = entries.fold<int>(0, (a, e) => a + e.value);
    return _ChartCard(
      title: title,
      subtitle: '$total total',
      height: 180,
      child: Row(children: [
        Expanded(
          child: PieChart(PieChartData(
            sectionsSpace: 2,
            centerSpaceRadius: 32,
            sections: [
              for (var i = 0; i < entries.length; i++)
                PieChartSectionData(
                  value: entries[i].value.toDouble(),
                  color: chartPalette[i % chartPalette.length],
                  radius: 48,
                  title: total == 0 ? '' : '${(entries[i].value * 100 / total).round()}%',
                  titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                ),
            ],
          )),
        ),
        const SizedBox(width: 12),
        Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = 0; i < entries.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(color: chartPalette[i % chartPalette.length], borderRadius: BorderRadius.circular(3)),
                ),
                const SizedBox(width: 6),
                Text('${entries[i].key} (${entries[i].value})'),
              ]),
            ),
        ]),
      ]),
    );
  }
}
