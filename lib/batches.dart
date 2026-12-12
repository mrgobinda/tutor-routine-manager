import 'package:flutter/material.dart';
import 'forms.dart';
import 'state.dart';
import 'util.dart';
import 'widgets.dart';

class BatchesTab extends StatelessWidget {
  final AppState s;
  const BatchesTab(this.s, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (c, _) {
          final bs = s.col('batches');
          return ListView(padding: const EdgeInsets.all(12), children: [
            if (bs.isEmpty)
              Center(child: emptyState(Icons.groups, 'No batches yet.', 'Add Batch', () => BatchForm.open(c, s)))
            else ...[
              Align(alignment: Alignment.centerLeft, child: FilledButton.icon(onPressed: () => BatchForm.open(c, s), icon: const Icon(Icons.add), label: const Text('Add Batch'))),
              const SizedBox(height: 12),
              for (final b in bs)
                card(
                  onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => BatchDetail(s, b['id']))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(b['name'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                      if ((b['grade'] ?? '').toString().isNotEmpty) tag(b['grade'], C.green),
                      PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'e') BatchForm.open(c, s, initial: b);
                          if (v == 'd' && await confirm(c, 'Delete "${b['name']}" with all its students, attendance, notes and scores?')) s.deleteBatch(b['id']);
                        },
                        itemBuilder: (_) => const [PopupMenuItem(value: 'e', child: Text('Edit')), PopupMenuItem(value: 'd', child: Text('Delete'))],
                      ),
                    ]),
                    if ((b['subjects'] ?? '').toString().isNotEmpty) Text(b['subjects'], style: const TextStyle(color: C.slate)),
                    const SizedBox(height: 6),
                    Text('${(b['days'] as List).map((d) => dayNames[d - 1]).join(', ')} • ${t12(b['start'])} – ${t12(b['end'])}'),
                    if ((b['location'] ?? '').toString().isNotEmpty) Text(b['location'], style: const TextStyle(color: C.slate)),
                    const SizedBox(height: 6),
                    Text('${s.studentsOf(b['id']).length} students', style: const TextStyle(color: C.peacock, fontWeight: FontWeight.w600)),
                  ]),
                ),
            ],
          ]);
        },
      );
}

class BatchDetail extends StatelessWidget {
  final AppState s;
  final String batchId;
  final int tab;
  const BatchDetail(this.s, this.batchId, {this.tab = 0, super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (c, _) {
          final b = s.batch(batchId);
          if (b == null) return const Scaffold(body: SizedBox());
          return DefaultTabController(
            length: 4,
            initialIndex: tab,
            child: Scaffold(
              appBar: AppBar(
                title: Text(b['name']),
                bottom: const TabBar(isScrollable: true, tabAlignment: TabAlignment.start, labelColor: Colors.white, unselectedLabelColor: Colors.white70, indicatorColor: Colors.white, tabs: [
                  Tab(text: 'Students'), Tab(text: 'Attendance'), Tab(text: 'Notes & Exams'), Tab(text: 'Exam Marks'),
                ]),
              ),
              body: TabBarView(children: [
                _Students(s, batchId), _Attendance(s, batchId), _Notes(s, batchId), _Marks(s, batchId),
              ]),
            ),
          );
        },
      );
}

class _Students extends StatelessWidget {
  final AppState s;
  final String bid;
  const _Students(this.s, this.bid);
  @override
  Widget build(BuildContext c) {
    final l = s.studentsOf(bid);
    return ListView(padding: const EdgeInsets.all(12), children: [
      if (l.isEmpty)
        Center(child: emptyState(Icons.person_add, 'No students in this batch.', 'Add Student', () => StudentForm.open(c, s, batchId: bid)))
      else ...[
        Align(alignment: Alignment.centerLeft, child: FilledButton.icon(onPressed: () => StudentForm.open(c, s, batchId: bid), icon: const Icon(Icons.add), label: const Text('Add Student'))),
        const SizedBox(height: 12),
        for (final st in l)
          card(
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(st['name'], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  Text('${rupee(st['fee'] ?? 0)} / month', style: const TextStyle(color: C.green, fontWeight: FontWeight.w600)),
                  Text((st['phone'] ?? '').toString().isEmpty ? 'No phone' : 'Guardian: ${st['phone']}', style: const TextStyle(color: C.slate)),
                ]),
              ),
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'e') StudentForm.open(c, s, initial: st, batchId: bid);
                  if (v == 'd' && await confirm(c, 'Delete ${st['name']} and their fee, attendance and score records?')) s.deleteStudent(st['id']);
                },
                itemBuilder: (_) => const [PopupMenuItem(value: 'e', child: Text('Edit')), PopupMenuItem(value: 'd', child: Text('Delete'))],
              ),
            ]),
          ),
      ],
    ]);
  }
}

