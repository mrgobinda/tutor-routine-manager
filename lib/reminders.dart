import 'package:flutter/material.dart';
import 'forms.dart';
import 'state.dart';
import 'util.dart';
import 'widgets.dart';

class RemindersTab extends StatefulWidget {
  final AppState s;
  const RemindersTab(this.s, {super.key});
  @override
  State<RemindersTab> createState() => _RemindersTabState();
}

class _RemindersTabState extends State<RemindersTab> {
  AppState get s => widget.s;
  String filter = 'Today';
  String cat = 'All';

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: s, builder: (c, _) => _body(c));

  Widget _body(BuildContext c) {
    final now = dayOnly(DateTime.now());
    final today = ymd(now);
    var l = <M>[];
    switch (filter) {
      case 'Today':
        l = s.remindersOn(now);
        break;
      case 'Upcoming':
        l = s.col('reminders').where((r) => (r['recur'] ?? 'One-time') == 'One-time' && r['done'] != true && (r['date'] as String).compareTo(today) > 0).toList();
        break;
      case 'Recurring':
        l = s.col('reminders').where((r) => (r['recur'] ?? 'One-time') != 'One-time').toList();
        break;
      default:
        l = s.col('reminders').where((r) => (r['recur'] ?? 'One-time') == 'One-time' && r['done'] == true).toList();
    }
    if (cat != 'All') l = l.where((r) => r['category'] == cat).toList();
    l.sort((a, b) => '${a['date']} ${a['time']}'.compareTo('${b['date']} ${b['time']}'));
    return ListView(padding: const EdgeInsets.all(12), children: [
      Row(children: [
        Expanded(child: FilledButton.icon(onPressed: () => ReminderForm.open(c, s), icon: const Icon(Icons.add), label: const Text('Add Reminder'))),
        const SizedBox(width: 8),
        SizedBox(
          width: 140,
          child: DropdownButtonFormField<String>(
            value: cat,
            isExpanded: true,
            decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
            items: [for (final x in ['All', ...cats]) DropdownMenuItem(value: x, child: Text(x))],
            onChanged: (v) => setState(() => cat = v!),
          ),
        ),
      ]),
      const SizedBox(height: 8),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final f in const ['Today', 'Upcoming', 'Recurring', 'Completed'])
            Padding(padding: const EdgeInsets.only(right: 6), child: ChoiceChip(label: Text(f), selected: filter == f, onSelected: (_) => setState(() => filter = f))),
        ]),
      ),
      const SizedBox(height: 8),
      if (l.isEmpty)
        Center(child: emptyState(Icons.notifications_none, s.col('reminders').isEmpty ? 'No reminders yet.' : 'No $filter reminders.', 'Add Reminder', () => ReminderForm.open(c, s))),
      for (final r in l) _card(c, r, filter == 'Today' || filter == 'Recurring' ? now : pd(r['date'])),
    ]);
  }

  Widget _card(BuildContext c, M r, DateTime day) {
    final done = s.isDone(r, day);
    final rec = (r['recur'] ?? 'One-time') != 'One-time';
    return card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(r['title'], style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, decoration: done ? TextDecoration.lineThrough : null))),
          if (r['priority'] == 'High') tag('High', C.red),
        ]),
        const SizedBox(height: 4),
        Text('${fmtS(r['date'])} • ${t12(r['time'])}', style: const TextStyle(color: C.slate)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, children: [tag(r['category'], C.peacock), if (rec) tag(r['recur'], C.green)]),
        const SizedBox(height: 4),
        Row(children: [
          TextButton.icon(
            onPressed: () => s.toggleDone(r, day),
            icon: Icon(done ? Icons.undo : Icons.check_circle_outline, size: 18, color: C.green),
            label: Text(done ? 'Undo' : 'Complete', style: const TextStyle(color: C.green)),
          ),
          PopupMenuButton<String>(
            tooltip: 'Snooze',
            onSelected: (v) => s.snooze(r, day, tomorrow: v == 't'),
            itemBuilder: (_) => const [PopupMenuItem(value: 'h', child: Text('Snooze +1 hr')), PopupMenuItem(value: 't', child: Text('Snooze to tomorrow'))],
            child: const Padding(padding: EdgeInsets.all(8), child: Row(children: [Icon(Icons.snooze, size: 18, color: C.peacock), SizedBox(width: 4), Text('Snooze', style: TextStyle(color: C.peacock))])),
          ),
          const Spacer(),
          IconButton(icon: const Icon(Icons.edit_outlined, size: 20), onPressed: () => ReminderForm.open(c, s, initial: r)),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20, color: C.red),
            onPressed: () async {
              if (await confirm(c, 'Delete "${r['title']}"?')) s.remove('reminders', r['id']);
            },
          ),
        ]),
      ]),
    );
  }
}
