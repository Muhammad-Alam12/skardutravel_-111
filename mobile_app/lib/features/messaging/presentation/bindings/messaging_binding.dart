import 'package:get/get.dart';
import 'package:skardu_travel/core/network/realtime_service.dart';
import 'package:skardu_travel/core/offline/offline_queue.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';

import '../../domain/repositories/messaging_repository.dart';
import '../../domain/usecases/messaging_usecases.dart';
import '../controllers/chat_controller.dart';
import '../controllers/notifications_controller.dart';

class ChatBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<MessagingRepository>();
    Get.lazyPut(() => ChatController(
          GetChatHistory(repo),
          SendChatMessage(repo),
          Get.find<SessionController>(),
          Get.find<RealtimeService>(),
          Get.find<OfflineQueueService>(),
        ));
  }
}

class NotificationsBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<MessagingRepository>();
    Get.lazyPut(() => NotificationsController(GetNotifications(repo), repo, Get.find<RealtimeService>()));
  }
}

class ConversationsBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => ConversationsController(GetConversations(Get.find<MessagingRepository>())));
}