class _Attendance extends StatefulWidget {
  final AppState s;
  final String bid;
  const _Attendance(this.s, this.bid);
  @override
  State<_Attendance> createState() => _AttendanceState();
}

class _AttendanceState extends State<_Attendance> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  DateTime date = dayOnly(DateTime.now());
  AppState get s => widget.s;
  String get logId => '${widget.bid}|${ymd(date)}';
  M? get log => s.col('attendanceLogs').cast<M?>().firstWhere((l) => l!['id'] == logId, orElse: () => null);

  Future<void> mark(String sid, String? v) async {
    final l = log ?? {'id': logId, 'batchId': widget.bid, 'date': ymd(date), 'marks': <String, dynamic>{}};
    final mk = l['marks'] as Map;
    if (v == null || mk[sid] == v) {
      mk.remove(sid);
    } else {
      mk[sid] = v;
    }
    await s.save('attendanceLogs', l);
  }

  Future<void> markAll() async {
    final l = log ?? {'id': logId, 'batchId': widget.bid, 'date': ymd(date), 'marks': <String, dynamic>{}};
    for (final st in s.studentsOf(widget.bid)) {
      (l['marks'] as Map)[st['id']] = 'P';
    }
    await s.save('attendanceLogs', l);
  }

  @override
  Widget build(BuildContext c) {
    super.build(c);
    final sts = s.studentsOf(widget.bid);
    if (sts.isEmpty) return Center(child: emptyState(Icons.person_add, 'Add students to take attendance.', 'Add Student', () => StudentForm.open(c, s, batchId: widget.bid)));
    final mk = (log?['marks'] as Map?) ?? {};
    final hist = s.col('attendanceLogs').where((l) => l['batchId'] == widget.bid).toList()..sort((a, b) => (b['date'] as String).compareTo(a['date']));
    return ListView(padding: const EdgeInsets.all(12), children: [
      DateTile('Date', date, (d) => setState(() => date = dayOnly(d))),
      Align(alignment: Alignment.centerLeft, child: OutlinedButton.icon(onPressed: markAll, icon: const Icon(Icons.done_all), label: const Text('Mark All Present'))),
      const SizedBox(height: 10),
      for (final st in sts)
        card(
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(st['name'], style: const TextStyle(fontWeight: FontWeight.w700)),
                () {
                  final (p, a) = s.monthAttendance(widget.bid, st['id'], date);
                  return Text('Present: $p | Absent: $a', style: const TextStyle(color: C.slate, fontSize: 12));
                }(),
              ]),
            ),
            _pa('P', C.green, mk[st['id']] == 'P', () => mark(st['id'], 'P')),
            const SizedBox(width: 8),
            _pa('A', C.red, mk[st['id']] == 'A', () => mark(st['id'], 'A')),
          ]),
        ),
      h('Attendance History'),
      if (hist.isEmpty) const Text('No attendance saved yet.', style: TextStyle(color: C.slate)),
      for (final l in hist.take(60))
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(fmtS(l['date'])),
          subtitle: Text('Present: ${(l['marks'] as Map).values.where((v) => v == 'P').length} | Absent: ${(l['marks'] as Map).values.where((v) => v == 'A').length}'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => setState(() => date = pd(l['date'])),
        ),
    ]);
  }

  Widget _pa(String t, Color col, bool on, VoidCallback f) => SizedBox(
        width: 44,
        height: 44,
        child: on
            ? FilledButton(style: FilledButton.styleFrom(backgroundColor: col, padding: EdgeInsets.zero), onPressed: f, child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800)))
            : OutlinedButton(style: OutlinedButton.styleFrom(foregroundColor: col, side: BorderSide(color: col), padding: EdgeInsets.zero), onPressed: f, child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800))),
      );
}

