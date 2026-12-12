import 'package:flutter/material.dart';
import 'state.dart';
import 'util.dart';
import 'widgets.dart';

// ───────────────────────── Batch ─────────────────────────
class BatchForm extends StatefulWidget {
  final AppState s;
  final M? initial;
  final ValueChanged<M> onSaved;
  final String saveLabel;
  const BatchForm(this.s, {this.initial, required this.onSaved, this.saveLabel = 'Save Batch', super.key});
  static Future<void> open(BuildContext c, AppState s, {M? initial}) => sheet(
      c, initial == null ? 'Add Batch' : 'Edit Batch', BatchForm(s, initial: initial, onSaved: (_) => Navigator.pop(c)));
  @override
  State<BatchForm> createState() => _BatchFormState();
}

class _BatchFormState extends State<BatchForm> {
  late final M i = widget.initial ?? {};
  late final name = TextEditingController(text: i['name'] ?? '');
  late final grade = TextEditingController(text: i['grade'] ?? '');
  late final subjects = TextEditingController(text: i['subjects'] ?? '');
  late final loc = TextEditingController(text: i['location'] ?? '');
  late final Set<int> days = <int>{...?(i['days'] as List?)?.cast<int>()};
  late String start = i['start'] ?? '16:00';
  late String end = i['end'] ?? '17:00';

  Future<void> save() async {
    if (name.text.trim().isEmpty) return snack(context, 'Enter a batch name');
    if (days.isEmpty) return snack(context, 'Pick at least one day');
    final m = M.from(i)
      ..addAll({
        'name': name.text.trim(), 'grade': grade.text.trim(), 'subjects': subjects.text.trim(),
        'days': (days.toList()..sort()), 'start': start, 'end': end, 'location': loc.text.trim(),
      });
    widget.onSaved(await widget.s.save('batches', m));
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        tf(name, 'Batch Name'),
        tf(grade, 'Class / Grade'),
        tf(subjects, 'Subjects (comma separated)'),
        const Text('Days of week', style: TextStyle(color: C.slate)),
        Wrap(spacing: 6, children: [
          for (var d = 1; d <= 7; d++)
            FilterChip(
              label: Text(dayNames[d - 1]),
              selected: days.contains(d),
              onSelected: (v) => setState(() => v ? days.add(d) : days.remove(d)),
            ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TimeTile('Start', start, (v) => setState(() => start = v))),
          const SizedBox(width: 10),
          Expanded(child: TimeTile('End', end, (v) => setState(() => end = v))),
        ]),
        tf(loc, 'Location'),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: save, child: Text(widget.saveLabel))),
      ]);
}

// ───────────────────────── Student ─────────────────────────
class StudentForm extends StatefulWidget {
  final AppState s;
  final M? initial;
  final String? batchId;
  final ValueChanged<M> onSaved;
  final bool reset;
  final String saveLabel;
  const StudentForm(this.s, {this.initial, this.batchId, required this.onSaved, this.reset = false, this.saveLabel = 'Save Student', super.key});
  static Future<void> open(BuildContext c, AppState s, {M? initial, String? batchId}) async {
    if (s.col('batches').isEmpty) {
      snack(c, 'Add a batch first');
      return;
    }
    await sheet(c, initial == null ? 'Add Student' : 'Edit Student',
        StudentForm(s, initial: initial, batchId: batchId, onSaved: (_) => Navigator.pop(c)));
  }

  @override
  State<StudentForm> createState() => _StudentFormState();
}

class _StudentFormState extends State<StudentForm> {
  late final M i = widget.initial ?? {};
  late final name = TextEditingController(text: i['name'] ?? '');
  late final phone = TextEditingController(text: i['phone'] ?? '');
  late final fee = TextEditingController(text: i['fee'] == null ? '' : '${i['fee']}');
  late DateTime joined = i['joined'] != null ? pd(i['joined']) : DateTime.now();
  late String? bid = widget.batchId ?? i['batchId'] ?? (widget.s.col('batches').isNotEmpty ? widget.s.col('batches').first['id'] : null);

