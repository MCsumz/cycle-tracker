// Bildschirmfotos: flutter test --update-goldens tool/screens_test.dart
import 'dart:io';

import 'package:cycle_tracker/app_lock.dart';
import 'package:cycle_tracker/main.dart';
import 'package:cycle_tracker/models.dart';
import 'package:cycle_tracker/reminders.dart';
import 'package:cycle_tracker/store.dart';
import 'package:cycle_tracker/sync/home_sync.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final today = DateTime.utc(2026, 12, 23);

Future<void> fonts() async {
  final root = File(Platform.resolvedExecutable).parent.path;
  final dir = Directory(
      '${root.split('/bin/cache').first}/bin/cache/artifacts/material_fonts');
  for (final (family, files) in [
    ('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']),
    ('MaterialIcons', ['MaterialIcons-Regular.otf']),
  ]) {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(File('${dir.path}/$f')
          .readAsBytes()
          .then((b) => ByteData.sublistView(b)));
    }
    await l.load();
  }
}

Future<Store> demo(int cycleDay,
    {bool temps = false,
    bool accepted = true,
    bool history = true,
    String language = 'en'}) async {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues(
      {'accepted': accepted, 'language': language});
  final s = await Store.load(today: today);
  var d = addDays(today, 1 - cycleDay);
  final lengths = [28, 29, 27, 28, 30, 28, 27, 29, 28, 28, 27, 29];
  final starts = [d];
  for (final l in history ? lengths : <int>[]) {
    d = addDays(d, -l);
    starts.add(d);
  }
  for (final p in starts.reversed) {
    await s.addPeriod(p);
    await s.setPeriodEnd(s.periodStartingOn(p)!, addDays(p, 4));
  }
  if (temps) {
    const t = [
      3648,
      3642,
      3645,
      3640,
      3646,
      3643,
      3638,
      3645,
      3641,
      3644,
      3636,
      3668,
      3672,
      3678,
      3675
    ];
    for (var i = 0; i < t.length && i + 4 <= cycleDay; i++) {
      await s.setLog(addDays(starts.first, i + 3), DayLog(tempCenti: t[i]));
    }
  }
  return s;
}

void main() {
  setUpAll(fonts);

  Future<void> shot(WidgetTester t, Store s, String name,
      {String? tab,
      bool dark = false,
      Future<void> Function()? act,
      bool settle = true}) async {
    t.view.physicalSize = const Size(390 * 2, 844 * 2);
    t.view.devicePixelRatio = 2;
    t.platformDispatcher.platformBrightnessTestValue =
        dark ? Brightness.dark : Brightness.light;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    debugDisableShadows = false;
    await t.pumpWidget(CycleTrackerApp(
        store: s,
        sync: HomeSync(s),
        reminders: Reminders(s),
        lock: AppLock(s.prefs)));
    await t.pumpAndSettle();
    if (tab != null) {
      await t.tap(find.text(tab));
      await t.pumpAndSettle();
    }
    if (act != null) await act();
    await t.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    if (settle) await t.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('../docs/screens/$name.png'));
    debugDisableShadows = true;
  }

  testWidgets('home rot', (t) async => shot(t, await demo(12), 'today-red'));
  testWidgets('home dunkel',
      (t) async => shot(t, await demo(20), 'today-dark', dark: true));
  testWidgets('home gruen',
      (t) async => shot(t, await demo(18, temps: true), 'today-green'));
  testWidgets(
      'calendar',
      (t) async =>
          shot(t, await demo(18, temps: true), 'calendar', tab: 'Calendar'));
  testWidgets(
      'kalender dunkel',
      (t) async => shot(t, await demo(12), 'calendar-dark',
          tab: 'Calendar', dark: true));
  testWidgets(
      'cycles',
      (t) async =>
          shot(t, await demo(18, temps: true), 'cycles', tab: 'Cycles'));
  testWidgets(
      'more', (t) async => shot(t, await demo(12), 'more', tab: 'More'));
  testWidgets('start', (t) async {
    final s = await demo(12, accepted: false);
    await shot(t, s, 'start');
  });
  testWidgets('day', (t) async {
    final s = await demo(12);
    await shot(t, s, 'day', tab: 'Calendar', act: () async {
      await t.tap(find.text('23'));
      await t.pumpAndSettle();
    });
  });
  for (final language in ['de', 'hu']) {
    testWidgets('home $language', (t) async {
      final s = await demo(18, temps: true, language: language);
      await shot(t, s, 'today-green-$language');
    });
    testWidgets('kalender $language', (t) async {
      final s = await demo(18, temps: true, language: language);
      await shot(t, s, 'calendar-$language',
          tab: language == 'de' ? 'Kalender' : 'Naptár');
    });
  }
  testWidgets('qr', (t) async {
    final s = await demo(18, temps: true);
    await shot(t, s, 'qr', tab: 'More', act: () async {
      await t.tap(find.text('Show data as QR code'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }, settle: false);
  });
  testWidgets('sync', (t) async {
    final s = await demo(18, temps: true);
    await shot(t, s, 'sync', tab: 'More', act: () async {
      await t.tap(find.text('Automatic at home'));
      await t.pumpAndSettle();
    });
  });
  for (final dark in [true, false]) {
    testWidgets('erster Zyklus dunkel=$dark', (t) async {
      final s = await demo(20, history: false);
      await s.setLog(addDays(today, -7), const DayLog(ovulationPain: true));
      await s.setLog(addDays(today, -6), const DayLog(sex: Sex.protected));
      await shot(t, s, dark ? 'first-cycle-dark' : 'first-cycle',
          tab: 'Calendar', dark: dark);
    });
  }
  testWidgets('Sperre', (t) async {
    final s = await demo(12);
    await AppLock(s.prefs).setPin('1234');
    await shot(t, s, 'lock');
  });
  for (final language in ['en', 'de', 'hu']) {
    testWidgets('Dieses Handy $language', (t) async {
      final s = await demo(12, language: language);
      await shot(t, s, 'more-phone-$language',
          tab: {'en': 'More', 'de': 'Mehr', 'hu': 'Egyéb'}[language],
          act: () async {
        await t.drag(find.byType(Scrollable).first, const Offset(0, -900));
        await t.pumpAndSettle();
      });
    });
  }
  testWidgets('Periodentag', (t) async {
    final s = await demo(3, language: 'de');
    await s.setLog(
        addDays(today, -1), const DayLog(bleeding: Bleeding.heavy, pain: 2),
        wholePeriod: true);
    await shot(t, s, 'day-period-de', tab: 'Kalender', act: () async {
      await t.tap(find.text('23'));
      await t.pumpAndSettle();
    });
  });
}
