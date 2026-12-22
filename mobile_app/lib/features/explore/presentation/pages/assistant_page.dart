import 'package:flutter/material.dart';
import 'package:get/get.dart';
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
      appBar: AppBar(title: Row(children: [
        CircleAvatar(radius: 16, backgroundColor: scheme.primary, child: const Icon(Icons.auto_awesome, size: 18, color: Colors.white)),
        const SizedBox(width: 10),
        Text('ask_skardu'.tr),
      ])),
      body: Column(children: [
        Expanded(
          child: Obx(() => ListView(controller: _scroll, padding: const EdgeInsets.all(12), children: [
                for (final l in c.lines) _Bubble(l),
                if (c.thinking.value)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Align(alignment: Alignment.centerLeft, child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
                  ),
                if (c.lines.length <= 1) ...[
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final s in AssistantController.suggestions) ActionChip(label: Text(s), onPressed: () => _send(s)),
                  ]),
                ],
              ])),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(hintText: 'ask_hint'.tr),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(onPressed: _send, icon: const Icon(Icons.send)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.l);
  final ChatLine l;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: l.fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.85),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: l.fromUser ? scheme.primary : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (l.fromUser)
            Text(l.text, style: const TextStyle(color: Colors.white))
          else
            SimpleMarkdown(l.text),
          if (l.actions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final a in l.actions)
                FilledButton.tonal(
                  onPressed: () => Get.toNamed(a.route, arguments: a.arguments),
                  child: Text(a.label),
                ),
            ]),
          ],
        ]),
      ),
    );
  }
}
