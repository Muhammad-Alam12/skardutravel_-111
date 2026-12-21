import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/flavor.dart';
import 'package:skardu_travel/core/constants/app_strings.dart';
import 'package:skardu_travel/core/widgets/admin_badge.dart';
import 'package:skardu_travel/core/widgets/server_waking_banner.dart';

import '../controllers/splash_controller.dart';

class SplashPage extends GetView<SplashController> {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    controller; // make sure the controller is created
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.primary,
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(AppFlavor.isAdmin ? Icons.admin_panel_settings_rounded : Icons.terrain_rounded, size: 88, color: scheme.onPrimary),
          const SizedBox(height: 16),
          Text(AppFlavor.appName,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: scheme.onPrimary, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          if (AppFlavor.isAdmin)
            const AdminBadge()
          else
            Text(AppStrings.tagline, style: TextStyle(color: scheme.onPrimary.withValues(alpha: 0.85))),
          const SizedBox(height: 32),
          CircularProgressIndicator(color: scheme.onPrimary),
          const ServerWakingBanner(inline: true),
        ]),
      ),
    );
  }
}
