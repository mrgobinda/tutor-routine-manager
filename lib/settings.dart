import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'db.dart';
import 'state.dart';
import 'util.dart';
import 'widgets.dart';
import 'wizard.dart';

String pinHash(String p) => sha256.convert(utf8.encode('trm:$p')).toString();

class SettingsPage extends StatelessWidget {
  final AppState s;
  const SettingsPage(this.s, {super.key});

  Future<void> _share(BuildContext c, String name, String content, String mime) async {
    try {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/$name');
      await f.writeAsString(content);
      await Share.shareXFiles([XFile(f.path, mimeType: mime)]);
    } catch (e) {
      if (c.mounted) snack(c, 'Export failed: $e');
    }
  }

  String _csv(List<List<dynamic>> rows) =>
      rows.map((r) => r.map((v) => '"${'$v'.replaceAll('"', '""')}"').join(',')).join('\n');

  List<String> _months() {
    final now = DateTime.now();
    var first = DateTime(now.year, now.month, 1);
    for (final st in s.col('students')) {
      final j = st['joined'] as String?;
      if (j != null && pd(j).isBefore(first)) first = DateTime(pd(j).year, pd(j).month, 1);
    }
    final out = <String>[];
    for (var d = DateTime(now.year, now.month, 1); !d.isBefore(first); d = DateTime(d.year, d.month - 1, 1)) {
      out.add(mkey(d));
    }
    return out;
  }

  Future<void> _feesCsv(BuildContext c) async {
    final m = await pickOne(c, 'Fees report', [('all', 'All months'), for (final k in _months().take(24)) (k, mlabel(k))]);
    if (m == null) return;
    final rows = <List<dynamic>>[['Month', 'Student', 'Batch', 'Monthly Fee', 'Paid', 'Pending', 'Status', 'Last Payment Date', 'Mode']];
    for (final k in (m == 'all' ? _months().reversed.toList() : [m])) {
      for (final st in s.feeStudents(k)) {
        final paid = s.paid(st['id'], k);
        final fee = (st['fee'] as num?) ?? 0;
        final pays = s.col('feePayments').where((p) => p['studentId'] == st['id'] && p['month'] == k).toList()..sort((a, b) => (b['date'] as String).compareTo(a['date']));
        rows.add([k, st['name'], s.batch(st['batchId'])?['name'] ?? '', fee, paid, (fee - paid).clamp(0, double.infinity), s.status(st, k), pays.isEmpty ? '' : pays.first['date'], pays.isEmpty ? '' : pays.first['mode']]);
      }
    }
    if (c.mounted) await _share(c, 'fees_${m}.csv', _csv(rows), 'text/csv');
  }

  Future<void> _attCsv(BuildContext c) async {
    if (s.col('batches').isEmpty) return snack(c, 'No batches yet');
    final b = await pickOne(c, 'Batch', [for (final x in s.col('batches')) (x['id'] as String, x['name'] as String)]);
    if (b == null || !c.mounted) return;
    final m = await pickOne(c, 'Month', [('all', 'All months'), for (final k in _months().take(24)) (k, mlabel(k))]);
    if (m == null || !c.mounted) return;
    final rows = <List<dynamic>>[['Date', 'Batch', 'Student', 'Status']];
    final logs = s.col('attendanceLogs').where((l) => l['batchId'] == b && (m == 'all' || (l['date'] as String).startsWith(m))).toList()..sort((a, b) => (a['date'] as String).compareTo(b['date']));
    for (final l in logs) {
      for (final e in (l['marks'] as Map).entries) {
        final st = s.student(e.key);
        if (st != null) rows.add([l['date'], s.batch(b)?['name'] ?? '', st['name'], e.value == 'P' ? 'Present' : 'Absent']);
      }
    }
    await _share(c, 'attendance_${m}.csv', _csv(rows), 'text/csv');
  }

  Future<void> _backup(BuildContext c) => _share(
        c, 'tutor_routine_backup_${ymd(DateTime.now())}.json',
        const JsonEncoder.withIndent(' ').convert({'app': 'TutorRoutineManager', 'version': 1, 'exportedAt': DateTime.now().toIso8601String(), 'data': s.d}),
        'application/json',
      );

  Future<void> _restore(BuildContext c) async {
    try {
      final r = await FilePicker.platform.pickFiles(withData: true);
      if (r == null || r.files.single.bytes == null) return;
      final j = jsonDecode(utf8.decode(r.files.single.bytes!));
      if (j is! Map || j['app'] != 'TutorRoutineManager' || j['data'] is! Map) return snack(c, 'Not a TutorRoutineManager backup');
      if (!c.mounted || !await confirm(c, 'Restore will replace all current data. Continue?', ok: 'Restore')) return;
      await Db.replaceAll(Map<String, dynamic>.from(j['data']));
      await s.load();
      if (c.mounted) snack(c, 'Backup restored');
    } catch (e) {
      if (c.mounted) snack(c, 'Restore failed: $e');
    }
  }

  Future<String?> _pinDialog(BuildContext c, String title, {bool verify = false, bool setNew = false}) {
    final cur = TextEditingController(), a = TextEditingController(), b = TextEditingController();
    Widget f(TextEditingController t, String l) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: TextField(controller: t, obscureText: true, keyboardType: TextInputType.number, maxLength: 4, decoration: InputDecoration(labelText: l, counterText: '', border: const OutlineInputBorder())),
        );
    return showDialog<String>(
      context: c,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Column(mainAxisSize: MainAxisSize.min, children: [if (verify) f(cur, 'Current PIN'), if (setNew) ...[f(a, 'New 4-digit PIN'), f(b, 'Confirm PIN')]]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (verify && pinHash(cur.text) != s.settings['pin']) return snack(ctx, 'Current PIN is incorrect');
              if (setNew && (!RegExp(r'^\d{4}$').hasMatch(a.text) || a.text != b.text)) return snack(ctx, 'Enter a matching 4-digit PIN');
              Navigator.pop(ctx, setNew ? a.text : 'ok');
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (c, _) {
          final has = s.settings['pin'] != null;
          Widget sec(String t) => Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 4), child: Text(t, style: const TextStyle(color: C.peacock, fontWeight: FontWeight.w700)));
          return Scaffold(
            appBar: AppBar(title: const Text('Settings')),
            body: ListView(children: [
              sec('APP LOCK'),
              if (!has)
                ListTile(leading: const Icon(Icons.lock_outline), title: const Text('Set 4-digit PIN'), onTap: () async {
                  final p = await _pinDialog(c, 'Set PIN', setNew: true);
                  if (p != null) await s.setSetting('pin', pinHash(p));
                })
              else ...[
                ListTile(leading: const Icon(Icons.lock_reset), title: const Text('Change PIN'), onTap: () async {
                  final p = await _pinDialog(c, 'Change PIN', verify: true, setNew: true);
                  if (p != null) await s.setSetting('pin', pinHash(p));
                }),
                ListTile(leading: const Icon(Icons.lock_open), title: const Text('Disable PIN'), onTap: () async {
                  if (await _pinDialog(c, 'Disable PIN', verify: true) != null) await s.setSetting('pin', null);
                }),
              ],
              sec('REPORTS'),
              ListTile(leading: const Icon(Icons.currency_rupee), title: const Text('Export Fees Report (CSV)'), onTap: () => _feesCsv(c)),
              ListTile(leading: const Icon(Icons.fact_check_outlined), title: const Text('Export Attendance Report (CSV)'), onTap: () => _attCsv(c)),
              sec('BACKUP'),
              ListTile(leading: const Icon(Icons.download), title: const Text('Backup data (JSON)'), onTap: () => _backup(c)),
              ListTile(leading: const Icon(Icons.upload), title: const Text('Restore from backup (JSON)'), onTap: () => _restore(c)),
              sec('DATA'),
              ListTile(
                leading: const Icon(Icons.auto_fix_high),
                title: const Text('Re-run Setup Wizard'),
                onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => Wizard(s, onDone: () => Navigator.pop(c)))),
              ),
              ListTile(
                leading: const Icon(Icons.delete_forever, color: C.red),
                title: const Text('Reset All Data', style: TextStyle(color: C.red)),
                onTap: () async {
                  if (!await confirm(c, 'Delete ALL batches, students, fees, attendance and reminders?', ok: 'Continue')) return;
                  if (!c.mounted || !await confirm(c, 'This cannot be undone. Really erase everything?', ok: 'Erase everything')) return;
                  await s.resetAll();
                  if (c.mounted) Navigator.pop(c);
                },
              ),
            ]),
          );
        },
      );
}
