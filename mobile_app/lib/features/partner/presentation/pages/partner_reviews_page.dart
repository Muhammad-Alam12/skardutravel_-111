import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/feedback/domain/entities/review.dart';

import '../controllers/partner_reviews_controller.dart';

/// Reviews on the partner's hotels / tours / rides, with a reply to each.
class PartnerReviewsPage extends GetView<PartnerReviewsController> {
  const PartnerReviewsPage({super.key});

  static void openReply(PartnerReviewsController c, Review r) {
    final text = TextEditingController(text: r.reply ?? '');
    final saving = false.obs;
    Get.dialog(AlertDialog(
      title: Text(r.reply == null ? 'reply'.tr : 'edit_reply'.tr),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (r.comment.isNotEmpty) Text('“${r.comment}”', style: const TextStyle(fontStyle: FontStyle.italic)),
        const SizedBox(height: 12),
        TextField(
          key: const Key('reply_text'),
          controller: text,
          autofocus: true,
          minLines: 2,
          maxLines: 5,
          decoration: const InputDecoration(hintText: 'Thank the guest or answer their point'),
        ),
      ]),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        Obx(() => FilledButton(
              onPressed: saving.value
                  ? null
                  : () async {
                      saving.value = true;
                      final ok = await c.reply(r, text.text);
                      saving.value = false;
                      if (ok) Get.back();
                    },
              child: Text('send'.tr),
            )),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('reviews_replies'.tr)),
        body: Column(children: [
          Obx(() {
            final targets = controller.targets;
            if (targets.length < 2) return const SizedBox.shrink();
            final sel = controller.selected.value?.key;
            return SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                children: [
                  for (final t in targets)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(label: Text(t.name), selected: t.key == sel, onSelected: (_) => controller.select(t)),
                    ),
                ],
              ),
            );
          }),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ApiCache.forceNetwork(controller.loadTargets),
              child: Obx(() {
                if (controller.targets.isEmpty) {
                  if (controller.loadingTargets.value) return const LoadingView();
                  if (controller.error.value != null) return ErrorView(message: controller.error.value!, onRetry: controller.loadTargets);
                  return ListView(children: [
                    const SizedBox(height: 80),
                    EmptyView(icon: Icons.storefront_outlined, message: 'no_listings'.tr),
                  ]);
                }
                final list = controller.reviews;
                if (list.isEmpty && controller.loadingReviews.value) return const LoadingView();
                if (list.isEmpty) {
                  return ListView(children: [
                    const SizedBox(height: 80),
                    EmptyView(
                      icon: Icons.rate_review_outlined,
                      message: 'no_reviews'.tr,
                      actionLabel: 'refresh'.tr,
                      onAction: controller.loadReviews,
                    ),
                  ]);
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                  itemCount: list.length,
                  itemBuilder: (_, i) => PartnerReviewCard(review: list[i], onReply: () => openReply(controller, list[i])),
                );
              }),
            ),
          ),
        ]),
      );
}

class PartnerReviewCard extends StatelessWidget {
  const PartnerReviewCard({super.key, required this.review, required this.onReply});
  final Review review;
  final VoidCallback onReply;

  @override
  Widget build(BuildContext context) {
    final r = review;
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final answered = r.reply != null && r.reply!.isNotEmpty;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(r.userName ?? 'Traveler', style: t.titleSmall)),
            for (var i = 1; i <= 5; i++)
              Icon(i <= r.rating ? Icons.star_rounded : Icons.star_outline_rounded, size: 16, color: Colors.amber),
          ]),
          Text(Fmt.date(r.createdAt), style: t.bodySmall),
          if (r.comment.isNotEmpty) ...[const SizedBox(height: 6), Text(r.comment)],
          if (answered) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(10)),
              child: Text('↳ ${r.reply}'),
            ),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: answered
                ? TextButton.icon(onPressed: onReply, icon: const Icon(Icons.edit, size: 16), label: Text('edit_reply'.tr))
                : FilledButton.tonalIcon(onPressed: onReply, icon: const Icon(Icons.reply, size: 18), label: Text('reply'.tr)),
          ),
        ]),
      ),
    );
  }
}
