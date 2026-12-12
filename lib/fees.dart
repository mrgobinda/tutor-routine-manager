import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'forms.dart';
import 'state.dart';
import 'util.dart';
import 'widgets.dart';

class FeesTab extends StatefulWidget {
  final AppState s;
  const FeesTab(this.s, {super.key});
  @override
  State<FeesTab> createState() => _FeesTabState();
}

class _FeesTabState extends State<FeesTab> {
  AppState get s => widget.s;
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month, 1);
  String filter = 'All';
  String? batchId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: s, builder: (c, _) => _body(c));

  Widget _body(BuildContext c) {
    final mk = mkey(month);
    var sts = s.feeStudents(mk);
    final all = sts;
    if (batchId != null) sts = sts.where((x) => x['batchId'] == batchId).toList();
    final expected = sts.fold<double>(0, (a, x) => a + ((x['fee'] as num?) ?? 0));
    final collected = sts.fold<double>(0, (a, x) => a + s.paid(x['id'], mk));
    final pending = sts.fold<double>(0, (a, x) => a + ((((x['fee'] as num?) ?? 0) - s.paid(x['id'], mk)).clamp(0, double.infinity)));
    final shown = filter == 'All' ? sts : sts.where((x) => s.status(x, mk) == filter).toList();
    return ListView(padding: const EdgeInsets.all(12), children: [
      Row(children: [
        IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => setState(() => month = DateTime(month.year, month.month - 1, 1))),
        Expanded(child: Text(mlabel(mk), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: C.peacock))),
        IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => setState(() => month = DateTime(month.year, month.month + 1, 1))),
      ]),
      card(
        child: Column(children: [
          Row(children: [
            _sum('Expected', expected, C.text),
            _sum('Collected', collected, C.green),
            _sum('Pending', pending, C.red),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(value: expected == 0 ? 0 : (collected / expected).clamp(0, 1).toDouble(), minHeight: 10, color: C.green, backgroundColor: C.border),
          ),
        ]),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final f in const ['All', 'Unpaid', 'Partial', 'Paid'])
            Padding(padding: const EdgeInsets.only(right: 6), child: ChoiceChip(label: Text(f), selected: filter == f, onSelected: (_) => setState(() => filter = f))),
        ]),
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
          child: DropdownButtonFormField<String?>(
            value: batchId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Batch', border: OutlineInputBorder(), isDense: true),
            items: [const DropdownMenuItem(value: null, child: Text('All batches')), for (final b in s.col('batches')) DropdownMenuItem(value: b['id'] as String, child: Text(b['name']))],
            onChanged: (v) => setState(() => batchId = v),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(onPressed: () => StudentForm.open(c, s), icon: const Icon(Icons.person_add, size: 18), label: const Text('Add Student')),
      ]),
      const SizedBox(height: 12),
      if (all.isEmpty)
        Center(child: emptyState(Icons.account_balance_wallet, 'No students yet.\nAdd a student to start tracking fees.', 'Add Student', () => StudentForm.open(c, s)))
      else if (shown.isEmpty)
        const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No students match this filter.', style: TextStyle(color: C.slate)))),
      for (final st in shown) _card(c, st, mk),
    ]);
  }

  Widget _sum(String l, double v, Color col) => Expanded(
        child: Column(children: [
          Text(l, style: const TextStyle(color: C.slate, fontSize: 12)),
          const SizedBox(height: 2),
          FittedBox(child: Text(rupee(v), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: col))),
        ]),
      );

  Widget _card(BuildContext c, M st, String mk) {
    final paid = s.paid(st['id'], mk);
    final status = s.status(st, mk);
    final col = status == 'Paid' ? C.green : (status == 'Partial' ? C.amber : C.red);
    final pays = s.col('feePayments').where((p) => p['studentId'] == st['id'] && p['month'] == mk).toList()..sort((a, b) => (b['date'] as String).compareTo(a['date']));
    return card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(st['name'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
          tag(status, col),
        ]),
        Text(s.batch(st['batchId'])?['name'] ?? '', style: const TextStyle(color: C.slate)),
        const SizedBox(height: 6),
        Text('Monthly fee: ${rupee(st['fee'] ?? 0)}   •   Paid: ${rupee(paid)}', style: const TextStyle(fontWeight: FontWeight.w600)),
        if (pays.isNotEmpty) Text('Last: ${fmtS(pays.first['date'])} • ${pays.first['mode']}', style: const TextStyle(color: C.slate, fontSize: 12)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: [
          FilledButton(onPressed: () => PaymentForm.open(c, s, st, mk), child: const Text('Record Payment')),
          OutlinedButton(onPressed: () => _editFee(c, st), child: const Text('Edit Fee')),
          OutlinedButton(onPressed: () => _history(c, st), child: const Text('History')),
          OutlinedButton.icon(onPressed: () => _whatsapp(c, st, mk), icon: const Icon(Icons.chat, size: 16), label: const Text('WhatsApp Remind')),
        ]),
      ]),
    );
  }

  void _editFee(BuildContext c, M st) {
    final ctl = TextEditingController(text: '${st['fee'] ?? 0}');
    sheet(
      c,
      'Edit Fee — ${st['name']}',
      Column(children: [
        tf(ctl, 'Monthly Fee', kb: const TextInputType.numberWithOptions(decimal: true), prefix: '₹ '),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () async {
              final v = double.tryParse(ctl.text.trim());
              if (v == null) return snack(c, 'Enter a valid amount');
              await s.save('students', M.from(st)..['fee'] = v);
              if (c.mounted) Navigator.pop(c);
            },
            child: const Text('Save'),
          ),
        ),
      ]),
    );
  }

  void _history(BuildContext c, M st) => sheet(
        c,
        'Payment History — ${st['name']}',
        ListenableBuilder(
          listenable: s,
          builder: (ctx, _) {
            final l = s.col('feePayments').where((p) => p['studentId'] == st['id']).toList()..sort((a, b) => (b['date'] as String).compareTo(a['date']));
            if (l.isEmpty) return const Padding(padding: EdgeInsets.all(16), child: Text('No payments recorded.'));
            return Column(children: [
              for (final p in l)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${rupee(p['amount'])} • ${mlabel(p['month'])}'),
                  subtitle: Text('${fmtS(p['date'])} • ${p['mode']}${(p['note'] ?? '').toString().isEmpty ? '' : ' • ${p['note']}'}'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(icon: const Icon(Icons.edit, size: 20), onPressed: () => PaymentForm.open(ctx, s, st, p['month'], payment: p)),
                    IconButton(
                      icon: const Icon(Icons.undo, size: 20, color: C.red),
                      onPressed: () async {
                        if (await confirm(ctx, 'Undo this payment of ${rupee(p['amount'])}?', ok: 'Undo')) s.remove('feePayments', p['id']);
                      },
                    ),
                  ]),
                ),
            ]);
          },
        ),
      );

  Future<void> _whatsapp(BuildContext c, M st, String mk) async {
    var ph = (st['phone'] ?? '').toString().replaceAll(RegExp(r'\D'), '');
    if (ph.length == 11 && ph.startsWith('0')) ph = ph.substring(1);
    if (ph.length == 12 && ph.startsWith('91')) ph = ph.substring(2);
    if (ph.length != 10) return snack(c, 'Add a valid 10-digit guardian phone first');
    final pend = ((st['fee'] as num? ?? 0) - s.paid(st['id'], mk)).clamp(0, double.infinity);
    final msg = 'Hello, this is a gentle reminder that the tuition fee for ${st['name']} for ${mlabel(mk)} is pending: ${rupee(pend)}. '
        'Kindly pay at your convenience. Thank you!';
    final ok = await launchUrl(Uri.parse('https://wa.me/91$ph?text=${Uri.encodeComponent(msg)}'), mode: LaunchMode.externalApplication);
    if (!ok && c.mounted) snack(c, 'Could not open WhatsApp');
  }
}
