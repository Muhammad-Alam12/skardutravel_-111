import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/features/hotels/domain/entities/hotel.dart';

/// Editable list of name + price rows (hotel meal plans and extra services).
class PricedOptionsEditor extends StatefulWidget {
  const PricedOptionsEditor({super.key, required this.title, required this.initial, required this.onChanged, this.hint});

  final String title;
  final String? hint;
  final List<PricedOption> initial;
  final ValueChanged<List<PricedOption>> onChanged;

  @override
  State<PricedOptionsEditor> createState() => _PricedOptionsEditorState();
}

class _Row {
  _Row(String name, String price)
      : name = TextEditingController(text: name),
        price = TextEditingController(text: price);
  final TextEditingController name;
  final TextEditingController price;
}

class _PricedOptionsEditorState extends State<PricedOptionsEditor> {
  late final List<_Row> _rows =
      widget.initial.map((o) => _Row(o.name, o.price == 0 ? '' : o.price.toStringAsFixed(0))).toList();

  @override
  void dispose() {
    for (final r in _rows) {
      r.name.dispose();
      r.price.dispose();
    }
    super.dispose();
  }

  void _emit() => widget.onChanged(_rows
      .where((r) => r.name.text.trim().isNotEmpty)
      .map((r) => PricedOption(r.name.text.trim(), double.tryParse(r.price.text.trim()) ?? 0))
      .toList());

  void _add() => setState(() => _rows.add(_Row('', '')));

  void _remove(_Row r) {
    setState(() => _rows.remove(r));
    r.name.dispose();
    r.price.dispose();
    _emit();
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(widget.title, style: Theme.of(context).textTheme.titleSmall)),
          TextButton.icon(onPressed: _add, icon: const Icon(Icons.add), label: Text('add'.tr)),
        ]),
        if (_rows.isEmpty && widget.hint != null) Text(widget.hint!, style: Theme.of(context).textTheme.bodySmall),
        ..._rows.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(children: [
                Expanded(
                  flex: 3,
                  child: TextField(controller: r.name, onChanged: (_) => _emit(), decoration: InputDecoration(labelText: 'name'.tr, isDense: true)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: r.price,
                    onChanged: (_) => _emit(),
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: '${'price'.tr} (Rs)', isDense: true),
                  ),
                ),
                IconButton(onPressed: () => _remove(r), icon: const Icon(Icons.remove_circle_outline)),
              ]),
            )),
      ]);
}
