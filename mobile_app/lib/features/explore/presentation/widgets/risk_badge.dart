import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Green / amber / red pill for a delay risk ("low", "medium", "high").
class RiskBadge extends StatelessWidget {
  const RiskBadge(this.risk, {super.key});
  final String risk;

  static Color colorOf(String risk) => switch (risk) {
        'high' => const Color(0xFFC62828),
        'medium' => const Color(0xFFEF6C00),
        _ => const Color(0xFF2E7D32),
      };

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: colorOf(risk).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
        child: Text('risk_$risk'.tr,
            style: TextStyle(color: colorOf(risk), fontWeight: FontWeight.w700, fontSize: 12)),
      );
}
