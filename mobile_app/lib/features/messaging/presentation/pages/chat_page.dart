import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/core/widgets/skeleton.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/message.dart';
import '../controllers/chat_controller.dart';

/// Booking chat: own messages in blue on the right, everyone else in grey on the left (with their name).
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
    if (t.trim().isEmpty) return;
    _text.clear();
    c.send(t);
    if (_scroll.hasClients) _scroll.animateTo(0, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
  }

  static String stamp(DateTime? d) {
    if (d == null) return '';
    final l = d.toLocal();
    final now = DateTime.now();
    final sameDay = l.year == now.year && l.month == now.month && l.day == now.day;
    return sameDay ? DateFormat('HH:mm').format(l) : DateFormat('d MMM, HH:mm').format(l);
  }

  static String roleLabel(String? role) => switch (role) {
        'support' || 'admin' => 'role_team'.tr,
        'host' => 'role_host'.tr,
        'driver' => 'role_driver'.tr,
        'guide' => 'role_guide'.tr,
        _ => '',
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppDecor.tileTint(context),
            child: Icon(Icons.forum_outlined, size: 20, color: scheme.primary),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
        actions: [IconButton(tooltip: 'retry'.tr, onPressed: c.load, icon: const Icon(Icons.refresh))],
      ),
      body: Column(children: [
        Expanded(
          child: Obx(() {
            if (c.loading.value && c.messages.isEmpty) {
              return ListView(padding: const EdgeInsets.all(16), children: const [
                Align(alignment: Alignment.centerLeft, child: Skeleton(width: 220, height: 56, radius: AppRadius.lg)),
                SizedBox(height: 10),
                Align(alignment: Alignment.centerRight, child: Skeleton(width: 180, height: 44, radius: AppRadius.lg)),
                SizedBox(height: 10),
                Align(alignment: Alignment.centerLeft, child: Skeleton(width: 240, height: 56, radius: AppRadius.lg)),
              ]);
            }
            if (c.error.value != null && c.messages.isEmpty) {
              return ErrorView(message: c.error.value!, onRetry: c.load);
            }
            final list = c.messages.reversed.toList();
            return RefreshIndicator(
              onRefresh: c.load,
              child: list.isEmpty
                  ? ListView(children: [
                      EmptyView(message: 'chat_empty'.tr, icon: Icons.chat_bubble_outline),
                    ])
                  : ListView.builder(
                      controller: _scroll,
                      reverse: true, // newest at the bottom, list starts there
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final m = list[i];
                        final mine = m.senderId == c.myId && c.myId != 0;
                        return _Bubble(m: m, mine: mine, onRetry: m.failed ? () => c.retry(m) : null);
                      },
                    ),
            );
          }),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 12, 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: TextField(
                  key: const Key('chat_input'),
                  controller: _text,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  decoration: InputDecoration(
                    hintText: 'type_message'.tr,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      borderSide: BorderSide(color: scheme.outline),
                    ),
                  ),
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 52,
                height: 52,
                child: IconButton.filled(
                  key: const Key('chat_send'),
                  onPressed: _send,
                  icon: const Icon(Icons.send_outlined),
                  tooltip: 'send'.tr,
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.m, required this.mine, this.onRetry});
  final ChatMessage m;
  final bool mine;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final fg = mine ? Colors.white : scheme.onSurface;
    final meta = mine ? Colors.white70 : scheme.onSurfaceVariant;
    final who = [if (m.senderName != null) m.senderName!, _ChatPageState.roleLabel(m.senderRole)]
        .where((s) => s.isNotEmpty)
        .join(' · ');
    IconData? status;
    if (mine) {
      status = m.failed
          ? Icons.error_outline
          : m.pending
              ? Icons.schedule
              : (m.isRead ? Icons.done_all : Icons.done);
    }
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: GestureDetector(
        onTap: onRetry,
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            color: m.failed
                ? AppColors.dangerSoft
                : mine
                    ? AppColors.primary
                    : (m.fromStaff ? AppColors.accent.withValues(alpha: 0.18) : scheme.surfaceContainerHighest),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(AppRadius.lg),
              topRight: const Radius.circular(AppRadius.lg),
              bottomLeft: Radius.circular(mine ? AppRadius.lg : 6),
              bottomRight: Radius.circular(mine ? 6 : AppRadius.lg),
            ),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            if (!mine && who.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(who, style: t.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: scheme.primary)),
              ),
            Text(m.body, style: TextStyle(color: m.failed ? Colors.black87 : fg, fontSize: 15, height: 1.3)),
            const SizedBox(height: 4),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text(
                m.failed
                    ? 'chat_failed_retry'.tr
                    : m.pending
                        ? 'sending'.tr
                        : _ChatPageState.stamp(m.createdAt),
                style: t.labelSmall?.copyWith(color: m.failed ? AppColors.danger : meta),
              ),
              if (status != null) ...[
                const SizedBox(width: 4),
                Icon(status, size: 14, color: m.failed ? AppColors.danger : meta),
              ],
            ]),
          ]),
        ),
      ),
    );
  }
}