  Future<void> save() async {
    if (name.text.trim().isEmpty) return snack(context, 'Enter student name');
    if (bid == null) return snack(context, 'Pick a batch');
    final m = M.from(i)
      ..addAll({
        'batchId': bid, 'name': name.text.trim(), 'phone': phone.text.replaceAll(RegExp(r'\D'), ''),
        'fee': double.tryParse(fee.text.trim()) ?? 0, 'joined': ymd(joined),
      });
    final saved = await widget.s.save('students', m);
    if (widget.reset) {
      name.clear();
      phone.clear();
      fee.clear();
      if (mounted) snack(context, 'Added ${saved['name']}');
    }
    widget.onSaved(saved);
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (widget.batchId == null)
          dd<String>('Batch', bid, [for (final b in widget.s.col('batches')) DropdownMenuItem(value: b['id'] as String, child: Text(b['name']))],
              (v) => setState(() => bid = v)),
        tf(name, 'Student Name'),
        tf(phone, 'Guardian Phone', kb: TextInputType.phone),
        tf(fee, 'Individual Monthly Fee', kb: const TextInputType.numberWithOptions(decimal: true), prefix: '₹ '),
        DateTile('Joining Date', joined, (d) => setState(() => joined = d)),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: save, child: Text(widget.saveLabel))),
      ]);
}

// ───────────────────────── Class note / exam ─────────────────────────
class NoteForm extends StatefulWidget {
  final AppState s;
  final M? initial;
  final String? batchId;
  final List<String> types;
  final DateTime? date;
  final ValueChanged<M> onSaved;
  const NoteForm(this.s, {this.initial, this.batchId, this.types = const ['taught', 'next', 'exam'], this.date, required this.onSaved, super.key});
  static Future<void> open(BuildContext c, AppState s,
      {String? batchId, M? initial, List<String> types = const ['taught', 'next', 'exam'], DateTime? date}) async {
    if (s.col('batches').isEmpty) {
      snack(c, 'Add a batch first');
      return;
    }
    await sheet(c, initial == null ? 'Add Class Note' : 'Edit Class Note',
        NoteForm(s, initial: initial, batchId: batchId, types: types, date: date, onSaved: (_) => Navigator.pop(c)));
  }

  @override
  State<NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends State<NoteForm> {
  late final M i = widget.initial ?? {};
  late final text = TextEditingController(text: i['text'] ?? '');
  late String? bid = widget.batchId ?? i['batchId'] ?? widget.s.col('batches').first['id'];
  late String type = i['type'] ?? (widget.types.contains('next') ? 'next' : widget.types.first);
  late bool rollover = i['rollover'] == true;
  late DateTime date = i['date'] != null
      ? pd(i['date'])
      : widget.date ?? (type == 'taught' ? DateTime.now() : widget.s.nextClassDate(widget.s.batch(bid!)!, DateTime.now()));

  Future<void> save() async {
    if (text.text.trim().isEmpty) return snack(context, 'Write the note');
    final m = M.from(i)
      ..addAll({
        'batchId': bid, 'type': type, 'text': text.text.trim(), 'date': ymd(date),
        'rollover': type != 'taught' && rollover, 'done': i['done'] == true,
      });
    widget.onSaved(await widget.s.save('batchNotes', m));
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (widget.batchId == null)
          dd<String>('Batch', bid, [for (final b in widget.s.col('batches')) DropdownMenuItem(value: b['id'] as String, child: Text(b['name']))],
              (v) => setState(() => bid = v)),
        if (widget.types.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(spacing: 6, children: [
              for (final t in widget.types)
                ChoiceChip(label: Text(noteTypes[t]!), selected: type == t, onSelected: (_) => setState(() => type = t)),
            ]),
          ),
        tf(text, type == 'taught' ? 'Topic taught' : (type == 'exam' ? 'Exam (e.g. Life Science Ch. 1 Exam)' : 'Next class plan (e.g. Teach Ch. 1.2)'), lines: 2),
        DateTile(type == 'taught' ? 'Date taught' : 'For date', date, (d) => setState(() => date = d)),
        if (type != 'taught')
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Roll over to next class if not done'), value: rollover, onChanged: (v) => setState(() => rollover = v)),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: save, child: const Text('Save Note'))),
      ]);
}

// ───────────────────────── Reminder ─────────────────────────
class ReminderForm extends StatefulWidget {
  final AppState s;
  final M? initial;
  final DateTime? date;
  final ValueChanged<M> onSaved;
  const ReminderForm(this.s, {this.initial, this.date, required this.onSaved, super.key});
  static Future<void> open(BuildContext c, AppState s, {M? initial, DateTime? date}) => sheet(
      c, initial == null ? 'Add Reminder' : 'Edit Reminder', ReminderForm(s, initial: initial, date: date, onSaved: (_) => Navigator.pop(c)));
  @override
  State<ReminderForm> createState() => _ReminderFormState();
}

