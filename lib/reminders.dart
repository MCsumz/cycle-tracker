import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'engine.dart';
import 'l10n/app_localizations.dart';
import 'models.dart';
import 'store.dart';

enum ReminderKind { period, temperature }

typedef Reminder = ({DateTime at, ReminderKind kind});

/// Die Nummer einer Erinnerung beim Handy sagt, wann sie kommt.
int reminderId(Reminder r) =>
    r.at.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute * 16 +
    r.kind.index;

/// Was von [pending] beim neuen Planen weg soll. Was seine Zeit schon hatte,
/// bleibt: Der Wecker einer Erinnerung weckt auch die App, und plant die dann
/// neu, würde sie sonst die eben gezeigte gleich wieder löschen.
List<int> outdatedReminders(
    Iterable<int> pending, List<Reminder> plan, DateTime now) {
  final wanted = {for (final r in plan) reminderId(r)};
  final minute = now.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute;
  return [
    for (final id in pending)
      // Bis 0.9.6 waren es einfach Nummern ab 0.
      if (id < 1000000 || id ~/ 16 > minute && !wanted.contains(id)) id,
  ];
}

/// Welche Erinnerungen ab [now] anstehen. Jede ist ein einzelner Termin in
/// Ortszeit: So stimmt die Uhrzeit auch nach der Zeitumstellung, und wer schon
/// eingetragen hat, wird nicht mehr erinnert.
List<Reminder> planReminders(
  CycleEngine engine,
  DateTime now, {
  required bool period,
  required int? temperatureMinutes,
}) {
  final next = engine.nextPeriod;
  final today = dayOf(now);
  return [
    if (period && next != null)
      for (final late in const [0, 2, 5])
        (
          at: DateTime(next.year, next.month, next.day + late, 19),
          kind: ReminderKind.period,
        ),
    if (temperatureMinutes != null)
      for (var i = 0; i < 30; i++)
        if (engine.data.logs[dayKey(addDays(today, i))]?.tempCenti == null)
          (
            at: DateTime(
                now.year, now.month, now.day + i, 0, temperatureMinutes),
            kind: ReminderKind.temperature,
          ),
  ].where((r) => r.at.isAfter(now)).toList();
}

/// Zugang zu den Benachrichtigungen des Handys, in Tests ersetzbar.
abstract class Notifier {
  Future<bool> askPermission();

  /// Plant [reminders] statt der bisherigen. [done] ist erledigt und
  /// verschwindet auch, wenn es schon gezeigt wird.
  Future<void> replaceAll(List<Reminder> reminders, AppLocalizations l,
      {List<Reminder> done = const []});
}

class SystemNotifier implements Notifier {
  SystemNotifier({DateTime Function()? now}) : _now = now ?? DateTime.now;
  final DateTime Function() _now;
  final _plugin = FlutterLocalNotificationsPlugin();
  late final Future<void> _ready = _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
  );

  @override
  Future<bool> askPermission() async {
    await _ready;
    final granted = Platform.isIOS
        ? await _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, sound: true)
        : await _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
    return granted ?? false;
  }

  @override
  Future<void> replaceAll(List<Reminder> reminders, AppLocalizations l,
      {List<Reminder> done = const []}) async {
    await _ready;
    final pending = await _plugin.pendingNotificationRequests();
    for (final id in {
      ...outdatedReminders(pending.map((p) => p.id), reminders, _now()),
      ...done.map(reminderId),
    }) {
      await _plugin.cancel(id: id);
    }
    // Ungenau kommt sie bis zu eine Stunde später, für die Temperatur gleich
    // nach dem Aufwachen zu spät.
    final exact = await _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.canScheduleExactNotifications() ??
        false;
    for (final r in reminders) {
      if (!r.at.isAfter(_now())) continue;
      // Gibt es die Nummer schon, wird sie ersetzt.
      await _plugin.zonedSchedule(
        id: reminderId(r),
        // Am Sperrbildschirm soll nicht stehen, worum es geht.
        title: 'Cycle Tracker',
        body: switch (r.kind) {
          ReminderKind.period => l.notifyPeriod,
          ReminderKind.temperature => l.notifyTemperature,
        },
        scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails('reminders', l.reminders),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}

/// Einstellungen und Planung der Erinnerungen, nur für dieses Handy.
class Reminders extends ChangeNotifier {
  Reminders(this.store, {Notifier? notifier, DateTime Function()? now})
      : _notifier = notifier ?? SystemNotifier(),
        _now = now ?? DateTime.now {
    store.addListener(refresh);
    refresh();
  }

  static const _periodKey = 'remind_period';
  static const _temperatureKey = 'remind_temperature';

  final Store store;
  final Notifier _notifier;
  final DateTime Function() _now;
  String? _planned;
  Future<void> _work = Future.value();

  bool get period => store.prefs.getBool(_periodKey) ?? false;

  /// Uhrzeit in Minuten nach Mitternacht, null = aus.
  int? get temperatureMinutes => store.prefs.getInt(_temperatureKey);

  /// false, wenn das Handy Benachrichtigungen nicht erlaubt.
  Future<bool> setPeriod(bool on) async {
    if (on && !await _notifier.askPermission()) return false;
    await store.prefs.setBool(_periodKey, on);
    _changed();
    return true;
  }

  Future<bool> setTemperature(int? minutes) async {
    if (minutes != null && !await _notifier.askPermission()) return false;
    minutes == null
        ? await store.prefs.remove(_temperatureKey)
        : await store.prefs.setInt(_temperatureKey, minutes);
    _changed();
    return true;
  }

  void _changed() {
    refresh();
    notifyListeners();
  }

  /// Plant neu, falls sich an den Terminen oder der Sprache etwas ändert.
  void refresh() {
    final now = _now();
    final minutes = temperatureMinutes;
    final plan = planReminders(store.engine, now,
        period: period, temperatureMinutes: minutes);
    // Die Temperatur von heute steht schon da, und für die der letzten Tage
    // ist es zu spät.
    final measured = store.log(dayOf(now)).tempCenti != null;
    final done = [
      if (minutes != null)
        for (var ago = measured ? 0 : 1; ago <= 7; ago++)
          (
            at: DateTime(now.year, now.month, now.day - ago, 0, minutes),
            kind: ReminderKind.temperature,
          ),
    ];
    final language = _language;
    final key = '$language $plan $done';
    final off = !period && minutes == null;
    if (key == _planned || (_planned == null && off)) return;
    _planned = key;
    _work = _work.then((_) async {
      if (_planned != key) return;
      try {
        await _notifier.replaceAll(
            plan, lookupAppLocalizations(Locale(language)),
            done: done);
      } catch (e) {
        // Beim nächsten Öffnen wieder versuchen.
        debugPrint('Erinnerungen: $e');
        if (_planned == key) _planned = '';
      }
    });
  }

  String get _language {
    const known = ['de', 'en', 'hu'];
    if (store.language != null) return store.language!;
    for (final l in PlatformDispatcher.instance.locales) {
      if (known.contains(l.languageCode)) return l.languageCode;
    }
    return 'en';
  }

  @visibleForTesting
  Future<void> get settled => _work;

  @override
  void dispose() {
    store.removeListener(refresh);
    super.dispose();
  }
}
