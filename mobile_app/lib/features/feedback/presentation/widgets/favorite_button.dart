import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../domain/repositories/feedback_repository.dart';
import '../controllers/favorites_controller.dart';

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.itemType, required this.itemId});
  final String itemType;
  final int itemId;

  @override
  Widget build(BuildContext context) {
    final c = Get.isRegistered<FavoritesController>()
        ? Get.find<FavoritesController>()
        : Get.put(FavoritesController(Get.find<FeedbackRepository>()), permanent: true);
    c.ensureLoaded();
    return Obx(() {
      final fav = c.isFav(itemType, itemId);
      return IconButton(
        icon: Icon(fav ? Icons.favorite : Icons.favorite_border, color: fav ? Colors.red : null),
        onPressed: () => c.toggle(itemType, itemId),
      );
    });
  }
}