class _ReminderFormState extends State<ReminderForm> {
  late final M i = widget.initial ?? {};
  late final title = TextEditingController(text: i['title'] ?? '');
  late String cat = i['category'] ?? 'Personal';
  late String pri = i['priority'] ?? 'Normal';
  late String recur = i['recur'] ?? 'One-time';
  late String time = i['time'] ?? '09:00';
  late DateTime date = i['date'] != null ? pd(i['date']) : widget.date ?? DateTime.now();

  Future<void> save() async {
    if (title.text.trim().isEmpty) return snack(context, 'Enter a title');
    final m = M.from(i)
      ..addAll({
        'title': title.text.trim(), 'category': cat, 'priority': pri, 'date': ymd(date), 'time': time, 'recur': recur,
        'done': i['done'] == true, 'doneDates': i['doneDates'] ?? [],
      });
    widget.onSaved(await widget.s.save('reminders', m));
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        tf(title, 'Title'),
        dd<String>('Category', cat, [for (final c in cats) DropdownMenuItem(value: c, child: Text(c))], (v) => setState(() => cat = v!)),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'Normal', label: Text('Normal')), ButtonSegment(value: 'High', label: Text('High priority'))],
            selected: {pri},
            onSelectionChanged: (v) => setState(() => pri = v.first),
          ),
        ),
        Row(children: [
          Expanded(child: DateTile('Date', date, (d) => setState(() => date = d))),
          const SizedBox(width: 10),
          Expanded(child: TimeTile('Time', time, (v) => setState(() => time = v))),
        ]),
        dd<String>('Recurrence', recur, [for (final r in recurs) DropdownMenuItem(value: r, child: Text(r))], (v) => setState(() => recur = v!)),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: save, child: const Text('Save Reminder'))),
      ]);
}

// ───────────────────────── Fee payment ─────────────────────────
class PaymentForm extends StatefulWidget {
  final AppState s;
  final M student;
  final String month;
  final M? payment;
  const PaymentForm(this.s, this.student, this.month, {this.payment, super.key});
  static Future<void> open(BuildContext c, AppState s, M student, String month, {M? payment}) =>
      sheet(c, payment == null ? 'Record Payment' : 'Edit Payment', PaymentForm(s, student, month, payment: payment));
  @override
  State<PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<PaymentForm> {
  late final M p = widget.payment ?? {};
  late final amount = TextEditingController(text: () {
    final v = p['amount'] ?? ((widget.student['fee'] as num) - widget.s.paid(widget.student['id'], widget.month)).clamp(0, double.infinity);
    return (v as num) % 1 == 0 ? '${v.toInt()}' : '$v';
  }());
  late final note = TextEditingController(text: p['note'] ?? '');
  late DateTime date = p['date'] != null ? pd(p['date']) : DateTime.now();
  late String mode = p['mode'] ?? 'Cash';

  Future<void> save() async {
    final a = double.tryParse(amount.text.trim());
    if (a == null || a <= 0) return snack(context, 'Enter a valid amount');
    final m = M.from(p)
      ..addAll({'studentId': widget.student['id'], 'month': widget.month, 'amount': a, 'date': ymd(date), 'mode': mode, 'note': note.text.trim()});
    await widget.s.save('feePayments', m);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${widget.student['name']} • ${mlabel(widget.month)}', style: const TextStyle(color: C.slate)),
        const SizedBox(height: 12),
        tf(amount, 'Amount Paid', kb: const TextInputType.numberWithOptions(decimal: true), prefix: '₹ '),
        DateTile('Payment Date', date, (d) => setState(() => date = d)),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'Cash', label: Text('Cash')), ButtonSegment(value: 'UPI', label: Text('UPI'))],
            selected: {mode},
            onSelectionChanged: (v) => setState(() => mode = v.first),
          ),
        ),
        tf(note, 'Note (optional)'),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: save, child: const Text('Save Payment'))),
      ]);
}

