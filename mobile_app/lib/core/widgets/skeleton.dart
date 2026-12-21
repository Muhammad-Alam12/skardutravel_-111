import 'package:flutter/material.dart';

/// Shimmering grey block used while content loads (no extra package needed).
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.height, this.width, this.radius = 12});

  final double? height;
  final double? width;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final a = scheme.surfaceContainerHighest;
    final b = scheme.surfaceContainerLow;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          color: Color.lerp(a, b, _c.value),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

/// A card-shaped placeholder: picture on the left, two text lines.
class SkeletonTile extends StatelessWidget {
  const SkeletonTile({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Skeleton(width: 64, height: 64),
          SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Skeleton(height: 14, width: 180, radius: 6),
              SizedBox(height: 8),
              Skeleton(height: 12, radius: 6),
              SizedBox(height: 6),
              Skeleton(height: 12, width: 120, radius: 6),
            ]),
          ),
        ]),
      );
}

/// Skeleton list that fits wherever a spinner used to be: scrollable when it has a bounded height,
/// a short fixed column otherwise (e.g. inside another list).
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 6, this.hero = false});

  final int count;

  /// Adds a large picture block on top (detail screens).
  final bool hero;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final children = [
          if (hero) ...[const Skeleton(height: 200), const SizedBox(height: 16)],
          for (var i = 0; i < count; i++) const SkeletonTile(),
        ];
        if (!c.hasBoundedHeight) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, children: children.take(hero ? 4 : 3).toList()),
          );
        }
        return ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: children,
        );
      });
}
