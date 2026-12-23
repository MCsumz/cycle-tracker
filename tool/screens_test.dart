// Bildschirmfotos: flutter test --update-goldens tool/screens_test.dart
import 'dart:io';

import 'package:cycle_tracker/main.dart';
import 'package:cycle_tracker/models.dart';
import 'package:cycle_tracker/store.dart';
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

Future<Store> demo(int cycleDay, {bool temps = false}) async {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  final s = await Store.load(today: today);
  s.data.accepted = true;
  var d = addDays(today, 1 - cycleDay);
  final lengths = [28, 29, 27, 28, 30, 28, 27, 29, 28, 28, 27, 29];
  final starts = [d];
  for (final l in lengths) {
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
      {String? tab, bool dark = false, Future<void> Function()? act}) async {
    t.view.physicalSize = const Size(390 * 2, 844 * 2);
    t.view.devicePixelRatio = 2;
    t.platformDispatcher.platformBrightnessTestValue =
        dark ? Brightness.dark : Brightness.light;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    debugDisableShadows = false;
    await t.pumpWidget(CycleTrackerApp(store: s));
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
    await t.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('../docs/screens/$name.png'));
    debugDisableShadows = true;
  }

  testWidgets('home rot', (t) async => shot(t, await demo(12), 'heute-rot'));
  testWidgets('home gruen',
      (t) async => shot(t, await demo(18, temps: true), 'heute-gruen'));
  testWidgets(
      'kalender',
      (t) async =>
          shot(t, await demo(18, temps: true), 'kalender', tab: 'Kalender'));
  testWidgets(
      'kalender dunkel',
      (t) async => shot(t, await demo(12), 'kalender-dunkel',
          tab: 'Kalender', dark: true));
  testWidgets(
      'zyklen',
      (t) async =>
          shot(t, await demo(18, temps: true), 'zyklen', tab: 'Zyklen'));
  testWidgets(
      'mehr', (t) async => shot(t, await demo(12), 'mehr', tab: 'Mehr'));
  testWidgets('start', (t) async {
    final s = await demo(12);
    s.data.accepted = false;
    await shot(t, s, 'start');
  });
  testWidgets('tag', (t) async {
    final s = await demo(12);
    await shot(t, s, 'tag', tab: 'Kalender', act: () async {
      await t.tap(find.text('23'));
      await t.pumpAndSettle();
    });
  });
}
