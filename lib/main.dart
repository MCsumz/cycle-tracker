import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_lock.dart';
import 'reminders.dart';
import 'screens/calendar.dart';
import 'screens/cycles.dart';
import 'screens/home.dart';
import 'screens/more.dart';
import 'screens/onboarding.dart';
import 'store.dart';
import 'sync/home_sync.dart';
import 'ui.dart';
import 'widgets/glow.dart';
import 'widgets/motion.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await Store.load();
  final lock = AppLock(store.prefs);
  watchPreview(lock);
  runApp(CycleTrackerApp(
    store: store,
    sync: HomeSync(store),
    reminders: Reminders(store),
    lock: lock,
  ));
}

class CycleTrackerApp extends StatelessWidget {
  const CycleTrackerApp(
      {super.key,
      required this.store,
      required this.sync,
      required this.reminders,
      required this.lock});
  final Store store;
  final HomeSync sync;
  final Reminders reminders;
  final AppLock lock;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) => MaterialApp(
          title: 'Cycle Tracker',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          locale: store.language == null ? null : Locale(store.language!),
          // Die Länder bestimmen Datumsformat und Wochenbeginn. Englisch
          // steht vorne und gilt damit für alle anderen Handy-Sprachen.
          supportedLocales: const [
            Locale('en', 'GB'),
            Locale('de', 'AT'),
            Locale('hu'),
          ],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          // Für Seiten ohne AppBar.
          builder: (context, child) => AnnotatedRegion(
            value: Theme.of(context).appBarTheme.systemOverlayStyle!,
            child: LockGate(lock: lock, child: child!),
          ),
          home: store.data.accepted
              ? Shell(
                  store: store, sync: sync, reminders: reminders, lock: lock)
              : Onboarding(store: store, sync: sync),
        ),
      );
}

class Shell extends StatefulWidget {
  const Shell(
      {super.key,
      required this.store,
      required this.sync,
      required this.reminders,
      required this.lock});
  final Store store;
  final HomeSync sync;
  final Reminders reminders;
  final AppLock lock;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _tab = 0;

  // Bleibt die App über Mitternacht offen, muss die Farbe mitwechseln.
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.sync.setForeground(true);
    _clock = Timer.periodic(
      const Duration(seconds: 30),
      (_) => widget.store.refreshDay(),
    );
  }

  @override
  void dispose() {
    _clock.cancel();
    WidgetsBinding.instance.removeObserver(this);
    widget.sync.setForeground(false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.store.refreshDay();
      widget.reminders.refresh();
      widget.sync.setForeground(true);
    } else if (state == AppLifecycleState.hidden) {
      widget.sync.setForeground(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final sync = widget.sync;
    final l = context.l;
    final scheme = Theme.of(context).colorScheme;
    Widget pop(IconData icon) => NavPop(
        color: scheme.primary,
        child: Icon(icon, color: scheme.onSecondaryContainer));
    return Scaffold(
      appBar: AppBar(
        title: AnimatedSwitcher(
          duration: Duration(milliseconds: motionOff(context) ? 0 : 360),
          // Erst geht der alte Titel, dann kommt der neue.
          switchInCurve: const Interval(.45, 1),
          switchOutCurve: const Interval(.45, 1),
          transitionBuilder: (child, t) => FadeTransition(
            opacity: t,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, .4), end: Offset.zero)
                  .animate(
                      CurvedAnimation(parent: t, curve: Curves.easeOutCubic)),
              child: child,
            ),
          ),
          layoutBuilder: (current, previous) => Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [...previous, if (current != null) current]),
          child: Text(
              key: ValueKey(_tab),
              [
                'Cycle Tracker',
                l.tabCalendar,
                l.tabCycles,
                l.tabMore,
              ][_tab]),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SlidingTabs(
          index: _tab,
          builder: (tab) => switch (tab) {
            0 => HomeScreen(store: store, sync: sync),
            1 => CalendarScreen(store: store, sync: sync),
            2 => CyclesScreen(store: store, sync: sync),
            _ => MoreScreen(
                store: store,
                sync: sync,
                reminders: widget.reminders,
                lock: widget.lock),
          },
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          if (i != _tab) HapticFeedback.selectionClick();
          setState(() => _tab = i);
        },
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.today_outlined),
              selectedIcon: pop(Icons.today),
              label: l.tabToday),
          NavigationDestination(
              icon: const Icon(Icons.calendar_month_outlined),
              selectedIcon: pop(Icons.calendar_month),
              label: l.tabCalendar),
          NavigationDestination(
              icon: const Icon(Icons.insights_outlined),
              selectedIcon: pop(Icons.insights),
              label: l.tabCycles),
          NavigationDestination(
              icon: const Icon(Icons.more_horiz),
              selectedIcon: pop(Icons.more_horiz),
              label: l.tabMore),
        ],
      ),
    );
  }
}
