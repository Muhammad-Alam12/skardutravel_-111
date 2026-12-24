import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/core/widgets/ui_kit.dart';
import 'package:skardu_travel/features/extras/domain/entities/extras_entities.dart';
import 'package:skardu_travel/features/extras/domain/repositories/extras_repository.dart';

import '../../domain/entities/explore_entities.dart';

/// One destination: full-bleed photo with back and heart, a white rounded sheet with the title, facts,
/// highlights, today's weather and a sticky "Plan a trip here" button.
class DestinationDetailPage extends StatefulWidget {
  const DestinationDetailPage({super.key});

  /// Icon for a highlight, picked from its words (lake, fort, peak, flowers...).
  static IconData highlightIcon(String h) {
    final s = h.toLowerCase();
    if (s.contains('lake') || s.contains('water')) return Icons.water_drop_outlined;
    if (s.contains('fort') || s.contains('palace') || s.contains('buddha') || s.contains('museum')) return Icons.fort_outlined;
    if (s.contains('flower') || s.contains('blossom')) return Icons.local_florist_outlined;
    if (s.contains('desert')) return Icons.wb_sunny_outlined;
    if (s.contains('meadow') || s.contains('camp')) return Icons.forest_outlined;
    if (s.contains('pass') || s.contains('trek')) return Icons.route_outlined;
    if (s.contains('bazaar') || s.contains('festival')) return Icons.storefront_outlined;
    return Icons.landscape_outlined;
  }

  @override
  State<DestinationDetailPage> createState() => _DestinationDetailPageState();
}

class _DestinationDetailPageState extends State<DestinationDetailPage> {
  static const _favKey = 'fav_destinations';
  Destination? d;
  Future<Result<Weather>>? _weather;
  bool _fav = false;
  bool _more = false;

  @override
  void initState() {
    super.initState();
    final a = Get.arguments;
    if (a is Destination) {
      d = a;
      if (Get.isRegistered<ExtrasRepository>()) _weather = Get.find<ExtrasRepository>().weather(a.lat, a.lng);
      _fav = _favs().contains(a.slug);
    }
  }

  List<String> _favs() {
    try {
      final v = LocalStorage().read(_favKey);
      return v is List ? v.map((e) => e.toString()).toList() : <String>[];
    } catch (_) {
      return <String>[];
    }
  }

  void _toggleFav() {
    final slug = d!.slug;
    final list = _favs();
    _fav ? list.remove(slug) : list.add(slug);
    setState(() => _fav = !_fav);
    try {
      LocalStorage().write(_favKey, list);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final dest = d;
    if (dest == null) return Scaffold(appBar: AppBar(), body: const EmptyView());
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final size = MediaQuery.sizeOf(context);
    final top = MediaQuery.paddingOf(context).top;
    final about = [dest.tagline, if (dest.gettingThere.isNotEmpty) '${'getting_there'.tr}: ${dest.gettingThere}'].join('\n\n');
    return Scaffold(
      body: Stack(children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: size.height * 0.46,
          child: Hero(tag: 'dest_${dest.slug}', child: AppNetworkImage(dest.cover, radius: 0)),
        ),
        Positioned.fill(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(top: size.height * 0.42, bottom: 96),
            child: Container(
              constraints: BoxConstraints(minHeight: size.height * 0.58),
              decoration: BoxDecoration(color: Theme.of(context).cardTheme.color, borderRadius: AppRadius.sheet),
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(color: scheme.outlineVariant, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 14),
                Text(dest.title, style: t.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  [
                    if (dest.altitudeM > 0) '${dest.altitudeM} m',
                    if (dest.sightsCount > 0) '${dest.sightsCount} ${'sights'.tr}',
                    if (dest.hotelsCount > 0) '${dest.hotelsCount} ${'hotels'.tr}',
                  ].join('  ·  '),
                  style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  StatusPill('${'best'.tr}: ${dest.seasonLabel}',
                      color: dest.inSeason ? AppColors.success : AppColors.warning, icon: Icons.calendar_month_outlined),
                  StatusPill('${dest.idealDays}-${dest.idealDays + 1} ${'days'.tr}',
                      color: scheme.onSurfaceVariant, icon: Icons.schedule),
                ]),
                const SizedBox(height: 20),
                Text('highlights'.tr, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                LayoutBuilder(builder: (_, c) {
                  final w = (c.maxWidth - 12) / 2;
                  return Wrap(spacing: 12, runSpacing: 12, children: [
                    for (final h in dest.highlights)
                      SizedBox(
                        width: w,
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppDecor.tileTint(context),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(DestinationDetailPage.highlightIcon(h), size: 18, color: scheme.primary),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(h, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
                        ]),
                      ),
                  ]);
                }),
                const SizedBox(height: 20),
                _WeatherRow(future: _weather, place: dest.shortTitle),
                const SizedBox(height: 14),
                Text(about, maxLines: _more ? null : 3, overflow: _more ? null : TextOverflow.ellipsis, style: t.bodyMedium),
                TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                  onPressed: () => setState(() => _more = !_more),
                  child: Text(_more ? 'read_less'.tr : 'read_more'.tr),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Get.toNamed(Routes.hotels),
                      icon: const Icon(Icons.bed_outlined),
                      label: Text('hotels'.tr),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Get.toNamed(Routes.weather),
                      icon: const Icon(Icons.cloud_outlined),
                      label: Text('weather'.tr),
                    ),
                  ),
                ]),
                if (dest.photoCredit != null) ...[
                  const SizedBox(height: 12),
                  Text('Photo: ${dest.photoCredit}', style: t.bodySmall?.copyWith(color: scheme.outline)),
                ],
              ]),
            ),
          ),
        ),
        Positioned(
          top: top + 8,
          left: 16,
          child: RoundIconButton(icon: Icons.arrow_back, tooltip: 'back'.tr, onPressed: Get.back),
        ),
        Positioned(
          top: top + 8,
          right: 16,
          child: RoundIconButton(
            icon: _fav ? Icons.favorite : Icons.favorite_border,
            color: Colors.red,
            tooltip: 'favorites'.tr,
            onPressed: _toggleFav,
          ),
        ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            onPressed: () => Get.toNamed(Routes.smartPlanner, arguments: dest.slug),
            child: Text('plan_trip_here'.tr),
          ),
        ),
      ),
    );
  }
}

class _WeatherRow extends StatelessWidget {
  const _WeatherRow({required this.future, required this.place});
  final Future<Result<Weather>>? future;
  final String place;

  static IconData iconFor(int code) {
    if (code == 0) return Icons.wb_sunny_outlined;
    if (code <= 3) return Icons.wb_cloudy_outlined;
    if (code >= 71 && code <= 77) return Icons.ac_unit;
    if (code >= 51) return Icons.water_drop_outlined;
    return Icons.cloud_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder<Result<Weather>>(
      future: future,
      builder: (context, snap) {
        final w = snap.data?.dataOrNull;
        Widget value;
        if (w != null) {
          value = Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(iconFor(w.current.weatherCode), color: AppColors.accent, size: 22),
            const SizedBox(width: 6),
            Text('${w.current.temperatureC.round()}°C', style: t.titleMedium),
          ]);
        } else if (snap.connectionState == ConnectionState.waiting) {
          value = const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2));
        } else {
          value = Text('weather_unavailable_short'.tr, style: t.bodySmall);
        }
        return Row(children: [
          Text('weather'.tr, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(width: 10),
          value,
          const Spacer(),
          Text('$place | ${'today'.tr}', style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
        ]);
      },
    );
  }
}
