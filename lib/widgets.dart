import 'package:flutter/material.dart';
import 'util.dart';

Widget card({required Widget child, VoidCallback? onTap, EdgeInsets pad = const EdgeInsets.all(14)}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: C.border),
      boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 6, offset: Offset(0, 2))],
    ),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(borderRadius: BorderRadius.circular(14), onTap: onTap, child: Padding(padding: pad, child: child)),
    ),
  );
}

Widget tag(String t, Color c) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.withOpacity(.12), borderRadius: BorderRadius.circular(20)),
      child: Text(t, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
    );

Widget h(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(2, 8, 2, 8),
      child: Text(t, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: C.text)),
    );

Widget emptyState(IconData i, String msg, String label, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(i, size: 48, color: C.slate),
        const SizedBox(height: 12),
        Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: C.slate)),
        const SizedBox(height: 16),
        FilledButton.icon(onPressed: onTap, icon: const Icon(Icons.add), label: Text(label)),
      ]),
    );

Future<T?> sheet<T>(BuildContext c, String title, Widget body) => showModalBottomSheet<T>(
      context: c,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: C.peacock))),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
            ]),
            const SizedBox(height: 8),
            body,
          ]),
        ),
      ),
    );

Widget tf(TextEditingController c, String label, {TextInputType? kb, int lines = 1, String? prefix}) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        keyboardType: kb,
        maxLines: lines,
        decoration: InputDecoration(labelText: label, prefixText: prefix, border: const OutlineInputBorder()),
      ),
    );

Widget dd<T>(String label, T? value, List<DropdownMenuItem<T>> items, ValueChanged<T?> on) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<T>(
        value: value,
        items: items,
        onChanged: on,
        isExpanded: true,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      ),
    );

class DateTile extends StatelessWidget {
  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onPick;
  const DateTile(this.label, this.value, this.onPick, {super.key});
  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: () async {
            final p = await showDatePicker(context: c, initialDate: value, firstDate: DateTime(2000), lastDate: DateTime(2100));
            if (p != null) onPick(p);
          },
          child: InputDecorator(
            decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), suffixIcon: const Icon(Icons.calendar_today, size: 18)),
            child: Text(fmt(value)),
          ),
        ),
      );
}

class TimeTile extends StatelessWidget {
  final String label;
  final String value;
  final ValueChanged<String> onPick;
  const TimeTile(this.label, this.value, this.onPick, {super.key});
  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: () async {
            final p = value.split(':').map(int.parse).toList();
            final t = await showTimePicker(context: c, initialTime: TimeOfDay(hour: p[0], minute: p[1]));
            if (t != null) onPick('${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
          },
          child: InputDecorator(
            decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), suffixIcon: const Icon(Icons.access_time, size: 18)),
            child: Text(t12(value)),
          ),
        ),
      );
}

Future<bool> confirm(BuildContext c, String msg, {String ok = 'Delete'}) async =>
    await showDialog<bool>(
      context: c,
      builder: (ctx) => AlertDialog(
        content: Text(msg),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ok, style: const TextStyle(color: C.red))),
        ],
      ),
    ) ??
    false;

void snack(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

Future<String?> pickOne(BuildContext c, String title, List<(String, String)> opts) => showDialog<String>(
      context: c,
      builder: (ctx) => SimpleDialog(
        title: Text(title),
        children: [for (final o in opts) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, o.$1), child: Text(o.$2))],
      ),
    );
