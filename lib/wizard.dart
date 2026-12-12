import 'package:flutter/material.dart';
import 'forms.dart';
import 'state.dart';
import 'util.dart';
import 'widgets.dart';

class Wizard extends StatefulWidget {
  final AppState s;
  final VoidCallback? onDone;
  const Wizard(this.s, {this.onDone, super.key});
  @override
  State<Wizard> createState() => _WizardState();
}

class _WizardState extends State<Wizard> {
  int step = 0;
  String? batchId;
  final added = <String>[];

  Future<void> finish() async {
    await widget.s.setSetting('wizardDone', true);
    widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Add your first batch', 'Add students', 'Before Leaving checklist'];
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
            child: Row(children: [
              Expanded(child: Text('Step ${step + 1} of 3', style: const TextStyle(color: C.slate, fontWeight: FontWeight.w600))),
              TextButton(onPressed: finish, child: const Text('Skip & Start Empty')),
            ]),
          ),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: LinearProgressIndicator(value: (step + 1) / 3, color: C.peacock, backgroundColor: C.border, minHeight: 6)),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('TutorRoutineManager', style: TextStyle(color: C.green.withOpacity(.9), fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(titles[step], style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: C.peacock)),
                const SizedBox(height: 16),
                if (step == 0)
                  BatchForm(widget.s, key: const ValueKey('wb'), saveLabel: 'Save & Next', onSaved: (m) => setState(() {
                        batchId = m['id'];
                        step = 1;
                      })),
                if (step == 1) ...[
                  if (added.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Wrap(spacing: 6, children: [for (final a in added) Chip(label: Text(a))])),
                  StudentForm(widget.s, key: const ValueKey('ws'), batchId: batchId, reset: true, saveLabel: 'Add Student', onSaved: (m) => setState(() => added.add(m['name']))),
                  const SizedBox(height: 8),
                  SizedBox(width: double.infinity, child: OutlinedButton(onPressed: () => setState(() => step = 2), child: Text(added.isEmpty ? 'Skip students' : 'Next'))),
                ],
                if (step == 2) ChecklistEditor(widget.s, onDone: finish, doneLabel: 'Finish'),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
