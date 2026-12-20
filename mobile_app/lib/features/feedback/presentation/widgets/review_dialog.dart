import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/widgets/snack.dart';

import '../../domain/repositories/feedback_repository.dart';
import '../../domain/usecases/feedback_usecases.dart';

class ReviewDialog {
  ReviewDialog._();

  static void show(int bookingId) {
    final rating = 5.obs;
    final comment = TextEditingController();
    Get.dialog(AlertDialog(
      title: const Text('Rate your experience'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Obx(() => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                  5,
                  (i) => IconButton(
                        onPressed: () => rating.value = i + 1,
                        icon: Icon(i < rating.value ? Icons.star_rounded : Icons.star_border_rounded, color: Colors.amber, size: 32),
                      )),
            )),
        TextField(controller: comment, maxLines: 3, decoration: const InputDecoration(labelText: 'Comment')),
      ]),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            final r = await AddReview(Get.find<FeedbackRepository>())(NewReview(bookingId, rating.value, comment.text.trim()));
            r.fold((f) => Snack.error(f.message), (_) {
              Get.back();
              Snack.ok('Thanks for your review!');
            });
          },
          child: const Text('Submit'),
        ),
      ],
    ));
  }
}
