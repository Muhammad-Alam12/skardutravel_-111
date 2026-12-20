import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/formatters.dart';

import '../../domain/entities/review.dart';
import '../../domain/repositories/feedback_repository.dart';
import '../../domain/usecases/feedback_usecases.dart';

/// Lists reviews for a hotel / driver / tour.
class ReviewsSection extends StatefulWidget {
  const ReviewsSection({super.key, required this.targetType, required this.targetId});
  final String targetType;
  final int targetId;

  @override
  State<ReviewsSection> createState() => _ReviewsSectionState();
}

class _ReviewsSectionState extends State<ReviewsSection> {
  List<Review>? _reviews;

  @override
  void initState() {
    super.initState();
    GetReviews(Get.find<FeedbackRepository>())(ReviewTarget(widget.targetType, widget.targetId)).then((r) {
      if (mounted) setState(() => _reviews = r.dataOrNull ?? const []);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final list = _reviews;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Reviews', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      if (list == null) const LinearProgressIndicator(),
      if (list != null && list.isEmpty) const Text('No reviews yet'),
      if (list != null)
        ...list.take(10).map((r) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(child: Text('${r.rating}')),
              title: Text(r.comment.isEmpty ? '★' * r.rating : r.comment),
              subtitle: Text([
                if (r.userName != null) r.userName!,
                Fmt.date(r.createdAt),
                if (r.reply != null) 'Reply: ${r.reply}',
              ].join(' · ')),
            )),
    ]);
  }
}
