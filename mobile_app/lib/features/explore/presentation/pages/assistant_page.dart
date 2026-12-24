import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/core/widgets/simple_markdown.dart';

import '../controllers/explore_controllers.dart';

/// "Ask Skardu": chat with a travel assistant that knows the app's places, roads, flights, permits and hotels.
class AssistantPage extends StatefulWidget {
  const AssistantPage({super.key});

  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  final c = Get.find<AssistantController>();
  final _text = TextEditingController();
  final _scroll = ScrollController();
  Worker? _w;

  @override
  void initState() {
    super.initState();
    _w = ever(c.lines, (_) => WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scroll.hasClients) {
            _scroll.animateTo(_scroll.position.maxScrollExtent + 200,
                duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
          }
        }));
  }

  @override
  void dispose() {
    _w?.dispose();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send([String? v]) {
    c.send(v ?? _text.text);
    _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppDecor.tileTint(context),
            child: Icon(Icons.auto_awesome, size: 20, color: scheme.primary),
          ),
          const SizedBox(width: 10),
          Text('ask_skardu'.tr, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w500)),
        ]),
        actions: [
          IconButton(tooltip: 'new_chat'.tr, onPressed: c.clear, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: Obx(() => ListView(controller: _scroll, padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), children: [
                for (final l in c.lines) _Bubble(l, onRetry: l.retryQuestion == null ? null : () => c.retry(l)),
                if (c.thinking.value) const _Typing(),
              ])),
        ),
        // suggestion chips, two scrollable rows
        SizedBox(
          height: 92,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final row in [
                AssistantController.suggestions.where((s) => AssistantController.suggestions.indexOf(s).isEven),
                AssistantController.suggestions.where((s) => AssistantController.suggestions.indexOf(s).isOdd),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [
                    for (final s in row)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(s),
                          backgroundColor: Theme.of(context).cardTheme.color,
                          onPressed: () => _send(s),
                        ),
                      ),
                  ]),
                ),
            ]),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 12, 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: 'ask_hint'.tr,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      borderSide: BorderSide(color: scheme.outline),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 52,
                height: 52,
                child: IconButton.filled(
                  tooltip: 'send'.tr,
                  onPressed: _send,
                  icon: const Icon(Icons.send_outlined),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Typing extends StatelessWidget {
  const _Typing();

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      );
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.l, {this.onRetry});
  final ChatLine l;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final user = l.fromUser;
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * (user ? 0.72 : 0.82)),
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: user ? AppColors.primary : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(AppRadius.lg),
            topRight: const Radius.circular(AppRadius.lg),
            bottomLeft: Radius.circular(user ? AppRadius.lg : 6),
            bottomRight: Radius.circular(user ? 6 : AppRadius.lg),
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          if (user)
            Text(l.text, style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.35))
          else
            SimpleMarkdown(l.text),
          if (onRetry != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: FilledButton.tonalIcon(
                key: const Key('assistant_retry'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(42)),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text('retry'.tr),
              ),
            ),
          if (l.actions.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final a in l.actions)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(42)),
                  onPressed: () => Get.toNamed(a.route, arguments: a.arguments),
                  child: Text(a.label),
                ),
              ),
          ],
        ]),
      ),
    );
  }
}
