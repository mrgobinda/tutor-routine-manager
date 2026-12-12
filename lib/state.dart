import 'package:flutter/foundation.dart';
import 'db.dart';
import 'util.dart';

typedef M = Map<String, dynamic>;

class AppState extends ChangeNotifier {
  final Map<String, List<M>> d = {for (final c in Db.cols) c: <M>[]};
  List<M> col(String c) => d[c]!;
  void refresh() => notifyListeners();

  Future<void> load() async {
    for (final c in Db.cols) {
      d[c] = await Db.all(c);
    }
    await rollOver();
    notifyListeners();
  }

  Future<M> save(String c, M m) async {
    m['id'] ??= uid();
    final i = col(c).indexWhere((e) => e['id'] == m['id']);
    if (i >= 0) {
      col(c)[i] = m;
    } else {
      col(c).add(m);
    }
    await Db.put(c, m);
    notifyListeners();
    return m;
  }

  Future<void> remove(String c, String id) async {
    col(c).removeWhere((e) => e['id'] == id);
    await Db.del(c, id);
    notifyListeners();
  }

  Future<void> removeWhere(String c, bool Function(M) t) async {
    for (final e in col(c).where(t).toList()) {
      await Db.del(c, e['id']);
      col(c).remove(e);
    }
    notifyListeners();
  }

  Future<void> resetAll() async {
    await Db.clearAll();
    await load();
  }

  // ---- settings
  M get settings => col('settings').firstWhere((e) => e['id'] == 'main', orElse: () => {'id': 'main'});
  Future<void> setSetting(String k, dynamic v) async {
    final s = M.from(settings);
    if (v == null) {
      s.remove(k);
    } else {
      s[k] = v;
    }
    await save('settings', s);
  }

  // ---- lookups
  M? batch(String id) => col('batches').cast<M?>().firstWhere((e) => e!['id'] == id, orElse: () => null);
  M? student(String id) => col('students').cast<M?>().firstWhere((e) => e!['id'] == id, orElse: () => null);
  List<M> studentsOf(String bid) => col('students').where((e) => e['batchId'] == bid).toList();
  List<M> get checklist => col('beforeLeavingItems');

  // ---- cascades
  Future<void> deleteStudent(String id) async {
    await removeWhere('feePayments', (e) => e['studentId'] == id);
    await removeWhere('examScores', (e) => e['studentId'] == id);
    for (final l in col('attendanceLogs')) {
      final mk = l['marks'] as Map;
      if (mk.containsKey(id)) {
        mk.remove(id);
        await Db.put('attendanceLogs', l);
      }
    }
    await remove('students', id);
  }

  Future<void> deleteBatch(String id) async {
    for (final s in studentsOf(id)) {
      await deleteStudent(s['id']);
    }
    await removeWhere('batchNotes', (e) => e['batchId'] == id);
    await removeWhere('attendanceLogs', (e) => e['batchId'] == id);
    await removeWhere('examScores', (e) => e['batchId'] == id);
    await remove('batches', id);
  }

  // ---- schedule
  List<M> batchesOn(DateTime day) {
    final l = col('batches').where((b) => (b['days'] as List).contains(day.weekday)).toList();
    l.sort((a, b) => (a['start'] as String).compareTo(b['start']));
    return l;
  }

  DateTime nextClassDate(M b, DateTime from, {bool includeToday = false}) {
    for (var i = includeToday ? 0 : 1; i <= 14; i++) {
      final x = DateTime(from.year, from.month, from.day + i);
      if ((b['days'] as List).contains(x.weekday)) return x;
    }
    return DateTime(from.year, from.month, from.day + 1);
  }

  List<M> notesOn(DateTime day) =>
      col('batchNotes').where((n) => n['type'] != 'taught' && n['date'] == ymd(day)).toList();

  Future<void> rollOver() async {
    final today = ymd(DateTime.now());
    for (final n in List<M>.from(col('batchNotes'))) {
      if (n['type'] != 'taught' && n['done'] != true && n['rollover'] == true &&
          (n['date'] as String).compareTo(today) < 0) {
        final b = batch(n['batchId']);
        if (b == null) continue;
        n['date'] = ymd(nextClassDate(b, DateTime.now(), includeToday: true));
        await Db.put('batchNotes', n);
      }
    }
  }

  // ---- reminders
  bool occursOn(M r, DateTime day) {
    final s0 = pd(r['date']);
    final dd = dayOnly(day);
    switch (r['recur']) {
      case 'Daily':
        return !dd.isBefore(s0);
      case 'Weekly':
        return !dd.isBefore(s0) && dd.weekday == s0.weekday;
      case 'Monthly':
        return !dd.isBefore(s0) && dd.day == s0.day;
      default:
        return r['date'] == ymd(dd);
    }
  }

  List<M> remindersOn(DateTime day) {
    final l = col('reminders').where((r) => occursOn(r, day)).toList();
    l.sort((a, b) => (a['time'] as String).compareTo(b['time']));
    return l;
  }

  bool isDone(M r, DateTime day) => r['recur'] == 'One-time' || r['recur'] == null
      ? r['done'] == true
      : ((r['doneDates'] as List?) ?? []).contains(ymd(day));

  Future<void> toggleDone(M r, DateTime day) async {
    if (r['recur'] == 'One-time' || r['recur'] == null) {
      r['done'] = !(r['done'] == true);
    } else {
      final l = List<String>.from((r['doneDates'] as List?) ?? []);
      l.contains(ymd(day)) ? l.remove(ymd(day)) : l.add(ymd(day));
      r['doneDates'] = l;
    }
    await save('reminders', r);
  }

  Future<void> snooze(M r, DateTime day, {required bool tomorrow}) async {
    final t = (r['time'] as String).split(':').map(int.parse).toList();
    final target = tomorrow
        ? DateTime(day.year, day.month, day.day + 1, t[0], t[1])
        : DateTime.now().add(const Duration(hours: 1));
    if (r['recur'] == 'One-time' || r['recur'] == null) {
      r['date'] = ymd(target);
      r['time'] = hm(target);
      r['done'] = false;
      await save('reminders', r);
    } else {
      await save('reminders', {
        'title': r['title'], 'category': r['category'], 'priority': r['priority'],
        'date': ymd(target), 'time': hm(target), 'recur': 'One-time', 'done': false, 'doneDates': [],
      });
      if (!isDone(r, day)) await toggleDone(r, day);
    }
  }

  // ---- fees / attendance
  double paid(String sid, String month) => col('feePayments')
      .where((p) => p['studentId'] == sid && p['month'] == month)
      .fold(0.0, (a, p) => a + (p['amount'] as num));

  String status(M s, String month) {
    final p = paid(s['id'], month);
    final fee = (s['fee'] as num?) ?? 0;
    if (p > 0 && p >= fee) return 'Paid';
    return p > 0 ? 'Partial' : 'Unpaid';
  }

  List<M> feeStudents(String month) => col('students')
      .where((s) => ((s['joined'] as String?) ?? '0000-00').substring(0, 7).compareTo(month) <= 0)
      .toList();

  (int, int) monthAttendance(String bid, String sid, DateTime month) {
    var p = 0, a = 0;
    for (final l in col('attendanceLogs')) {
      if (l['batchId'] == bid && (l['date'] as String).startsWith(mkey(month))) {
        final v = (l['marks'] as Map)[sid];
        if (v == 'P') p++;
        if (v == 'A') a++;
      }
    }
    return (p, a);
  }
}
