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
        if (w == null) return ErrorView(message: controller.error.value ?? 'No weather data', onRetry: controller.load);
        return RefreshIndicator(
          onRefresh: () => ApiCache.forceNetwork(controller.load),
          child: ListView(padding: const EdgeInsets.all(12), children: [
            Text(controller.placeLabel.value, style: Theme.of(context).textTheme.titleMedium),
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
