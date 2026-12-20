import 'package:flutter/material.dart';

/// Shows trust badges such as verified, superhost, top_guide.
class BadgeChips extends StatelessWidget {
  const BadgeChips(this.badges, {super.key});

  final List<String> badges;

  static IconData _icon(String b) {
    switch (b) {
      case 'verified':
        return Icons.verified;
      case 'superhost':
        return Icons.workspace_premium;
      case 'top_guide':
        return Icons.hiking;
      default:
        return Icons.military_tech;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (badges.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: badges
          .map((b) => Chip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(_icon(b), size: 16, color: Theme.of(context).colorScheme.primary),
                label: Text(b.replaceAll('_', ' '), style: const TextStyle(fontSize: 12)),
              ))
          .toList(),
    );
  }
}
