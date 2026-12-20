import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/chat_controller.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final c = Get.find<ChatController>();
  final _text = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final t = _text.text;
    _text.clear();
    c.send(t);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: Column(children: [
        Expanded(
          child: Obx(() {
            if (c.loading.value && c.messages.isEmpty) return const LoadingView();
            if (c.error.value != null && c.messages.isEmpty) return ErrorView(message: c.error.value!, onRetry: c.load);
            if (c.messages.isEmpty) {
              return const EmptyView(message: 'Say salaam! Ask about pickup time, directions or anything else.', icon: Icons.chat_bubble_outline);
            }
            final list = c.messages.reversed.toList();
            return ListView.builder(
              controller: _scroll,
              reverse: true,
              padding: const EdgeInsets.all(12),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final m = list[i];
                final mine = m.senderId == c.myId;
                return Align(
                  alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                  child: Container(
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: mine ? scheme.primaryContainer : scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
                      Text(m.body),
                      const SizedBox(height: 2),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(Fmt.dateTime(m.createdAt), style: Theme.of(context).textTheme.labelSmall),
                        if (mine) ...[
                          const SizedBox(width: 4),
                          Icon(m.pending ? Icons.schedule : (m.isRead ? Icons.done_all : Icons.done), size: 14),
                        ],
                      ]),
                    ]),
                  ),
                );
              },
            );
          }),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  decoration: InputDecoration(hintText: 'type_message'.tr),
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(onPressed: _send, icon: const Icon(Icons.send), tooltip: 'send'.tr),
            ]),
          ),
        ),
      ]),
    );
  }
}
