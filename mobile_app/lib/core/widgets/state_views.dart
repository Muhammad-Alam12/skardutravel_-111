import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import 'skeleton.dart';

/// Loading state: a shimmering skeleton of the content instead of a lone spinner.
/// Use [LoadingView.spinner] for small inline waits.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.hero = false}) : spinner = false;
  const LoadingView.spinner({super.key})
      : spinner = true,
        hero = false;

  final bool spinner;
  final bool hero;

  @override
  Widget build(BuildContext context) => spinner
      ? const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
      : SkeletonList(hero: hero);
}

/// Empty state: icon + message, and an optional action (e.g. "Add hotel", "Refresh").
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    this.message = AppStrings.nothingHere,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: scheme.surfaceContainerHighest,
            child: Icon(icon, size: 36, color: scheme.outline),
          ),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ]),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.error_outline, size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              FilledButton.tonal(onPressed: onRetry, child: const Text(AppStrings.retry)),
            ],
          ]),
        ),
      );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 8, 8),
        child: Row(children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ]),
      );
}

class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.rating, this.count});

  final double rating;
  final int? count;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.star_rounded, size: 18, color: Colors.amber),
        const SizedBox(width: 2),
        Text(rating.toStringAsFixed(1)),
        if (count != null) Text(' ($count)', style: Theme.of(context).textTheme.bodySmall),
      ]);
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final String status;

  static Color colorFor(String s) {
    switch (s) {
      case 'open':
      case 'confirmed':
      case 'approved':
      case 'completed':
      case 'checked_in':
      case 'paid':
      case 'accepted':
      case 'resolved':
      case 'refunded':
      case 'handled':
        return Colors.green;
      case 'partial':
      case 'pending':
      case 'queued':
        return Colors.orange;
      case 'snow':
        return Colors.blue;
      default:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = colorFor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(status.replaceAll('_', ' ').toUpperCase(),
          style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}