// ───────────────────────── Exam score ─────────────────────────
class ScoreForm extends StatefulWidget {
  final AppState s;
  final String batchId;
  final M? initial;
  const ScoreForm(this.s, this.batchId, {this.initial, super.key});
  static Future<void> open(BuildContext c, AppState s, String batchId, {M? initial}) async {
    if (s.studentsOf(batchId).isEmpty) {
      snack(c, 'Add students first');
      return;
    }
    await sheet(c, initial == null ? 'Record Exam Score' : 'Edit Score', ScoreForm(s, batchId, initial: initial));
  }

  @override
  State<ScoreForm> createState() => _ScoreFormState();
}

class _ScoreFormState extends State<ScoreForm> {
  late final M i = widget.initial ?? {};
  late final subject = TextEditingController(text: i['subject'] ?? '');
  late final chapter = TextEditingController(text: i['chapter'] ?? '');
  late final marks = TextEditingController(text: i['marks'] == null ? '' : '${i['marks']}');
  late final max = TextEditingController(text: i['max'] == null ? '' : '${i['max']}');
  late String? sid = i['studentId'] ?? widget.s.studentsOf(widget.batchId).first['id'];
  late DateTime date = i['date'] != null ? pd(i['date']) : DateTime.now();

  Future<void> save() async {
    final mk = double.tryParse(marks.text.trim()), mx = double.tryParse(max.text.trim());
    if (subject.text.trim().isEmpty || mk == null || mx == null || mx <= 0) return snack(context, 'Fill subject, marks and max marks');
    final m = M.from(i)
      ..addAll({'batchId': widget.batchId, 'studentId': sid, 'subject': subject.text.trim(), 'chapter': chapter.text.trim(), 'date': ymd(date), 'marks': mk, 'max': mx});
    await widget.s.save('examScores', m);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        dd<String>('Student', sid, [for (final s in widget.s.studentsOf(widget.batchId)) DropdownMenuItem(value: s['id'] as String, child: Text(s['name']))], (v) => setState(() => sid = v)),
        tf(subject, 'Subject'),
        tf(chapter, 'Chapter Name'),
        DateTile('Exam Date', date, (d) => setState(() => date = d)),
        Row(children: [
          Expanded(child: tf(marks, 'Marks Obtained', kb: const TextInputType.numberWithOptions(decimal: true))),
          const SizedBox(width: 10),
          Expanded(child: tf(max, 'Max Marks', kb: const TextInputType.numberWithOptions(decimal: true))),
        ]),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: save, child: const Text('Save Score'))),
      ]);
}

// ───────────────────────── Before-leaving checklist editor ─────────────────────────
class ChecklistEditor extends StatefulWidget {
  final AppState s;
  final VoidCallback onDone;
  final String doneLabel;
  const ChecklistEditor(this.s, {required this.onDone, this.doneLabel = 'Done', super.key});
  static Future<void> open(BuildContext c, AppState s) =>
      sheet(c, 'Before Leaving Checklist', ChecklistEditor(s, onDone: () => Navigator.pop(c)));
  @override
  State<ChecklistEditor> createState() => _ChecklistEditorState();
}

class _ChecklistEditorState extends State<ChecklistEditor> {
  final ctl = <String, TextEditingController>{};
  final add = TextEditingController();

  Future<void> addItem([String? _]) async {
    final t = add.text.trim();
    if (t.isEmpty) return;
    await widget.s.save('beforeLeavingItems', {'title': t});
    add.clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.s.checklist;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final i in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: ctl.putIfAbsent(i['id'], () => TextEditingController(text: i['title'])),
                onChanged: (v) {
                  i['title'] = v;
                  widget.s.save('beforeLeavingItems', i);
                },
                decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: C.red),
              onPressed: () async {
                await widget.s.remove('beforeLeavingItems', i['id']);
                setState(() {});
              },
            ),
          ]),
        ),
      Row(children: [
        Expanded(
          child: TextField(
            controller: add,
            onSubmitted: addItem,
            decoration: const InputDecoration(isDense: true, hintText: 'New item (e.g. Markers, question papers)', border: OutlineInputBorder()),
          ),
        ),
        IconButton(icon: const Icon(Icons.add_circle, color: C.peacock), onPressed: addItem),
      ]),
      const SizedBox(height: 16),
      SizedBox(width: double.infinity, child: FilledButton(onPressed: widget.onDone, child: Text(widget.doneLabel))),
    ]);
  }
}
