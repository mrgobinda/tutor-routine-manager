import 'package:flutter/material.dart';
import 'batches.dart';
import 'forms.dart';
import 'state.dart';
import 'util.dart';
import 'widgets.dart';

class TodayTab extends StatelessWidget {
  final AppState s;
  const TodayTab(this.s, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final now = DateTime.now();
          final tm = DateTime(now.year, now.month, now.day + 1);
          final items = <(String, Widget)>[
            for (final b in s.batchesOn(now)) (b['start'] as String, _batchCard(context, b, now)),
            for (final r in s.remindersOn(now)) (r['time'] as String, _remCard(r, now)),
          ]..sort((a, b) => a.$1.compareTo(b.$1));
          return ListView(padding: const EdgeInsets.all(12), children: [
            _checklist(context),
            _tomorrow(context, tm),
            h("Today's Timeline"),
            if (items.isEmpty)
              Center(
                child: s.col('batches').isEmpty
                    ? emptyState(Icons.event_available, 'Nothing scheduled today.\nStart by adding your first batch.', 'Add Batch', () => BatchForm.open(context, s))
                    : emptyState(Icons.event_available, 'Nothing scheduled today.', 'Add Reminder', () => ReminderForm.open(context, s)),
              )
            else
              ...items.map((e) => e.$2),
          ]);
        },
      );

  Widget _checklist(BuildContext c) {
    final items = s.checklist;
    final today = ymd(DateTime.now());
    return card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.checklist, color: C.peacock),
          const SizedBox(width: 8),
          const Expanded(child: Text('Before Leaving', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
          TextButton.icon(
            onPressed: () => ChecklistEditor.open(c, s),
            icon: Icon(items.isEmpty ? Icons.add : Icons.edit, size: 18),
            label: Text(items.isEmpty ? 'Add' : 'Edit'),
          ),
        ]),
        if (items.isEmpty)
          const Text('Add things to carry: markers, question papers, charger…', style: TextStyle(color: C.slate))
        else
          for (final i in items)
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: i['checkedDate'] == today,
              title: Text(i['title'] ?? '', style: TextStyle(decoration: i['checkedDate'] == today ? TextDecoration.lineThrough : null)),
              onChanged: (v) {
                i['checkedDate'] = v == true ? today : null;
                s.save('beforeLeavingItems', i);
              },
            ),
      ]),
    );
  }

  Widget _tomorrow(BuildContext c, DateTime tm) {
    final bs = s.batchesOn(tm), ns = s.notesOn(tm), rs = s.remindersOn(tm);
    final empty = bs.isEmpty && ns.isEmpty && rs.isEmpty;
    return card(
      pad: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(c).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: true,
          leading: const Icon(Icons.push_pin, color: C.peacock),
          title: const Text("Tomorrow's Action Queue", style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(fmt(tm)),
          children: [
            if (empty) const ListTile(dense: true, title: Text('Nothing scheduled for tomorrow', style: TextStyle(color: C.slate))),
            for (final b in bs)
              ListTile(dense: true, leading: const Icon(Icons.school, color: C.green, size: 20), title: Text(b['name']), subtitle: Text('${t12(b['start'])} – ${t12(b['end'])}')),
            for (final n in ns)
              ListTile(
                dense: true,
                leading: Icon(n['type'] == 'exam' ? Icons.quiz : Icons.sticky_note_2, color: C.peacock, size: 20),
                title: Text(n['text']),
                subtitle: Text('${s.batch(n['batchId'])?['name'] ?? ''} • ${noteTypes[n['type']]}'),
              ),
            for (final r in rs)
              ListTile(dense: true, leading: const Icon(Icons.notifications_active, color: C.peacock, size: 20), title: Text(r['title']), subtitle: Text(t12(r['time']))),
          ],
        ),
      ),
    );
  }

  Widget _batchCard(BuildContext c, M b, DateTime now) {
    final notes = s.notesOn(now).where((n) => n['batchId'] == b['id']).toList();
    return card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          tag('Tuition', C.green),
          const Spacer(),
          Text('${t12(b['start'])} – ${t12(b['end'])}', style: const TextStyle(color: C.slate, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 8),
        Text(b['name'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        Text([b['grade'], b['location']].where((e) => (e ?? '').toString().isNotEmpty).join(' • '), style: const TextStyle(color: C.slate)),
        for (final n in notes)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(children: [
              Icon(n['type'] == 'exam' ? Icons.quiz : Icons.sticky_note_2, size: 16, color: C.peacock),
              const SizedBox(width: 6),
              Expanded(child: Text(n['text'])),
            ]),
          ),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 6, children: [
          OutlinedButton.icon(
            onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => BatchDetail(s, b['id'], tab: 1))),
            icon: const Icon(Icons.fact_check, size: 18),
            label: const Text('Attendance'),
          ),
          OutlinedButton.icon(
            onPressed: () => NoteForm.open(c, s, batchId: b['id'], types: const ['next', 'exam']),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Next Class Note'),
          ),
        ]),
      ]),
    );
  }

  Widget _remCard(M r, DateTime now) {
    final done = s.isDone(r, now);
    return card(
      child: Row(children: [
        IconButton(
          icon: Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, color: done ? C.green : C.slate, size: 28),
          onPressed: () => s.toggleDone(r, now),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r['title'], style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, decoration: done ? TextDecoration.lineThrough : null)),
            Text('${t12(r['time'])} • ${r['category']}${r['priority'] == 'High' ? ' • High' : ''}', style: const TextStyle(color: C.slate)),
          ]),
        ),
        tag('Reminder', C.peacock),
      ]),
    );
  }
}
