import 'package:flutter/material.dart';
import 'batches.dart';
import 'calendar.dart';
import 'fees.dart';
import 'reminders.dart';
import 'settings.dart';
import 'state.dart';
import 'today.dart';
import 'util.dart';
import 'wizard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final s = AppState();
  await s.load();
  runApp(TutorApp(s));
}

class TutorApp extends StatelessWidget {
  final AppState s;
  const TutorApp(this.s, {super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'TutorRoutineManager',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: C.peacock).copyWith(primary: C.peacock, secondary: C.green, error: C.red, surface: Colors.white, onSurface: C.text),
          scaffoldBackgroundColor: C.canvas,
          appBarTheme: const AppBarTheme(backgroundColor: C.peacock, foregroundColor: Colors.white, elevation: 0),
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: Colors.white,
            indicatorColor: C.peacock.withOpacity(.14),
            labelTextStyle: WidgetStateProperty.resolveWith((st) => TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: st.contains(WidgetState.selected) ? C.peacock : C.slate)),
            iconTheme: WidgetStateProperty.resolveWith((st) => IconThemeData(color: st.contains(WidgetState.selected) ? C.peacock : C.slate)),
          ),
          inputDecorationTheme: const InputDecorationTheme(filled: true, fillColor: Colors.white),
          chipTheme: ChipThemeData(selectedColor: C.peacock.withOpacity(.15), checkmarkColor: C.peacock),
        ),
        home: Gate(s),
      );
}

class Gate extends StatefulWidget {
  final AppState s;
  const Gate(this.s, {super.key});
  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> with WidgetsBindingObserver {
  late bool locked = widget.s.settings['pin'] != null;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.paused && widget.s.settings['pin'] != null) setState(() => locked = true);
    if (st == AppLifecycleState.resumed) widget.s.rollOver().then((_) => widget.s.refresh()); // new day → checklist resets, notes roll over
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.s,
        builder: (c, _) {
          final s = widget.s;
          if (locked && s.settings['pin'] != null) return LockScreen(s, onOk: () => setState(() => locked = false));
          if (s.settings['wizardDone'] != true) return Wizard(s);
          return Shell(s);
        },
      );
}

class LockScreen extends StatefulWidget {
  final AppState s;
  final VoidCallback onOk;
  const LockScreen(this.s, {required this.onOk, super.key});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final ctl = TextEditingController();
  bool bad = false;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.lock, size: 48, color: C.peacock),
              const SizedBox(height: 12),
              const Text('TutorRoutineManager', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: C.peacock)),
              const SizedBox(height: 24),
              TextField(
                controller: ctl,
                autofocus: true,
                obscureText: true,
                maxLength: 4,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                style: const TextStyle(fontSize: 28, letterSpacing: 12),
                decoration: InputDecoration(counterText: '', hintText: '••••', errorText: bad ? 'Incorrect PIN' : null, border: const OutlineInputBorder()),
                onChanged: (v) {
                  if (v.length == 4) {
                    if (pinHash(v) == widget.s.settings['pin']) {
                      widget.onOk();
                    } else {
                      setState(() => bad = true);
                      ctl.clear();
                    }
                  }
                },
              ),
            ]),
          ),
        ),
      );
}

class Shell extends StatefulWidget {
  final AppState s;
  const Shell(this.s, {super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;
  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('TutorRoutineManager', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          Text(fmt(DateTime.now()), style: const TextStyle(fontSize: 12, color: Colors.white70)),
        ]),
        actions: [
          IconButton(icon: const Icon(Icons.settings), tooltip: 'Settings', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsPage(s)))),
        ],
      ),
      body: IndexedStack(index: i, children: [TodayTab(s), CalendarTab(s), BatchesTab(s), FeesTab(s), RemindersTab(s)]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (v) => setState(() => i = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: 'Today'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Calendar'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: 'Batches'),
          NavigationDestination(icon: Icon(Icons.currency_rupee), label: 'Fees'),
          NavigationDestination(icon: Icon(Icons.notifications_none), selectedIcon: Icon(Icons.notifications), label: 'Reminders'),
        ],
      ),
    );
  }
}

