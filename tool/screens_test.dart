// Bildschirmfotos: flutter test --update-goldens tool/screens_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:cycle_tracker/app_lock.dart';
import 'package:cycle_tracker/l10n/app_localizations.dart';
import 'package:cycle_tracker/main.dart';
import 'package:cycle_tracker/models.dart';
import 'package:cycle_tracker/reminders.dart';
import 'package:cycle_tracker/report.dart';
import 'package:cycle_tracker/store.dart';
import 'package:cycle_tracker/sync/home_sync.dart';
import 'package:cycle_tracker/ui.dart' show Accent;
import 'package:cycle_tracker/update.dart';
import 'package:cycle_tracker/version.dart';
import 'package:cycle_tracker/screens/update_view.dart';
import 'package:cycle_tracker/widgets/glass_bar.dart';
import 'package:cycle_tracker/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final today = DateTime.utc(2026, 12, 23);

Future<void> fonts() async {
  final root = Platform.environment['SCREENS_FLUTTER'] ??
      File(Platform.resolvedExecutable).parent.path;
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

class NoUpdates extends UpdateClient {
  @override
  Future<Release?> latest() async => null;
}

/// Eine neue Version mit Text, wie sie im Fenster erscheint.
/// Immer eine Version weiter als die App, sonst bietet sie es nicht an.
class FoundUpdate extends UpdateClient {
  static final version = () {
    final [major, minor, _] = appVersion.split('.').map(int.parse).toList();
    return '$major.${minor + 1}.0';
  }();

  @override
  Future<Release?> latest() async => Release(
      version,
      Uri.parse('https://example.com/Cycle-Tracker-$version.apk'),
      60 << 20,
      'a' * 64,
      '**This is not an effective method of contraception.** Use a proven '
      'one.\n\n'
      '**New**\n\n'
      '- **Liquid glass menu:** the page shines through the menu.\n'
      '- **Colors:** seven app colors, light or dark. Red and green days '
      'keep their colors.\n\n'
      '**Changed**\n\n'
      '- Tapping a page further away slides through all pages in between.\n\n'
      'The calculation and the home server are unchanged.');
}

class NoPhone extends UpdatePhone {
  @override
  bool get canInstall => true;
  @override
  Future<Directory> folder() async => Directory.systemTemp.createTempSync();
}

class AwaySync extends HomeSync {
  AwaySync(super.store);
  @override
  bool get isAway => true;
  @override
  Future<void> check() async {}
}

void main() {
  setUpAll(fonts);
  standingMotion = false;

  Future<void> shot(WidgetTester t, Store s, String name,
      {String? tab,
      bool dark = false,
      Future<void> Function()? act,
      HomeSync? sync,
      UpdateClient? updates,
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
        sync: sync ?? HomeSync(s),
        reminders: Reminders(s),
        lock: AppLock(s.prefs),
        updater: Updater(s.prefs,
            client: updates ?? NoUpdates(), phone: NoPhone())));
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

  /// Öffnet auf der Seite „Mehr“ eine Gruppe.
  Future<void> group(WidgetTester t, String title, {double at = .5}) async {
    await t.scrollUntilVisible(find.text(title), 100,
        scrollable: find.byType(Scrollable).first);
    await Scrollable.ensureVisible(t.element(find.text(title)), alignment: .5);
    await t.pumpAndSettle();
    await t.tap(find.text(title));
    await t.pumpAndSettle();
    await Scrollable.ensureVisible(t.element(find.text(title)), alignment: at);
    await t.pumpAndSettle();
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
  testWidgets('update', (t) async {
    final s = await demo(18, temps: true);
    await shot(t, s, 'update', updates: FoundUpdate());
    expect(find.byType(UpdateSheet), findsOneWidget);
  });
  testWidgets('changes', (t) async {
    final s = await demo(12);
    await shot(t, s, 'changes', tab: 'More', dark: true, act: () async {
      await group(t, 'About the app');
      await t.scrollUntilVisible(find.text("What's new"), 300,
          scrollable: find.byType(Scrollable).first);
      await Scrollable.ensureVisible(t.element(find.text("What's new")),
          alignment: .5);
      await t.pumpAndSettle();
      await t.runAsync(() async {
        await t.tap(find.text("What's new"));
        await t.pump();
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await t.pumpAndSettle();
    });
  });
  testWidgets('colors', (t) async {
    final s = await demo(18, temps: true);
    await s.setAccent(Accent.violet);
    await shot(t, s, 'colors', tab: 'More', act: () async {
      await group(t, 'Appearance and language');
      await t.scrollUntilVisible(find.byTooltip('Violet'), 300,
          scrollable: find.byType(Scrollable).first);
      await Scrollable.ensureVisible(t.element(find.byTooltip('Violet')),
          alignment: .45);
      await t.pumpAndSettle();
    });
  });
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
  testWidgets('hint in the dark', (t) async {
    final s = await demo(18, temps: true);
    await s.setSpecialSituation(true);
    await shot(t, s, 'hint-dark', dark: true, act: () async {
      await t.drag(find.byType(Scrollable).first, const Offset(0, -700));
      await t.pumpAndSettle();
    });
  });
  testWidgets('error and message in the dark', (t) async {
    final s = await demo(12);
    await shot(t, s, 'error-dark', tab: 'Calendar', dark: true, act: () async {
      await t.tap(find.text('23'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, '20');
    });
    Navigator.of(t.element(find.byType(TextField).first)).pop();
    await t.pumpAndSettle();
    ScaffoldMessenger.of(t.element(find.byType(Scaffold).first)).showSnackBar(
        SnackBar(
            content: const Text('This file holds no data of Cycle Tracker'),
            action: SnackBarAction(label: 'Log', onPressed: () {})));
    debugDisableShadows = false;
    await t.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('../docs/screens/message-dark.png'));
    debugDisableShadows = true;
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
      await group(t, 'Several phones');
      await t.tap(find.text('Show data as QR code'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }, settle: false);
  });
  testWidgets('sync', (t) async {
    final s = await demo(18, temps: true);
    await shot(t, s, 'sync', tab: 'More', act: () async {
      await group(t, 'Several phones');
      await t.tap(find.text('Automatic sync'));
      await t.pumpAndSettle();
    });
  });
  for (final dark in [true, false]) {
    testWidgets('erster Zyklus dunkel=$dark', (t) async {
      final s = await demo(16, history: false);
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
        await group(
            t,
            {
              'en': 'Appearance and language',
              'de': 'Darstellung und Sprache',
              'hu': 'Megjelenés és nyelv'
            }[language]!,
            at: .3);
      });
    });
    testWidgets('Ende der Seite $language', (t) async {
      final s = await demo(12, language: language);
      await shot(t, s, 'more-end-$language',
          tab: {'en': 'More', 'de': 'Mehr', 'hu': 'Egyéb'}[language],
          dark: language == 'de', act: () async {
        await t.drag(find.byType(Scrollable).first, const Offset(0, -3000));
        await t.pumpAndSettle();
      });
    });
  }
  testWidgets('Unterwegs abgeglichen', (t) async {
    final s = await demo(18, language: 'de');
    await s.prefs.setString('sync_address', 'server.local');
    await s.prefs.setString('sync_public', 'https://sync.example.com');
    final sync = AwaySync(s)..lastSync = DateTime(2026, 12, 23, 9, 41);
    await shot(t, s, 'sync-away-de', tab: 'Mehr', sync: sync, act: () async {
      await group(t, 'Mehrere Handys');
      await t.tap(find.text('Automatisch abgleichen'));
      await t.pumpAndSettle();
    });
  });
  testWidgets('Neue PIN', (t) async {
    final s = await demo(12, language: 'de');
    await shot(t, s, 'pin-new-de', tab: 'Mehr', act: () async {
      await group(t, 'Sicherheit');
      await t.tap(find.text('App-Sperre'));
      await t.pumpAndSettle();
      for (var i = 1; i <= 4; i++) {
        await t.tap(find.widgetWithText(InkWell, '$i'));
        await t.pump();
      }
    });
  });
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
  testWidgets('Übliche Zykluslänge', (t) async {
    final s = await demo(16, history: false, language: 'de');
    await s.setUsualLength(const UsualLength(25, 27, 30));
    await shot(t, s, 'usual-calendar-de', tab: 'Kalender', dark: true);
    await shot(t, s, 'usual-today-de', tab: 'Heute', dark: true);
    await shot(t, s, 'usual-length-de', tab: 'Mehr', act: () async {
      await group(t, 'Berechnung');
      await t.scrollUntilVisible(find.text('Übliche Zykluslänge'), 100,
          scrollable: find.byType(Scrollable).first);
      await t.pumpAndSettle();
      await t.tap(find.text('Übliche Zykluslänge'));
      await t.pumpAndSettle();
    });
  });
  Future<void> tap(WidgetTester t) async {
    await t.tap(find.descendant(
        of: find.byType(GlassBar), matching: find.text('Zyklen')));
    await t.pumpAndSettle();
    // Von der vorigen Aufnahme kann noch gescrollt sein.
    await t.drag(find.byType(Scrollable).first, const Offset(0, 9000));
    await t.pumpAndSettle();
  }

  testWidgets('Statistik', (t) async {
    final s = await demo(16, history: false, language: 'de');
    await s.setUsualLength(const UsualLength(25, 27, 30));
    await s.setLog(addDays(today, -5), const DayLog(sex: Sex.unprotected));
    await s.setLog(s.data.periods.single.start,
        const DayLog(bleeding: Bleeding.medium, pain: 2),
        wholePeriod: true);
    await shot(t, s, 'stats-start-de', dark: true, act: () => tap(t));
    final full = await demo(18, temps: true, language: 'de');
    final p = full.data.periods;
    for (final x in p.skip(9)) {
      await full.setLog(
          x.start, const DayLog(bleeding: Bleeding.medium, pain: 2),
          wholePeriod: true);
    }
    const temps = [3640, 3645, 3642, 3638, 3650, 3644, 3670, 3675, 3680];
    for (final n in [p.length - 2, p.length - 3]) {
      for (var i = 0; i < temps.length; i++) {
        await full.setLog(addDays(p[n].start, 7 + i + n % 2),
            DayLog(tempCenti: temps[i], ovulationPain: i == 5));
      }
    }
    for (final n in [4, 11, 13, 25, 40, 46, 53, 60, 75, 88]) {
      final d = addDays(today, -n);
      final old = full.log(d);
      await full.setLog(
          d,
          DayLog(
              tempCenti: old.tempCenti,
              ovulationPain: old.ovulationPain,
              sex: Sex.protected));
    }
    await shot(t, full, 'stats-de', act: () => tap(t));
    await shot(t, full, 'stats-more-de', act: () async {
      await tap(t);
      await t.drag(find.byType(Scrollable).first, const Offset(0, -390));
      await t.pumpAndSettle();
    });
    await shot(t, full, 'stats-end-de', act: () async {
      await tap(t);
      await t.drag(find.byType(Scrollable).first, const Offset(0, -1130));
      await t.pumpAndSettle();
    });
  });

  Future<void> down(WidgetTester t) async {
    await t.drag(find.byType(Scrollable).first, const Offset(0, -9000));
    await t.pumpAndSettle();
  }

  Future<void> up(WidgetTester t) async {
    await t.drag(find.byType(Scrollable).first, const Offset(0, 9000));
    await t.pumpAndSettle();
  }

  testWidgets('Phase, Hinweise und PDF', (t) async {
    for (final (day, name) in [
      (3, 'period'),
      (11, 'fertile'),
      (25, 'luteal')
    ]) {
      await shot(t, await demo(day, language: 'de'), 'phase-$name-de',
          act: () => down(t));
    }
    final s = await demo(16, history: false, language: 'de');
    await s.setLog(addDays(today, -2), const DayLog(sex: Sex.withdrawal));
    await shot(t, s, 'emergency-de', act: () => up(t));
    final late = await demo(33, language: 'de');
    await late.setLog(addDays(today, -19), const DayLog(sex: Sex.unprotected));
    await shot(t, late, 'late-de', dark: true, act: () => up(t));

    final full = await demo(18, temps: true, language: 'de');
    for (final (i, x) in full.data.periods.toList().indexed) {
      await full.setLog(
          x.start,
          DayLog(
              bleeding: i % 3 == 0 ? Bleeding.heavy : Bleeding.medium,
              pain: i % 4),
          wholePeriod: true);
    }
    await full.setUnusual(addDays(today, -40), true);
    final out = Platform.environment['REPORT_DIR'];
    if (out != null) {
      await t.runAsync(() async {
        for (final code in ['de', 'hu']) {
          File('$out/report-$code.pdf').writeAsBytesSync(
              await cycleReport(full, lookupAppLocalizations(Locale(code))));
        }
      });
    }
  });

  for (final old in [false, true]) {
    testWidgets('Uploads alt=$old', (t) async {
      final s = await demo(18, language: 'de');
      await s.prefs.setString('sync_address', 'server.local');
      final sync = HomeSync(s)..lastSync = DateTime(2026, 12, 23, 9, 41);
      if (!old) {
        await s.prefs.setString(
            'sync_uploads',
            jsonEncode([
              for (final (h, d) in [
                (2, 'iPhone'),
                (5, 'Android'),
                (26, 'iPhone'),
                (27, 'iPhone'),
                (75, 'Android'),
                (99, 'iPhone')
              ])
                [
                  DateTime(2026, 12, 23, 9, 41)
                      .subtract(Duration(hours: h, minutes: h * 7))
                      .toIso8601String(),
                  d
                ]
            ]));
      }
      await shot(t, s, old ? 'uploads-old-de' : 'uploads-de',
          tab: 'Mehr', sync: sync, dark: !old, act: () async {
        await group(t, 'Mehrere Handys');
        await t.tap(find.text('Automatisch abgleichen'));
        await t.pumpAndSettle();
      });
    });
  }
}
