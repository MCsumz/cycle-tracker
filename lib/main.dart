import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'app_lock.dart';
import 'log.dart';
import 'reminders.dart';
import 'screens/calendar.dart';
import 'screens/cycles.dart';
import 'screens/home.dart';
import 'screens/more.dart';
import 'screens/onboarding.dart';
import 'store.dart';
import 'sync/home_sync.dart';
import 'screens/update_view.dart';
import 'ui.dart';
import 'update.dart';
import 'version.dart';
import 'widgets/glass_bar.dart';
import 'widgets/keyboard_dismisser.dart';
import 'widgets/liquid_glass.dart';
import 'widgets/motion.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await Store.load();
  unawaited(appLog.init(store.prefs, getApplicationSupportDirectory()));
  appLog.add('start $appVersion');
  final show = FlutterError.onError;
  FlutterError.onError = (d) {
    appLog.error('error', d.exception, d.stack);
    // Vielleicht gibt es kein Später.
    unawaited(appLog.save());
    show?.call(d);
  };
  PlatformDispatcher.instance.onError = (e, stack) {
    appLog.error('error', e, stack);
    unawaited(appLog.save());
    return false;
  };
  WidgetsBinding.instance.addTimingsCallback(frames.onTimings);
  // Lädt nebenbei, bis dahin ist das Menü deckend.
  GlassShader.load(
      onError: (e) =>
          appLog.error('glass', e)).then((_) => appLog.add(
      'glass: ${GlassShader.program.value != null ? 'ready' : 'not supported'}'));
  final lock = AppLock(store.prefs);
  watchPreview(lock);
  runApp(CycleTrackerApp(
    store: store,
    sync: HomeSync(store)..logChanges(),
    reminders: Reminders(store),
    lock: lock,
    updater: Updater(store.prefs),
  ));
}

final frames = FrameStats(appLog);

