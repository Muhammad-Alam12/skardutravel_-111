import 'package:flutter/material.dart';

/// Tiny markdown renderer for guides: headings, bullet/numbered lists, **bold** and paragraphs.
/// Enough for the admin-written guides without pulling in a markdown package.
class SimpleMarkdown extends StatelessWidget {
  const SimpleMarkdown(this.source, {super.key});
  final String source;

  static final _bold = RegExp(r'\*\*(.+?)\*\*');
  static final _numbered = RegExp(r'^(\d+)[.)]\s+');

  /// Splits `a **b** c` into normal and bold spans.
  static List<TextSpan> inline(String text) {
    final spans = <TextSpan>[];
    var last = 0;
    for (final m in _bold.allMatches(text)) {
      if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
      spans.add(TextSpan(text: m.group(1), style: const TextStyle(fontWeight: FontWeight.w700)));
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last).replaceAll('**', '')));
    return spans;
  }

  /// Removes markdown links `[text](url)` -> `text (url)` and stray `_`/`*` emphasis.
  static String clean(String s) => s
      .replaceAllMapped(RegExp(r'\[([^\]]+)\]\(([^)]+)\)'), (m) => '${m.group(1)} (${m.group(2)})')
      .replaceAllMapped(RegExp(r'(?<!\*)\*(?!\*)([^*]+)(?<!\*)\*(?!\*)'), (m) => m.group(1)!)
      .replaceAll('`', '');

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final children = <Widget>[];
    // some answers arrive with escaped line breaks ("\\n"); bullets may use "•"
    final src = source.replaceAll(r'\n', '\n').replaceAll('\r', '');
    for (final raw in src.split('\n')) {
      final line = clean(raw.trimRight());
      if (line.trim().isEmpty) {
        children.add(const SizedBox(height: 8));
        continue;
      }
      final trimmed = line.trimLeft();
      TextStyle? style = t.bodyMedium;
      var text = trimmed;
      String? bullet;
      if (trimmed.startsWith('### ')) {
        style = t.titleSmall?.copyWith(fontWeight: FontWeight.w700);
        text = trimmed.substring(4);
      } else if (trimmed.startsWith('## ')) {
        style = t.titleMedium?.copyWith(fontWeight: FontWeight.w700);
        text = trimmed.substring(3);
      } else if (trimmed.startsWith('# ')) {
        style = t.titleLarge?.copyWith(fontWeight: FontWeight.w700);
        text = trimmed.substring(2);
      } else if (trimmed.startsWith('- ') || trimmed.startsWith('* ') || trimmed.startsWith('• ')) {
        bullet = '•';
        text = trimmed.substring(2);
      } else if (_numbered.hasMatch(trimmed)) {
        final m = _numbered.firstMatch(trimmed)!;
        bullet = '${m.group(1)}.';
        text = trimmed.substring(m.end);
      }
      final rich = Text.rich(TextSpan(style: style, children: inline(text)));
      children.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: bullet == null
            ? rich
            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 24, child: Text(bullet, style: style)),
                Expanded(child: rich),
              ]),
      ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }
}
