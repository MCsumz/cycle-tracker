import 'package:cycle_tracker/models.dart';
import 'package:cycle_tracker/reminders.dart';
import 'package:cycle_tracker/store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Spielt das Handy: Was geplant ist, kommt zu seiner Zeit.
class Phone {
  Phone({this.exact = true}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('dexterous.com/flutter/local_notifications'),
            _call);
  }

  final bool exact;
  final pending = <int, DateTime>{};
  final bodies = <int, String>{};
  final modes = <String>{};
  final shown = <int>{};

  Future<Object?> _call(MethodCall c) async {
    switch (c.method) {
      case 'initialize' || 'requestNotificationsPermission':
        return true;
      case 'canScheduleExactNotifications':
        return exact;
      case 'pendingNotificationRequests':
        return [
          for (final id in pending.keys)
            {'id': id, 'title': '', 'body': bodies[id], 'payload': ''},
        ];
      case 'zonedSchedule':
        final a = c.arguments as Map;
        final id = a['id'] as int;
        pending[id] = DateTime.parse('${a['scheduledDateTime']}Z').toLocal();
        bodies[id] = a['body'] as String;
        modes.add((a['platformSpecifics'] as Map)['scheduleMode'] as String);
      case 'cancel':
        final id = (c.arguments as Map)['id'] as int;
        pending.remove(id);
        shown.remove(id);
      case 'cancelAll':
        pending.clear();
        shown.clear();
      default:
        throw UnimplementedError(c.method);
    }
    return null;
  }

  /// Zeigt, was bis [now] fällig ist. Mit [listed] steht es dabei noch in der
  /// Liste der geplanten, wie gleich nach dem Wecker.
  void ring(DateTime now, {bool listed = false}) {
    for (final id in [
      for (final e in pending.entries)
        if (!e.value.isAfter(now)) e.key
    ]) {
      shown.add(id);
      if (!listed) pending.remove(id);
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DateTime clock;

  Future<(Store, Reminders)> start(Phone phone) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    FlutterLocalNotificationsPlatform.instance =
        AndroidFlutterLocalNotificationsPlugin();
    SharedPreferences.setMockInitialValues(
        {'remind_temperature': 7 * 60 + 30, 'remind_period': true});
    final s = await Store.load(today: dayOf(clock));
    final r = Reminders(s,
        notifier: SystemNotifier(now: () => clock), now: () => clock);
    await r.settled;
    return (s, r);
  }

  for (final listed in [false, true]) {
    test('Am Morgen bleibt die Erinnerung stehen (noch in der Liste: $listed)',
        () async {
      clock = DateTime(2027, 1, 1, 22);
      final phone = Phone();
      final (s, r) = await start(phone);
      expect(phone.pending, hasLength(29));

      // Der Wecker weckt die App, und die bemerkt den neuen Tag.
      clock = DateTime(2027, 1, 2, 7, 30, 0, 40);
      phone.ring(clock, listed: listed);
      expect(phone.shown, hasLength(1));
      r.refresh();
      await r.settled;
      expect(phone.shown, hasLength(1));
      phone.pending.removeWhere((id, _) => phone.shown.contains(id));
      expect(phone.pending.values.first, DateTime(2027, 1, 3, 7, 30));
      expect(phone.pending, hasLength(29));

      // Ist gemessen, wird sie nicht mehr gebraucht.
      clock = DateTime(2027, 1, 2, 7, 35);
      await s.setLog(dayOf(clock), const DayLog(tempCenti: 3652));
      await r.settled;
      expect(phone.shown, isEmpty);
      expect(phone.pending, hasLength(29));
    });
  }

  test('Am nächsten Morgen steht nur die neue da', () async {
    clock = DateTime(2027, 1, 1, 22);
    final phone = Phone();
    final (_, r) = await start(phone);
    for (var day = 2; day < 5; day++) {
      clock = DateTime(2027, 1, day, 7, 30, 1);
      phone.ring(clock);
      r.refresh();
      await r.settled;
      expect(phone.shown, [
        reminderId(
            (at: DateTime(2027, 1, day, 7, 30), kind: ReminderKind.temperature))
      ]);
    }
  });

  test('Andere Uhrzeit, Sprache, aus: nichts Altes bleibt geplant', () async {
    clock = DateTime(2027, 1, 1, 22);
    final phone = Phone();
    // Von einer Version bis 0.9.6.
    phone.pending.addAll({0: DateTime(2027, 1, 2, 9), 31: DateTime(2027, 2)});
    final (s, r) = await start(phone);
    expect(phone.pending, hasLength(29));
    expect(phone.pending.keys.every((id) => id > 1000000), isTrue);

    await r.setTemperature(6 * 60);
    await r.settled;
    expect(phone.pending, hasLength(29));
    expect(phone.pending.values.every((t) => t.hour == 6), isTrue);

    final before = {...phone.bodies};
    await s.setLanguage('hu');
    await r.settled;
    expect(phone.pending, hasLength(29));
    final id = phone.pending.keys.first;
    expect(phone.bodies[id], isNot(before[id]));

    await r.setTemperature(null);
    await r.settled;
    expect(phone.pending, isEmpty);
  });

  test('Pünktlich, wo das Handy es erlaubt', () async {
    clock = DateTime(2027, 1, 1, 22);
    final phone = Phone();
    await start(phone);
    expect(phone.modes, {'exactAllowWhileIdle'});
    final old = Phone(exact: false);
    await start(old);
    expect(old.modes, {'inexactAllowWhileIdle'});
  });

  test('Periode und Temperatur zur selben Minute sind zweierlei', () {
    final at = DateTime(2027, 1, 20, 19);
    final ids = {
      for (final k in ReminderKind.values) reminderId((at: at, kind: k))
    };
    expect(ids, hasLength(2));
    // Android nimmt nur 32 Bit.
    expect(reminderId((at: DateTime(2150), kind: ReminderKind.temperature)),
        lessThan(1 << 31));
  });
}