class _Notes extends StatelessWidget {
  final AppState s;
  final String bid;
  const _Notes(this.s, this.bid);
  @override
  Widget build(BuildContext c) {
    final l = s.col('batchNotes').where((n) => n['batchId'] == bid).toList();
    int rank(M n) => n['type'] != 'taught' && n['done'] != true ? 0 : 1;
    l.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      if (r != 0) return r;
      return rank(a) == 0 ? (a['date'] as String).compareTo(b['date']) : (b['date'] as String).compareTo(a['date']);
    });
    return ListView(padding: const EdgeInsets.all(12), children: [
      if (l.isEmpty)
        Center(child: emptyState(Icons.note_add, 'No notes or exams yet.', 'Add Note', () => NoteForm.open(c, s, batchId: bid)))
      else ...[
        Align(alignment: Alignment.centerLeft, child: FilledButton.icon(onPressed: () => NoteForm.open(c, s, batchId: bid), icon: const Icon(Icons.add), label: const Text('Add Note / Exam'))),
        const SizedBox(height: 12),
        for (final n in l)
          card(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                tag(noteTypes[n['type']]!, n['type'] == 'taught' ? C.green : C.peacock),
                const SizedBox(width: 8),
                Text(fmtS(n['date']), style: const TextStyle(color: C.slate)),
                const Spacer(),
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'e') NoteForm.open(c, s, batchId: bid, initial: n);
                    if (v == 'd' && await confirm(c, 'Delete this note?')) s.remove('batchNotes', n['id']);
                  },
                  itemBuilder: (_) => const [PopupMenuItem(value: 'e', child: Text('Edit')), PopupMenuItem(value: 'd', child: Text('Delete'))],
                ),
              ]),
              Text(n['text'], style: TextStyle(fontSize: 15, decoration: n['done'] == true ? TextDecoration.lineThrough : null)),
              if (n['type'] != 'taught')
                Wrap(spacing: 8, children: [
                  FilterChip(label: const Text('Done'), selected: n['done'] == true, onSelected: (v) { n['done'] = v; s.save('batchNotes', n); }),
                  FilterChip(label: const Text('Roll over to next class'), selected: n['rollover'] == true, onSelected: (v) { n['rollover'] = v; s.save('batchNotes', n); }),
                ]),
            ]),
          ),
      ],
    ]);
  }
}

class _Marks extends StatelessWidget {
  final AppState s;
  final String bid;
  const _Marks(this.s, this.bid);
  @override
  Widget build(BuildContext c) {
    final sts = s.studentsOf(bid);
    final any = s.col('examScores').any((e) => e['batchId'] == bid);
    return ListView(padding: const EdgeInsets.all(12), children: [
      if (!any)
        Center(child: emptyState(Icons.grade, 'No exam scores recorded.', 'Record Score', () => ScoreForm.open(c, s, bid)))
      else ...[
        Align(alignment: Alignment.centerLeft, child: FilledButton.icon(onPressed: () => ScoreForm.open(c, s, bid), icon: const Icon(Icons.add), label: const Text('Record Score'))),
        const SizedBox(height: 12),
        for (final st in sts)
          () {
            final sc = s.col('examScores').where((e) => e['studentId'] == st['id']).toList()..sort((a, b) => (b['date'] as String).compareTo(a['date']));
            if (sc.isEmpty) return const SizedBox();
            return card(
              pad: EdgeInsets.zero,
              child: Theme(
                data: Theme.of(c).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  title: Text(st['name'], style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${sc.length} exam(s)'),
                  children: [
                    for (final e in sc)
                      ListTile(
                        dense: true,
                        title: Text('${e['subject']}${(e['chapter'] ?? '').toString().isEmpty ? '' : ' — ${e['chapter']}'}'),
                        subtitle: Text(fmtS(e['date'])),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text('${_n(e['marks'])}/${_n(e['max'])}  (${((e['marks'] as num) / (e['max'] as num) * 100).round()}%)', style: const TextStyle(fontWeight: FontWeight.w700, color: C.peacock)),
                          PopupMenuButton<String>(
                            onSelected: (v) async {
                              if (v == 'e') ScoreForm.open(c, s, bid, initial: e);
                              if (v == 'd' && await confirm(c, 'Delete this score?')) s.remove('examScores', e['id']);
                            },
                            itemBuilder: (_) => const [PopupMenuItem(value: 'e', child: Text('Edit')), PopupMenuItem(value: 'd', child: Text('Delete'))],
                          ),
                        ]),
                      ),
                  ],
                ),
              ),
            );
          }(),
      ],
    ]);
  }

  String _n(dynamic v) => (v as num) % 1 == 0 ? '${(v).toInt()}' : '$v';
}
