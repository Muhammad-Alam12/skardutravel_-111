import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/places/presentation/widgets/weather_summary.dart';

import '../controllers/safety_controllers.dart';

class WeatherPage extends GetView<WeatherController> {
  const WeatherPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('weather'.tr)),
      body: Obx(() {
        final w = controller.weather.value;
        if (controller.loading.value && w == null) return const LoadingView();
        if (w == null) return WeatherUnavailableView(onRetry: controller.load);
        return RefreshIndicator(
          onRefresh: () => ApiCache.forceNetwork(controller.load),
          child: ListView(padding: const EdgeInsets.all(12), children: [
            Text(controller.placeLabel.value, style: Theme.of(context).textTheme.titleMedium),
            if (w.stale)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('weather_saved_copy'.tr, style: const TextStyle(color: Colors.orange)),
              ),
            const SizedBox(height: 8),
            WeatherSummary(w, days: 7),
            const SizedBox(height: 8),
            const Text('Mountain weather changes fast. Before crossing Deosai, Babusar or Khunjerab, check Road status and carry warm clothes.'),
          ]),
        );
      }),
    );
  }
}

/// Friendly "Weather unavailable, tap to retry" (instead of a raw server error).
class WeatherUnavailableView extends StatelessWidget {
  const WeatherUnavailableView({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: InkWell(
          key: const Key('weather_retry'),
          borderRadius: BorderRadius.circular(20),
          onTap: onRetry,
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.cloud_off_outlined, size: 56, color: Theme.of(context).colorScheme.outline),
              const SizedBox(height: 12),
              Text('weather_unavailable'.tr, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text('tap_to_retry'.tr, style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
        ),
      );
}
