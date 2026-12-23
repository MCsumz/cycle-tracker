import 'package:cycle_tracker/main.dart';
import 'package:cycle_tracker/models.dart';
import 'package:cycle_tracker/store.dart';
import 'package:cycle_tracker/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final today = DateTime.utc(2026, 12, 23);

Future<Store> open(WidgetTester t, {bool accepted = true}) async {
  t.view.physicalSize = const Size(390 * 3, 844 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  final s = await Store.load(today: today);
  s.data.accepted = accepted;
  await t.pumpWidget(CycleTrackerApp(store: s));
  await t.pumpAndSettle();
  return s;
}

void main() {
  testWidgets('Erster Start: Hinweise müssen bestätigt werden', (t) async {
    final s = await open(t, accepted: false);
    expect(find.text('Cycle Tracker'), findsOneWidget);
    await t.tap(find.text('Weiter'));
    await t.pumpAndSettle();
    expect(find.text('Bisherige Perioden'), findsNothing);
    await t.scrollUntilVisible(find.byType(CheckboxListTile), 200,
        scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.byType(CheckboxListTile));
    await t.pumpAndSettle();
    await t.tap(find.byType(CheckboxListTile));
    await t.pumpAndSettle();
    await t.tap(find.text('Weiter'));
    await t.pumpAndSettle();
    await t.tap(find.text('Letzte Periode eintragen'));
    await t.pumpAndSettle();
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(s.data.periods.single.start, today);
    await t.tap(find.text('Los geht’s'));
    await t.pumpAndSettle();
    expect(find.text('Roter Tag'), findsOneWidget);
    expect((await Store.load(today: today)).data.accepted, isTrue);
  });

  testWidgets('Periode beginnen und beenden', (t) async {
    final s = await open(t);
    expect(find.text('Keine Aussage'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Periode hat begonnen'), 200,
        scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Periode hat begonnen'));
    await t.pumpAndSettle();
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(s.data.periods.single.end, isNull);
    await t.tap(find.text('Periode ist zu Ende'));
    await t.pumpAndSettle();
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(s.data.periods.single.length, 1);
  });

  testWidgets('Tag eintragen: Temperatur wird geprüft und gespeichert',
      (t) async {
    final s = await open(t);
    await s.addPeriod(addDays(today, -10));
    await t.pumpAndSettle();
    await t.tap(find.text('Kalender'));
    await t.pumpAndSettle();
    await t.tap(find.text('23'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, '365');
    await t.pumpAndSettle();
    expect(find.text('Wert zwischen 34 und 42 °C'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, '36,52');
    await t.pumpAndSettle();
    await t.tap(find.text('Speichern'));
    await t.pumpAndSettle();
    expect(s.log(today).tempCenti, 3652);
    expect((await Store.load(today: today)).log(today).tempCenti, 3652);
  });

  testWidgets('Kurzer Abstand fragt nach einer Zwischenblutung', (t) async {
    final s = await open(t);
    await s.addPeriod(addDays(today, -14));
    await t.pumpAndSettle();
    await t.tap(find.text('Kalender'));
    await t.pumpAndSettle();
    await t.tap(find.text('23'));
    await t.pumpAndSettle();
    await t.tap(find.text('Periode beginnt'));
    await t.pumpAndSettle();
    expect(find.text('Wirklich eine neue Periode?'), findsOneWidget);
    await t.tap(find.text('Abbrechen'));
    await t.pumpAndSettle();
    expect(s.data.periods, hasLength(1));
  });

  testWidgets('Datenübernahme auf ein zweites Gerät', (t) async {
    final s = await open(t);
    await s.addPeriod(addDays(today, -28));
    await s.addPeriod(today);
    final text = s.export();
    SharedPreferences.setMockInitialValues({});
    final other = await Store.load(today: today);
    await other.import(text);
    expect(other.data.periods.map((p) => p.start),
        s.data.periods.map((p) => p.start));
    expect(() => other.import('Hallo'), throwsFormatException);
    expect(other.data.periods, hasLength(2));
  });

  testWidgets('Große Schrift und kleines Handy laufen nicht über', (t) async {
    final s = await open(t);
    for (var i = 13; i >= 0; i--) {
      await s.addPeriod(addDays(today, -10 - 28 * i));
    }
    t.view.physicalSize = const Size(320 * 2, 568 * 2);
    t.view.devicePixelRatio = 2;
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull, reason: 'Heute');
    for (final icon in [
      Icons.calendar_month_outlined,
      Icons.insights_outlined,
      Icons.more_horiz
    ]) {
      await t.tap(find.byIcon(icon).last);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: '$icon');
    }
  });

  test('Temperatureingabe', () {
    expect(parseTemp('36,5'), 3650);
    expect(parseTemp(' 36.52 '), 3652);
    expect(parseTemp('97'), isNull);
    expect(parseTemp('abc'), isNull);
  });
}
