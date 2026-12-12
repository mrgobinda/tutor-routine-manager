import 'package:flutter/material.dart';
import 'forms.dart';
import 'state.dart';
import 'util.dart';
import 'widgets.dart';

class CalendarTab extends StatefulWidget {
  final AppState s;
  const CalendarTab(this.s, {super.key});
  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  AppState get s => widget.s;
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime sel = dayOnly(DateTime.now());

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: s, builder: (c, _) => _body(c));

  Widget _body(BuildContext c) {
    final today = dayOnly(DateTime.now());
    final lead = month.weekday % 7; // Sunday-first
    final dim = DateTime(month.year, month.month + 1, 0).day;
    final rows = ((lead + dim) / 7).ceil();
    return ListView(padding: const EdgeInsets.all(12), children: [
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.border)),
        child: Column(children: [
          Row(children: [
            IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => setState(() => month = DateTime(month.year, month.month - 1, 1))),
            Expanded(
              child: Text(mlabel(mkey(month)).replaceFirst(RegExp(r'^\w+'), _monthName(month.month)),
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: C.text)),
            ),
            IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => setState(() => month = DateTime(month.year, month.month + 1, 1))),
            TextButton(
              onPressed: () => setState(() {
                month = DateTime(today.year, today.month, 1);
                sel = today;
              }),
              child: const Text('Today'),
            ),
          ]),
          Row(children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Center(
                  child: Text(['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'][i],
                      style: TextStyle(fontWeight: FontWeight.w700, color: i == 0 ? C.red : C.text)),
                ),
              ),
          ]),
          const SizedBox(height: 6),
          for (var r = 0; r < rows; r++)
            Row(children: [
              for (var col = 0; col < 7; col++)
                Expanded(child: () {
                  final n = r * 7 + col - lead + 1;
                  if (n < 1 || n > dim) return const SizedBox(height: 52);
                  return _cell(DateTime(month.year, month.month, n), today);
                }()),
            ]),
        ]),
      ),
      const SizedBox(height: 12),
      ..._agenda(c),
    ]);
  }

  String _monthName(int m) => const ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'][m - 1];

  Widget _dot(Color c) => Container(width: 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 1.5), decoration: BoxDecoration(color: c, shape: BoxShape.circle));

  Widget _cell(DateTime d, DateTime today) {
    final isSel = sameDay(d, sel), isToday = sameDay(d, today), sun = d.weekday == 7;
    final tuition = s.batchesOn(d).isNotEmpty || s.notesOn(d).isNotEmpty;
    final personal = s.remindersOn(d).isNotEmpty;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => sel = d),
      child: SizedBox(
        height: 52,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSel ? C.red : Colors.transparent,
              border: (isToday && !isSel) ? Border.all(color: C.red, width: 2) : null,
            ),
            child: Text('${d.day}',
                style: TextStyle(color: isSel ? Colors.white : (sun ? C.red : C.text), fontWeight: (isSel || isToday) ? FontWeight.w800 : FontWeight.w500)),
          ),
          const SizedBox(height: 3),
          SizedBox(height: 6, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [if (tuition) _dot(C.peacock), if (personal) _dot(C.green)])),
        ]),
      ),
    );
  }

  List<Widget> _agenda(BuildContext c) {
    final bs = s.batchesOn(sel), ns = s.notesOn(sel), rs = s.remindersOn(sel);
    return [
      h('Agenda — ${fmt(sel)}'),
      if (bs.isEmpty && ns.isEmpty && rs.isEmpty) const Padding(padding: EdgeInsets.all(8), child: Text('Nothing scheduled.', style: TextStyle(color: C.slate))),
      for (final b in bs)
        card(
          child: Row(children: [
            tag('Tuition', C.green),
            const SizedBox(width: 10),
            Expanded(child: Text(b['name'], style: const TextStyle(fontWeight: FontWeight.w600))),
            Text('${t12(b['start'])} – ${t12(b['end'])}', style: const TextStyle(color: C.slate)),
          ]),
        ),
      for (final n in ns)
        card(
          child: Row(children: [
            tag(noteTypes[n['type']]!, C.peacock),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(n['text'], style: TextStyle(fontWeight: FontWeight.w600, decoration: n['done'] == true ? TextDecoration.lineThrough : null)),
                Text(s.batch(n['batchId'])?['name'] ?? '', style: const TextStyle(color: C.slate)),
              ]),
            ),
          ]),
        ),
      for (final r in rs)
        card(
          child: Row(children: [
            IconButton(
              icon: Icon(s.isDone(r, sel) ? Icons.check_circle : Icons.radio_button_unchecked, color: s.isDone(r, sel) ? C.green : C.slate),
              onPressed: () => s.toggleDone(r, sel),
            ),
            Expanded(child: Text(r['title'], style: const TextStyle(fontWeight: FontWeight.w600))),
            Text(t12(r['time']), style: const TextStyle(color: C.slate)),
          ]),
        ),
      const SizedBox(height: 4),
      FilledButton.icon(
        onPressed: () => sheet(c, 'Add on ${fmt(sel)}', _AddOnDate(s, sel)),
        icon: const Icon(Icons.add),
        label: Text('Add on ${fmt(sel)}'),
      ),
      const SizedBox(height: 24),
    ];
  }
}

class _AddOnDate extends StatefulWidget {
  final AppState s;
  final DateTime date;
  const _AddOnDate(this.s, this.date);
  @override
  State<_AddOnDate> createState() => _AddOnDateState();
}

class _AddOnDateState extends State<_AddOnDate> {
  String type = 'reminder';
  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    void done(M _) => Navigator.pop(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Wrap(spacing: 6, children: [
          for (final t in const {'reminder': 'Personal Reminder', 'exam': 'Batch Exam', 'next': 'Next-Class Note'}.entries)
            ChoiceChip(label: Text(t.value), selected: type == t.key, onSelected: (_) => setState(() => type = t.key)),
        ]),
      ),
      if (type == 'reminder')
        ReminderForm(s, date: widget.date, onSaved: done, key: const ValueKey('r'))
      else if (s.col('batches').isEmpty)
        const Padding(padding: EdgeInsets.all(12), child: Text('Add a batch first (Batches tab).', style: TextStyle(color: C.slate)))
      else
        NoteForm(s, types: [type], date: widget.date, onSaved: done, key: ValueKey(type)),
    ]);
  }
}
