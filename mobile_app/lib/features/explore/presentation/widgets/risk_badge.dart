import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/core/widgets/ui_kit.dart';

/// Green / amber / red pill for a delay risk ("low", "medium", "high").
class RiskBadge extends StatelessWidget {
  const RiskBadge(this.risk, {super.key, this.solid = false});
  final String risk;
  final bool solid;

  static Color colorOf(String risk) => switch (risk) {
        'high' => AppColors.danger,
        'medium' => AppColors.warning,
        _ => AppColors.success,
      };

  @override
  Widget build(BuildContext context) => StatusPill('risk_$risk'.tr, color: colorOf(risk), solid: solid);
}
