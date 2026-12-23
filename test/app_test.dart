import 'dart:io';

import 'package:cycle_tracker/doc.dart';
import 'package:cycle_tracker/main.dart';
import 'package:cycle_tracker/models.dart';
import 'package:cycle_tracker/screens/more.dart';
import 'package:cycle_tracker/screens/qr_screens.dart';
import 'package:cycle_tracker/store.dart';
import 'package:cycle_tracker/sync/home_sync.dart';
import 'package:cycle_tracker/sync/qr_transfer.dart';
import 'package:cycle_tracker/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final today = DateTime.utc(2026, 12, 23);

Future<Store> open(WidgetTester t,
    {bool accepted = true, String language = 'de'}) async {
  t.view.physicalSize = const Size(390 * 3, 844 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues(
      {'accepted': accepted, 'language': language});
  final s = await Store.load(today: today);
  await t.pumpWidget(CycleTrackerApp(store: s, sync: HomeSync(s)));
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

  testWidgets('Strenger Modus lässt sich nur nach Rückfrage ausschalten',
      (t) async {
    final s = await open(t);
    await t.tap(find.text('Mehr'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Strenger Modus'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(s.data.strictMode, isFalse);
    await t.tap(find.text('Strenger Modus'));
    await t.pumpAndSettle();
    expect(s.data.strictMode, isTrue);
    await t.tap(find.text('Strenger Modus'));
    await t.pumpAndSettle();
    await t.tap(find.text('Abbrechen'));
    await t.pumpAndSettle();
    expect(s.data.strictMode, isTrue);
    await t.tap(find.text('Strenger Modus'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ausschalten'));
    await t.pumpAndSettle();
    expect(s.data.strictMode, isFalse);
  });

  testWidgets('Symbole der Statusleiste sind in beiden Designs lesbar',
      (t) async {
    await open(t);
    expect(SystemChrome.latestStyle!.statusBarIconBrightness, Brightness.dark);
    t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    await t.pumpAndSettle();
    expect(SystemChrome.latestStyle!.statusBarIconBrightness, Brightness.light);
  });

  testWidgets('Sprache wechseln', (t) async {
    final s = await open(t);
    await s.setLanguage('en');
    await t.pumpAndSettle();
    expect(find.text('Period has started'), findsOneWidget);
    await s.setLanguage('hu');
    await t.pumpAndSettle();
    expect(find.text('Megjött a menstruáció'), findsOneWidget);
    // Ohne Auswahl gilt die Handy-Sprache, bei unbekannten Englisch.
    t.platformDispatcher.localesTestValue = const [Locale('fr', 'FR')];
    addTearDown(t.platformDispatcher.clearLocalesTestValue);
    await s.setLanguage(null);
    await t.pumpAndSettle();
    expect(find.text('Period has started'), findsOneWidget);
    t.platformDispatcher.localesTestValue = const [Locale('de', 'DE')];
    await t.pumpAndSettle();
    expect(find.text('Periode hat begonnen'), findsOneWidget);
  });

  testWidgets('Text einfügen: zusammenführen, ersetzen, ablehnen', (t) async {
    final s = await open(t);
    await s.addPeriod(today);
    final other = Doc()..set(Doc.periodKey(addDays(today, -28)), '', 5);
    Future<void> paste(String text, String button) async {
      showDialog<void>(
          context: t.element(find.byType(Scaffold)),
          builder: (_) => ImportDialog(store: s));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), text);
      await t.tap(find.text(button));
      await t.pumpAndSettle();
    }

    await paste('Hallo', 'Zusammenführen');
    expect(find.text('Das sind keine Daten aus dem Cycle Tracker.'),
        findsOneWidget);
    await t.tap(find.text('Abbrechen'));
    await t.pumpAndSettle();
    await paste(other.encodeCompact(), 'Zusammenführen');
    expect(s.data.periods, hasLength(2));
    await paste(other.encodeCompact(), 'Ersetzen');
    await t.tap(find.text('Ersetzen').last);
    await t.pumpAndSettle();
    expect(s.data.periods.single.start, addDays(today, -28));
  });

  testWidgets('Alle Daten per QR-Code übertragen', (t) async {
    final s = await open(t);
    await s.addPeriod(addDays(today, -5));
    final other = Doc();
    for (var i = 0; i < 300; i++) {
      other.set(
          Doc.logKey(addDays(today, -i), 'temp'), 3640 + i * 7 % 50, 9 + i);
    }
    final codes = QrTransfer.encode(other);
    expect(codes.length, greaterThan(2));
    late void Function(String) scan;
    final nav = Navigator.of(t.element(find.byType(Scaffold)));
    final result = nav.push<String>(MaterialPageRoute(
        builder: (_) => ScanScreen(
            store: s,
            sync: HomeSync(s),
            camera: (onCode) {
              scan = onCode;
              return const SizedBox();
            })));
    await t.pumpAndSettle();
    scan('https://example.com');
    for (final c in codes.reversed.skip(1)) {
      scan(c);
    }
    await t.pump();
    expect(find.text('${codes.length - 1} von ${codes.length} Teilen'),
        findsOneWidget);
    scan(codes.last);
    await t.pumpAndSettle();
    expect(await result, 'Daten übernommen.');
    expect(s.data.logs, hasLength(300));
    expect(s.data.periods, hasLength(1));
  });

  testWidgets('Zweites Handy bekommt die Verbindung per QR-Code', (t) async {
    final a = await open(t);
    final sync = HomeSync(a);
    await a.prefs.setString('sync_auth', 'ab' * 32);
    await a.prefs.setString('sync_enc', 'cd' * 32);
    await a.prefs.setString('sync_address', '10.0.0.2');
    final code = sync.pairingCode;
    await sync.disconnect();
    expect(sync.configured, isFalse);
    await sync.pair(code);
    expect(sync.address, '10.0.0.2');
    expect(sync.pairingCode, code);
    await expectLater(sync.pair('CTS1:xx'), throwsFormatException);
    expect(sync.pairingCode, code);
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
    for (final language in ['de', 'en', 'hu']) {
      await s.setLanguage(language);
      for (final icon in [
        Icons.today,
        Icons.calendar_month_outlined,
        Icons.insights_outlined,
        Icons.more_horiz
      ]) {
        await t.tap(find
            .descendant(
                of: find.byType(NavigationBar), matching: find.byIcon(icon))
            .last);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: '$language $icon');
      }
      await t.tap(find.byIcon(Icons.today_outlined).last);
      await t.pumpAndSettle();
    }
  });

  test('Versionsnummer in der App stimmt mit pubspec.yaml überein', () {
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: $appVersion+'));
  });

  test('Temperatureingabe', () {
    expect(parseTemp('36,5'), 3650);
    expect(parseTemp(' 36.52 '), 3652);
    expect(parseTemp('97'), isNull);
    expect(parseTemp('abc'), isNull);
  });
}