class CycleTrackerApp extends StatelessWidget {
  const CycleTrackerApp(
      {super.key,
      required this.store,
      required this.sync,
      required this.reminders,
      required this.lock,
      required this.updater});
  final Store store;
  final HomeSync sync;
  final Reminders reminders;
  final AppLock lock;
  final Updater updater;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) => MaterialApp(
          title: 'Cycle Tracker',
          debugShowCheckedModeBanner: false,
          navigatorObservers: [frames],
          theme: buildTheme(Brightness.light, store.accent),
          darkTheme: buildTheme(Brightness.dark, store.accent),
          themeMode: store.themeMode,
          // Der Übergang baute sonst 200 ms lang in jedem Bild alles neu.
          themeAnimationStyle: AnimationStyle.noAnimation,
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
            child: KeyboardDismisser(
              child: LockGate(lock: lock, child: child!),
            ),
          ),
          home: store.data.accepted
              ? Shell(
                  store: store,
                  sync: sync,
                  reminders: reminders,
                  lock: lock,
                  updater: updater)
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
      required this.lock,
      required this.updater});
  final Store store;
  final HomeSync sync;
  final Reminders reminders;
  final AppLock lock;
  final Updater updater;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _tab = 0;
  final _drag = TabDrag(4);

  void _select(int i) {
    frames.page = const ['today', 'calendar', 'cycles', 'more'][i];
    setState(() => _tab = i);
  }

  // Bleibt die App über Mitternacht offen, muss die Farbe mitwechseln.
  late final Timer _clock;

  /// Auch solange die App offen bleibt, kann eine neue Version erscheinen.
  /// Wie oft GitHub wirklich gefragt wird, bestimmt [Updater.checkIfDue].
  late final Timer _updateClock;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.sync.setForeground(true);
    _clock = Timer.periodic(
      const Duration(seconds: 30),
      (_) => widget.store.refreshDay(),
    );
    _updateClock =
        Timer.periodic(const Duration(minutes: 1), (_) => _lookAgain());
    widget.lock.addListener(_onLock);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkUpdate();
    });
  }

  bool _asking = false;

  void _onLock() {
    _tellUpdater();
    _askUpdate();
  }

  /// Ein begonnenes Update läuft weiter, sobald die App offen und entsperrt
  /// ist.
  void _tellUpdater() => widget.updater.setFront(_inFront);

  bool get _inFront {
    final state = WidgetsBinding.instance.lifecycleState;
    return !widget.lock.covered &&
        (state == null || state == AppLifecycleState.resumed);
  }

  Future<void> _lookAgain() async {
    if (!_inFront) return;
    await widget.updater.checkIfDue();
    await _askUpdate();
  }

  Future<void> _checkUpdate() async {
    await widget.updater.tidy();
    if (!mounted) return;
    _tellUpdater();
    await widget.updater.checkIfDue();
    _askUpdate();
  }

  /// Fragt nur, wenn gerade nichts anderes offen ist und niemand tippt, und nie
  /// über der Sperre. Sonst bleibt der Punkt bei Mehr, und es wird gleich
  /// wieder versucht, siehe [_updateClock].
  Future<void> _askUpdate() async {
    if (!mounted ||
        _asking ||
        !_inFront ||
        View.of(context).viewInsets.bottom > 0 ||
        !widget.updater.shouldAsk ||
        widget.updater.wanted ||
        !(ModalRoute.of(context)?.isCurrent ?? false)) {
      return;
    }
    _asking = true;
    await showUpdateSheet(context, widget.updater);
    _asking = false;
  }

  @override
  void dispose() {
    _clock.cancel();
    _updateClock.cancel();
    _drag.dispose();
    widget.lock.removeListener(_onLock);
    WidgetsBinding.instance.removeObserver(this);
    widget.sync.setForeground(false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _tellUpdater();
    if (state == AppLifecycleState.resumed) {
      widget.store.refreshDay();
      widget.reminders.refresh();
      _checkUpdate();
      widget.sync.setForeground(true);
    } else if (state == AppLifecycleState.hidden) {
      widget.sync.setForeground(false);
      frames.flush();
      unawaited(appLog.save());
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final sync = widget.sync;
    final l = context.l;
    return Scaffold(
      // Der Inhalt läuft unter der Leiste durch.
      extendBody: true,
      appBar: AppBar(
        // Wechselt schon beim Ziehen, sobald mehr von der neuen zu sehen ist.
        title: ListenableBuilder(
          listenable: _drag,
          builder: (context, _) {
            final tab = _drag.at?.round() ?? _tab;
            return AnimatedSwitcher(
              duration: Duration(milliseconds: motionOff(context) ? 0 : 360),
              // Erst geht der alte Titel, dann kommt der neue.
              switchInCurve: const Interval(.45, 1),
              switchOutCurve: const Interval(.45, 1),
              transitionBuilder: (child, t) => FadeTransition(
                opacity: t,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, .4), end: Offset.zero)
                      .animate(CurvedAnimation(
                          parent: t, curve: Curves.easeOutCubic)),
                  child: child,
                ),
              ),
              layoutBuilder: (current, previous) => Stack(
                  alignment: AlignmentDirectional.centerStart,
                  children: [...previous, if (current != null) current]),
              child: Text(
                  key: ValueKey(tab),
                  [
                    'Cycle Tracker',
                    l.tabCalendar,
                    l.tabCycles,
                    l.tabMore,
                  ][tab]),
            );
          },
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: SlidingTabs(
          index: _tab,
          drag: _drag,
          onSelected: _select,
          builder: (tab) => switch (tab) {
            0 => HomeScreen(store: store, sync: sync),
            1 => CalendarScreen(store: store, sync: sync),
            2 => CyclesScreen(store: store, sync: sync),
            _ => MoreScreen(
                store: store,
                sync: sync,
                reminders: widget.reminders,
                lock: widget.lock,
                updater: widget.updater),
          },
        ),
      ),
      bottomNavigationBar: ListenableBuilder(
          listenable: widget.updater,
          builder: (context, _) => GlassBar(
                index: _tab,
                drag: _drag,
                glass: widget.store.glassMenu,
                onSelected: _select,
                tabs: [
                  (
                    icon: Icons.today_outlined,
                    selected: Icons.today,
                    label: l.tabToday,
                    badge: null
                  ),
                  (
                    icon: Icons.calendar_month_outlined,
                    selected: Icons.calendar_month,
                    label: l.tabCalendar,
                    badge: null
                  ),
                  (
                    icon: Icons.insights_outlined,
                    selected: Icons.insights,
                    label: l.tabCycles,
                    badge: null
                  ),
                  (
                    icon: Icons.more_horiz,
                    selected: Icons.more_horiz,
                    label: l.tabMore,
                    badge: widget.updater.available == null ||
                            widget.updater.skipped
                        ? null
                        : l.updateFound(widget.updater.available!.version)
                  ),
                ],
              )),
    );
  }
}
