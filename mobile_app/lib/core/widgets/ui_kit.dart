import 'package:flutter/material.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';

/// Small shared building blocks of the 1.3 design (pills, dots, round photo buttons, soft cards).

/// Rounded coloured pill: solid (white text) or soft (tinted background, coloured text).
class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, required this.color, this.solid = false, this.icon, this.dense = false});
  final String label;
  final Color color;
  final bool solid;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final fg = solid ? Colors.white : color;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 12, vertical: dense ? 3 : 6),
      decoration: BoxDecoration(
        color: solid ? color : color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: dense ? 12 : 14, color: fg), const SizedBox(width: 4)],
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: dense ? 11 : 13)),
      ]),
    );
  }
}

/// Coloured status dot (road lists).
class StatusDot extends StatelessWidget {
  const StatusDot(this.color, {super.key, this.size = 10});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

/// White round button that floats over a photo (back, heart, share).
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, this.onPressed, this.color, this.tooltip, this.child});
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? color;
  final String? tooltip;

  /// Replaces the icon (e.g. a FavoriteButton).
  final Widget? child;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        elevation: 1,
        child: child ??
            IconButton(
              tooltip: tooltip,
              onPressed: onPressed,
              icon: Icon(icon, color: color ?? Colors.black87),
            ),
      );
}

/// White rounded card with a soft shadow.
class SoftCard extends StatelessWidget {
  const SoftCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.margin, this.onTap, this.radius = AppRadius.lg, this.color});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final body = Padding(padding: padding, child: child);
    return Container(
      margin: margin,
      decoration: AppDecor.card(context, radius: radius, color: color),
      child: onTap == null
          ? body
          : Material(
              type: MaterialType.transparency,
              child: InkWell(borderRadius: BorderRadius.circular(radius), onTap: onTap, child: body),
            ),
    );
  }
}

/// Blue gradient header with rounded bottom corners, used above overlapping cards.
class GradientHeader extends StatelessWidget {
  const GradientHeader({super.key, required this.child, this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 24), this.rounded = true});
  final Widget child;
  final EdgeInsets padding;
  final bool rounded;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      width: double.infinity,
      padding: padding.copyWith(top: padding.top + top),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: rounded ? const BorderRadius.vertical(bottom: Radius.circular(AppRadius.xl + 4)) : null,
      ),
      child: child,
    );
  }
}

/// "Tool" tile: a rounded tinted square with an icon and a label below.
class ToolTile extends StatelessWidget {
  const ToolTile({super.key, required this.icon, required this.label, this.onTap, this.danger = false, this.color});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool danger;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = danger ? AppColors.danger : (color ?? (dark ? scheme.primary : AppColors.primaryDark));
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: onTap,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: AppDecor.tileTint(context, danger: danger),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Icon(icon, color: fg, size: 26),
        ),
        const SizedBox(height: 6),
        Text(label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
