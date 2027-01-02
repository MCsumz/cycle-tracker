import 'dart:async';
import 'dart:io';

import 'dart:convert';

import 'package:cross_file/cross_file.dart';
import 'package:cycle_tracker/app_lock.dart';
import 'package:cycle_tracker/doc.dart';
import 'package:cycle_tracker/log.dart';
import 'package:cycle_tracker/main.dart';
import 'package:cycle_tracker/models.dart';
import 'package:cycle_tracker/reminders.dart';
import 'package:cycle_tracker/screens/changes_screen.dart';
import 'package:cycle_tracker/screens/more.dart';
import 'package:cycle_tracker/screens/qr_screens.dart';
import 'package:cycle_tracker/screens/day_sheet.dart';
import 'package:cycle_tracker/store.dart';
import 'package:cycle_tracker/sync/client.dart';
import 'package:cycle_tracker/sync/home_sync.dart';
import 'package:cycle_tracker/sync/sync_secrets.dart';
import 'package:cycle_tracker/sync/qr_transfer.dart';
import 'package:cycle_tracker/ui.dart';
import 'package:file_picker_platform_interface/file_picker_platform_interface.dart';
import 'package:cycle_tracker/update.dart';
import 'package:cycle_tracker/version.dart';
import 'package:cycle_tracker/widgets/glass_bar.dart';
import 'package:cycle_tracker/widgets/liquid_glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final today = DateTime.utc(2026, 12, 23);

class FakeNotifier implements Notifier {
  bool allowed = true;
  List<Reminder>? planned;

  @override
  Future<bool> askPermission() async => allowed;

  @override
  Future<void> replaceAll(List<Reminder> reminders, AppLocalizations l,
          {List<Reminder> done = const []}) async =>
      planned = reminders;
}

late FakeNotifier notifier;
late DateTime clock;
late FakeBiometrics biometrics;
late FakeSync sync;

class FakeSecrets implements SyncSecrets {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String v) async => value = v;
  @override
  Future<void> delete() async => value = null;
}

class FakeSync extends HomeSync {
  FakeSync(super.store);
  SyncError? next;
  int count = 0;

  @override
  Future<bool> sync() async {
    count++;
    error = next;
    return next == null;
  }

  @override
  Future<void> check() async {}
}

class FakeFiles extends FilePickerPlatform {
  bool cancel = false;
  String? name;
  Uint8List? bytes;

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileSaving,
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    if (cancel) return null;
    name = fileName;
    this.bytes = bytes;
    return Uri.parse('content://test/1');
  }

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async =>
      FakeFile(name!, bytes!);
}

final class FakeFile extends PlatformFile {
  FakeFile(this.name, this.data);
  @override
  final String name;
  final Uint8List data;
  @override
  Uri get uri => Uri.parse('content://test/1');
  @override
  XFile get xFile => XFile.fromData(data);
  @override
  int? lengthSync() => data.length;
  @override
  Future<int?> length() async => data.length;
  @override
  Future<Uint8List> readAsBytes() async => data;
  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(data);
}

class FakeBiometrics implements Biometrics {
  BiometricKind? kind = BiometricKind.fingerprint;
  bool ok = false;
  int asked = 0;

  @override
  Future<BiometricKind?> available() async => kind;

  @override
  Future<bool> ask(AppLocalizations l) async {
    asked++;
    return ok;
  }
}

class FakeUpdates implements UpdateClient {
  Release? release;
  bool offline = false;
  int asked = 0;
  Completer<bool>? loading;
  int downloads = 0;
  bool Function(double)? onProgress;

  @override
  Future<Release?> latest() async {
    asked++;
    if (offline) throw const SocketException('');
    return release;
  }

  /// Wie es auf GitHub steht.
  String? log;
  @override
  Future<String?> changelog() async => log;

  @override
  Uri Function(String, String) get url => Uri.https;

  @override
  Future<bool> download(Release r, File to, bool Function(double) p) async {
    downloads++;
    onProgress = p;
    final done = await (loading = Completer()).future;
    if (done) to.writeAsBytesSync([1]);
    return done;
  }
}

class FakePhone implements UpdatePhone {
  @override
  bool canInstall = true;
  final installed = <String>[];
  final opened = <Uri>[];
  final dir = Directory.systemTemp.createTempSync('updates');

  @override
  Future<Directory> folder() async => dir;
  @override
  Future<void> install(File apk) async => installed.add(apk.path);
  @override
  Future<void> open(Uri uri) async => opened.add(uri);
}

Release release(String v) => Release(
    v,
    Uri.parse('https://github.com/MCsumz/cycle-tracker/releases/download/'
        'v$v/Cycle-Tracker-$v.apk'),
    58 << 20,
    'a' * 64,
    '**This is not an effective method.** Use a proven one.\n\n'
    '**New**\n\n- **Pages** follow the *finger*.\n\n'
    'Installs over earlier versions.\n\n### Checksums (SHA-256)\nabc');

/// Öffnet die Seite „Mehr“ und darin die Gruppe [group].
Future<void> openMore(WidgetTester t, String group) async {
  await t.tap(find.text('Mehr'));
  await t.pumpAndSettle();
  await t.scrollUntilVisible(find.text(group), 100,
      scrollable: find.byType(Scrollable).first);
  await Scrollable.ensureVisible(t.element(find.text(group)), alignment: .5);
  await t.pumpAndSettle();
  await t.tap(find.text(group));
  await t.pumpAndSettle();
}

/// Mit [done] endet eine neue, kürzere PIN mit dem Haken.
Future<void> enterPin(WidgetTester t, String pin, {bool done = false}) async {
  for (final c in pin.split('')) {
    await t.tap(find.widgetWithText(InkWell, c));
    await t.pump();
  }
  if (done) {
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.check));
  }
  await t.pumpAndSettle();
}

late FakeUpdates updates;
late FakePhone phone;

Future<Store> open(WidgetTester t,
    {bool accepted = true, String language = 'de', String? pin}) async {
  t.view.physicalSize = const Size(390 * 3, 844 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues(
      {'accepted': accepted, 'language': language});
  final s = await Store.load(today: today);
  if (pin != null) {
    final lock = AppLock(s.prefs, biometrics: FakeBiometrics()..ok = true);
    await lock.setPin(pin);
    await lock.setBiometric(true, lookupAppLocalizations(const Locale('de')));
  }
  await t.pumpWidget(CycleTrackerApp(
    store: s,
    sync: sync = FakeSync(s),
    reminders: Reminders(s, notifier: notifier, now: () => clock),
    lock: AppLock(s.prefs, now: () => clock, biometrics: biometrics),
    updater: Updater(s.prefs, client: updates, phone: phone, now: () => clock),
  ));
  await t.pumpAndSettle();
  return s;
}

void main() {
  setUp(() {
    notifier = FakeNotifier();
    clock = DateTime(2026, 12, 23, 12);
    biometrics = FakeBiometrics();
    updates = FakeUpdates();
    phone = FakePhone();
    addTearDown(() => phone.dir.deleteSync(recursive: true));
  });

  testWidgets('Ungewöhnlicher Zyklus: markieren und zurücknehmen', (t) async {
    final s = await open(t);
    await s.addPeriod(addDays(today, -10));
    await t.pumpAndSettle();
    await t.tap(find.text('Kalender'));
    await t.pumpAndSettle();
    for (final on in [true, false]) {
      await t.tap(find.text('20'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Ungewöhnlicher Zyklus'), 100,
          scrollable: find.byType(Scrollable).last);
      await t.tap(find.text('Ungewöhnlicher Zyklus'));
      await t.pumpAndSettle();
      if (on) {
        await t.tap(find.text('Markieren'));
        await t.pumpAndSettle();
      }
      expect(s.engine.current!.unusual, on);
      await t.tapAt(const Offset(195, 20));
      await t.pumpAndSettle();
    }
  });

  test('Blutung und Schmerzen für die ganze Periode', () async {
    SharedPreferences.setMockInitialValues({});
    var now = today;
    var s = await Store.load(today: now);
    final start = addDays(today, -2);
    await s.addPeriod(start);
    // Früherer Eintrag an einem anderen Tag, dann für alle.
    await s.setLog(start, const DayLog(bleeding: Bleeding.light));
    expect(s.sameAllPeriod(s.data.periods.single), isTrue);
    await s.setLog(
        addDays(start, 1), const DayLog(bleeding: Bleeding.heavy, pain: 2),
        wholePeriod: true);
    for (var i = 0; i < 3; i++) {
      expect(s.fullLog(addDays(start, i)).bleeding, Bleeding.heavy);
      expect(s.fullLog(addDays(start, i)).pain, 2);
    }
    expect(s.fullLog(addDays(start, -1)).pain, 0);

    // Tage, die erst später dazukommen, übernehmen es.
    now = addDays(today, 2);
    s = await Store.load(today: now);
    expect(s.fullLog(now).bleeding, Bleeding.heavy);

    // Ein Tag weicht ab, auch mit „Keine“.
    await s.setLog(now, const DayLog(bleeding: Bleeding.light));
    expect(s.fullLog(now).bleeding, Bleeding.light);
    expect(s.fullLog(now).pain, 0);
    expect(s.fullLog(today).pain, 2);
    expect(s.sameAllPeriod(s.data.periods.single), isFalse);

    // Andere Angaben am selben Tag lassen beides in Ruhe.
    await s.setLog(
        today, const DayLog(bleeding: Bleeding.heavy, pain: 2, note: 'x'));
    expect(s.fullLog(now).bleeding, Bleeding.light);
    expect(s.fullLog(start).bleeding, Bleeding.heavy);

    // Sicherung und zweites Handy bekommen alles mit.
    final copy = Doc.parse(s.doc.encodeCompact());
    expect(copy.toData().periodLogs, hasLength(1));

    // Nach dem Ende gilt es nicht mehr, nach dem Löschen auch nicht.
    await s.setPeriodEnd(s.data.periods.single, today);
    expect(s.fullLog(addDays(today, 1)).bleeding, Bleeding.none);
    await s.removePeriod(s.data.periods.single);
    expect(s.data.periodLogs, isEmpty);
    expect(s.fullLog(start).bleeding, Bleeding.none);
  });

  test('Einträge von früher an nur einem Tag gehen nicht verloren', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await Store.load(today: today);
    final start = addDays(today, -4);
    s.doc
      ..set(Doc.periodKey(start), '', 1)
      ..set(Doc.logKey(start, 'bleeding'), 'heavy', 1)
      ..set(Doc.logKey(start, 'pain'), 1, 1);
    await s.accept();
    final other = s.fullLog(today);
    expect(other.bleeding, Bleeding.heavy);
    expect(other.pain, 1);
    // Nur dieser Tag ohne Blutung, auch das muss halten.
    await s.setLog(today, const DayLog(pain: 1));
    expect(s.fullLog(today).bleeding, Bleeding.none);
    expect(s.fullLog(start).bleeding, Bleeding.heavy);
  });

  testWidgets('Anderer Periodentag: Speichern behält den Eintrag von früher',
      (t) async {
    final s = await open(t);
    final start = addDays(today, -4);
    s.doc
      ..set(Doc.periodKey(start), '', 1)
      ..set(Doc.logKey(start, 'bleeding'), 'heavy', 1);
    await s.accept();
    await t.pumpAndSettle();
    await t.tap(find.text('Kalender'));
    await t.pumpAndSettle();
    await t.tap(find.text('21'));
    await t.pumpAndSettle();
    await t.tap(find.text('Speichern'));
    await t.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      expect(s.fullLog(addDays(start, i)).bleeding, Bleeding.heavy);
    }
  });

  testWidgets('Starke Blutung einmal eintragen gilt für alle Tage', (t) async {
    final s = await open(t);
    final start = addDays(today, -10);
    await s.addPeriod(start);
    await s.setPeriodEnd(s.data.periods.single, addDays(start, 4));
    await t.pumpAndSettle();
    await t.tap(find.text('Kalender'));
    await t.pumpAndSettle();
    Future<void> enter(String day, String chip, {bool only = false}) async {
      await t.tap(find.text(day));
      await t.pumpAndSettle();
      final list = find.byType(Scrollable).last;
      await t.scrollUntilVisible(find.text('Für die ganze Periode'), 100,
          scrollable: list);
      await t.tap(find.text(chip).first);
      if (only) await t.tap(find.text('Für die ganze Periode'));
      await t.pumpAndSettle();
      await t.tap(find.text('Speichern'));
      await t.pumpAndSettle();
    }

    await enter('14', 'Stark');
    await enter('17', 'Leicht', only: true);
    expect([
      for (var i = 0; i < 6; i++) s.fullLog(addDays(start, i)).bleeding
    ], [
      Bleeding.heavy,
      Bleeding.heavy,
      Bleeding.heavy,
      Bleeding.heavy,
      Bleeding.light,
      Bleeding.none,
    ]);
    // Jetzt sind die Tage verschieden: Speichern ohne Änderung ebnet nichts ein.
    await t.tap(find.text('17'));
    await t.pumpAndSettle();
    await t.tap(find.text('Speichern'));
    await t.pumpAndSettle();
    expect(s.fullLog(start).bleeding, Bleeding.heavy);
  });

  testWidgets('Übliche Zykluslänge eintragen und löschen', (t) async {
    final s = await open(t);
    await openMore(t, 'Berechnung');
    Future<void> show() async {
      await t.scrollUntilVisible(find.text('Übliche Zykluslänge'), 100,
          scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.text('Übliche Zykluslänge'));
      await t.pumpAndSettle();
      await t.tap(find.text('Übliche Zykluslänge'));
      await t.pumpAndSettle();
    }

    await show();
    // Der kürzeste Wert folgt, wenn der übliche darunter sinkt.
    for (var i = 0; i < 4; i++) {
      await t.tap(find.byTooltip('Meist: ein Tag weniger'));
      await t.pump();
    }
    await t.tap(find.byTooltip('Längste: ein Tag weniger'));
    await t.pump();
    await t.tap(find.text('Speichern'));
    await t.pumpAndSettle();
    expect(s.data.usualLength!.toJson(), [24, 24, 29]);
    expect(find.text('24 bis 29, meist 24 Tage'), findsOneWidget);
    expect(Doc.parse(s.doc.encode()).toData().usualLength!.typical, 24);

    await show();
    await t.tap(find.text('Löschen'));
    await t.pumpAndSettle();
    expect(s.data.usualLength, isNull);
    for (final bad in ['[24,21,28]', '[1,2,3]', '"x"', '[21,24]']) {
      expect(() => Doc.parse('{"format":2,"e":{"s/usual":[1,$bad]}}'),
          throwsFormatException);
    }
  });

  testWidgets('Erinnerungen: einschalten, abgelehnt, erledigt', (t) async {
    final s = await open(t);
    await s.addPeriod(addDays(today, -10));
    await t.pumpAndSettle();
    await openMore(t, 'Erinnerungen');
    await t.scrollUntilVisible(find.text('An die Periode erinnern'), 100,
        scrollable: find.byType(Scrollable).first);
    await t.pumpAndSettle();
    notifier.allowed = false;
    await t.ensureVisible(find.text('An die Periode erinnern'));
    await t.pumpAndSettle();
    await t.tap(find.text('An die Periode erinnern'));
    await t.pumpAndSettle();
    expect(find.textContaining('nicht erlaubt'), findsOneWidget);
    expect(notifier.planned, isNull);

    notifier.allowed = true;
    await t.tap(find.text('An die Periode erinnern'));
    await t.pumpAndSettle();
    expect(notifier.planned!.map((r) => r.at), [
      DateTime(2027, 1, 10, 19),
      DateTime(2027, 1, 12, 19),
      DateTime(2027, 1, 15, 19),
    ]);

    // Neue Periode: Der Termin rückt weiter.
    await s.addPeriod(today);
    await t.pumpAndSettle();
    expect(notifier.planned!.first.at, DateTime(2027, 1, 20, 19));

    await t.tap(find.text('An die Periode erinnern'));
    await t.pumpAndSettle();
    expect(notifier.planned, isEmpty);
  });

  Future<void> away(WidgetTester t, Duration d) async {
    for (final x in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused
    ]) {
      t.binding.handleAppLifecycleStateChanged(x);
    }
    clock = clock.add(d);
    for (final x in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed
    ]) {
      t.binding.handleAppLifecycleStateChanged(x);
    }
    await t.pumpAndSettle();
  }

  testWidgets('Sperre: PIN, Biometrie und Wechsel der App', (t) async {
    await open(t, pin: '1357');
    expect(biometrics.asked, 1);
    expect(find.text('Kalender'), findsNothing);
    await enterPin(t, '1111');
    expect(find.text('Falsche PIN'), findsOneWidget);
    expect(find.text('Kalender'), findsNothing);
    await enterPin(t, '1357');
    expect(find.text('Kalender'), findsOneWidget);

    await away(t, const Duration(seconds: 10));
    expect(find.text('Kalender'), findsOneWidget);
    await away(t, const Duration(minutes: 1));
    expect(find.text('Kalender'), findsNothing);
    expect(biometrics.asked, 2);
    biometrics.ok = true;
    await t.tap(find.byIcon(Icons.fingerprint));
    await t.pumpAndSettle();
    expect(find.text('Kalender'), findsOneWidget);
    await away(t, const Duration(minutes: 1));
    expect(biometrics.asked, 4);
    expect(find.text('Kalender'), findsOneWidget);

    // Verdeckt sofort, noch bevor die Übersicht der Apps erscheint.
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump();
    expect(find.text('Kalender'), findsNothing);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(find.text('Kalender'), findsOneWidget);
  });

  testWidgets('Sperre: einrichten und ausschalten', (t) async {
    final s = await open(t);
    await openMore(t, 'Sicherheit');
    Future<void> tapLock() async {
      await t.scrollUntilVisible(find.text('App-Sperre'), 100,
          scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.text('App-Sperre'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('App-Sperre'));
      await t.pumpAndSettle();
      await t.tap(find.text('App-Sperre'));
      await t.pumpAndSettle();
    }

    await tapLock();
    await enterPin(t, '2468', done: true);
    await enterPin(t, '2469');
    expect(find.textContaining('verschieden'), findsOneWidget);
    await enterPin(t, '2468', done: true);
    biometrics.ok = true;
    await enterPin(t, '2468');
    final lock = AppLock(s.prefs);
    expect(lock.locked, isTrue);
    expect(lock.biometric, isTrue);
    expect(s.prefs.getString('app_lock_pin'), isNot(contains('2468')));
    expect(find.text('Entsperren mit Fingerabdruck'), findsOneWidget);

    await tapLock();
    await enterPin(t, '0000');
    expect(find.text('Falsche PIN'), findsOneWidget);
    expect(lock.enabled, isTrue);
    await enterPin(t, '2468');
    expect(lock.enabled, isFalse);
    expect(lock.biometric, isFalse);
  });

  testWidgets('Sperre: PIN mit 4 Ziffern, geändert auf 6', (t) async {
    final s = await open(t, pin: '2468');
    await enterPin(t, '2468');
    // Wie von vor 0.8.7: ohne die Länge.
    final old = s.prefs.getString('app_lock_pin')!;
    await s.prefs
        .setString('app_lock_pin', old.substring(0, old.lastIndexOf(':')));
    expect(AppLock(s.prefs).digits, 4);
    expect(await AppLock(s.prefs).checkPin('2468'), isTrue);

    await openMore(t, 'Sicherheit');
    await t.scrollUntilVisible(find.text('PIN ändern'), 100,
        scrollable: find.byType(Scrollable).first);
    // Mitten auf die Seite, nicht unter die Leiste.
    await Scrollable.ensureVisible(t.element(find.text('PIN ändern')),
        alignment: 0.5);
    await t.pumpAndSettle();
    await t.tap(find.text('PIN ändern'));
    await t.pumpAndSettle();
    await enterPin(t, '1111');
    expect(find.text('Falsche PIN'), findsOneWidget);
    await enterPin(t, '2468');
    expect(find.text('PIN wählen'), findsOneWidget);
    // Der Haken kommt nur nach der vierten Ziffer, die sechste beendet selbst.
    Future<void> expectDone(String digits, bool shown) async {
      await enterPin(t, digits);
      expect(find.byIcon(Icons.check), shown ? findsOneWidget : findsNothing);
    }

    await expectDone('135', false);
    await expectDone('7', true);
    await expectDone('9', false);
    await enterPin(t, '0');
    expect(find.text('PIN noch einmal eingeben'), findsOneWidget);
    expect(AppLock(s.prefs).digits, 4);
    await enterPin(t, '135790');
    expect(find.text('Die neue PIN gilt ab jetzt'), findsOneWidget);
    expect(AppLock(s.prefs).digits, 6);

    await away(t, const Duration(minutes: 1));
    expect(find.text('Mehr'), findsNothing);
    await enterPin(t, '135790');
    expect(find.text('Mehr'), findsWidgets);
  });

  test('Sperre: nach falschen PINs warten, auch nach Neustart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    AppLock create() =>
        AppLock(prefs, biometrics: biometrics, now: () => clock);
    await create().setPin('1234');
    for (var i = 0; i < AppLock.freeAttempts; i++) {
      expect(create().waitUntil, isNull);
      expect(await create().checkPin('0000'), isFalse);
    }
    expect(create().waitUntil, clock.add(const Duration(seconds: 30)));
    expect(await create().checkPin('1234'), isFalse);
    clock = clock.add(const Duration(seconds: 31));
    expect(await create().checkPin('0000'), isFalse);
    expect(create().waitUntil, clock.add(const Duration(seconds: 60)));
    clock = clock.add(const Duration(seconds: 61));
    expect(await create().checkPin('1234'), isTrue);
    expect(await create().checkPin('0000'), isFalse);
    expect(create().waitUntil, isNull);
  });

  test('Sperre: nach kurzem Blick weg offen, nach zurückgestellter Uhr zu',
      () async {
    SharedPreferences.setMockInitialValues({});
    final lock = AppLock(await SharedPreferences.getInstance(),
        biometrics: biometrics, now: () => clock);
    await lock.setPin('1234');
    void away(Duration time) {
      lock.onLifecycle(AppLifecycleState.hidden);
      clock = clock.add(time);
      lock.onLifecycle(AppLifecycleState.resumed);
    }

    away(const Duration(seconds: 10));
    expect(lock.locked, isFalse);
    away(const Duration(hours: -2));
    expect(lock.locked, isTrue);
  });

  test('Sperre: Abfrage beim Einrichten lässt nichts verdeckt', () async {
    SharedPreferences.setMockInitialValues({});
    final lock = AppLock(await SharedPreferences.getInstance(),
        biometrics: biometrics..ok = true, now: () => clock);
    final l = lookupAppLocalizations(const Locale('de'));
    for (var i = 0; i < 2; i++) {
      await lock.setPin('1234');
      lock.onLifecycle(AppLifecycleState.inactive);
      await lock.setBiometric(true, l);
      await lock.disable();
      lock.onLifecycle(AppLifecycleState.resumed);
    }
    await lock.setPin('1234');
    expect(lock.covered, isFalse);
  });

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

  testWidgets(
    'Tag: überall nach unten wischen schließt, daneben tippen die Tastatur',
    (t) async {
      final s = await open(t);
      await s.addPeriod(addDays(today, -10));
      await t.tap(find.text('Kalender'));
      await t.pumpAndSettle();
      await t.tap(find.text('23'));
      await t.pumpAndSettle();
      await t.tap(find.byType(TextField).first);
      await t.pumpAndSettle();
      expect(t.testTextInput.isVisible, isTrue);
      await t.tap(find.text('Basaltemperatur').last, warnIfMissed: false);
      await t.pumpAndSettle();
      expect(t.testTextInput.isVisible, isFalse);

      // Auch auf einer Auswahl, und die gilt trotzdem.
      await t.tap(find.byType(TextField).first);
      await t.pumpAndSettle();
      final dry = find.widgetWithText(ChoiceChip, 'Trocken / nichts');
      await t.tap(dry);
      await t.pumpAndSettle();
      expect(t.testTextInput.isVisible, isFalse);
      expect(t.widget<ChoiceChip>(dry).selected, isTrue);

      // Mitten in der Liste, mit dem Finger auf der Auswahl.
      await t.fling(dry, const Offset(0, 150), 2000);
      await t.pumpAndSettle();
      expect(find.byType(DaySheet), findsNothing);
    },
    variant: const TargetPlatformVariant(
        {TargetPlatform.android, TargetPlatform.iOS}),
  );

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

  testWidgets('Mehr: Inhalt ist vor dem ersten Tippen gebaut', (t) async {
    await open(t);
    await t.tap(find.text('Mehr'));
    await t.pumpAndSettle();
    expect(find.text('Strenger Modus'), findsNothing);
    expect(find.text('Strenger Modus', skipOffstage: false), findsOneWidget);
  });

  testWidgets('Mehr: Gruppen sind zu, und was gilt, steht trotzdem da',
      (t) async {
    final s = await open(t);
    await t.tap(find.text('Mehr'));
    await t.pumpAndSettle();
    expect(find.text('Strenger Modus'), findsNothing);
    await s.setStrictMode(true);
    await s.setSpecialSituation(true);
    await t.pumpAndSettle();
    expect(find.text('Besondere Situation, Strenger Modus'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsNothing);

    await t.tap(find.text('Berechnung'));
    await t.pumpAndSettle();
    expect(find.byType(SwitchListTile), findsNWidgets(2));
    // Bleibt offen, auch wenn sie aus dem Bild gescrollt war.
    final list = find.byType(Scrollable).first;
    await t.drag(list, const Offset(0, -3000));
    await t.pumpAndSettle();
    expect(find.textContaining('github.com/MCsumz'), findsOneWidget);
    await t.drag(list, const Offset(0, 3000));
    await t.pumpAndSettle();
    expect(find.byType(SwitchListTile), findsNWidgets(2));

    // Auf halbem Weg umgekehrt.
    await t.tap(find.text('Berechnung'));
    await t.pump(const Duration(milliseconds: 80));
    await t.tap(find.text('Berechnung'));
    await t.pumpAndSettle();
    expect(find.byType(SwitchListTile), findsNWidgets(2));
    await t.tap(find.text('Berechnung'));
    await t.pumpAndSettle();
    expect(find.byType(SwitchListTile), findsNothing);
  });

  testWidgets('Strenger Modus lässt sich nur nach Rückfrage ausschalten',
      (t) async {
    final s = await open(t);
    final strict = find.widgetWithText(SwitchListTile, 'Strenger Modus');
    await openMore(t, 'Berechnung');
    await t.scrollUntilVisible(strict, 200,
        scrollable: find.byType(Scrollable).first);
    expect(s.data.strictMode, isFalse);
    await t.tap(strict);
    await t.pumpAndSettle();
    expect(s.data.strictMode, isTrue);
    await t.tap(strict);
    await t.pumpAndSettle();
    await t.tap(find.text('Abbrechen'));
    await t.pumpAndSettle();
    expect(s.data.strictMode, isTrue);
    await t.tap(strict);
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

  testWidgets('Menü aus Glas: Einstellung und ohne Impeller deckend',
      (t) async {
    final s = await open(t);
    expect(s.glassMenu, isTrue);
    expect(t.widget<GlassBar>(find.byType(GlassBar)).glass, isTrue);
    // In den Tests gibt es kein Impeller, also bleibt es deckend.
    expect(GlassShader.supported, isFalse);
    expect(find.byType(GlassBackdrop), findsNothing);
    expect(find.text('Menü aus Glas'), findsNothing);
    await s.setGlassMenu(false);
    await t.pumpAndSettle();
    expect(t.widget<GlassBar>(find.byType(GlassBar)).glass, isFalse);
    expect((await Store.load()).glassMenu, isFalse);
  });

  testWidgets('Farbe und hell oder dunkel', (t) async {
    final s = await open(t);
    ThemeData theme() => Theme.of(t.element(find.byType(GlassBar)));
    await openMore(t, 'Darstellung und Sprache');
    await t.scrollUntilVisible(find.byTooltip('Blau'), 300,
        scrollable: find.byType(Scrollable).first);
    await Scrollable.ensureVisible(t.element(find.byTooltip('Blau')),
        alignment: .5);
    await t.pumpAndSettle();
    final green = AppColors.of(t.element(find.byType(GlassBar))).green;
    await t.tap(find.byTooltip('Blau'));
    await t.pumpAndSettle();
    expect(s.accent, Accent.blue);
    expect(theme().colorScheme.primary, Accent.blue.color);
    expect(AppColors.of(t.element(find.byType(GlassBar))).green, green);
    await s.setThemeMode(ThemeMode.dark);
    await t.pumpAndSettle();
    expect(theme().brightness, Brightness.dark);
    // Nur für dieses Handy, nicht im Abgleich.
    expect(s.doc.encode(), isNot(contains('blue')));
    // Beschriftungen bleiben in jeder Farbe lesbar.
    for (final a in Accent.values) {
      for (final b in Brightness.values) {
        final c = buildTheme(b, a);
        for (final (x, y) in [
          (c.colorScheme.primary, c.scaffoldBackgroundColor),
          (c.colorScheme.primary, c.colorScheme.onPrimary),
          (Accent.values[a.index].color, Colors.white),
          (c.colorScheme.error, c.colorScheme.surfaceContainerLow),
          (c.colorScheme.error, c.colorScheme.onError),
          (Colors.white, c.snackBarTheme.backgroundColor!),
          (c.snackBarTheme.actionTextColor!, c.snackBarTheme.backgroundColor!),
        ]) {
          final l = [x.computeLuminance(), y.computeLuminance()]..sort();
          expect((l[1] + .05) / (l[0] + .05), greaterThan(4.5),
              reason: '$a $b');
        }
      }
    }
  });

  testWidgets('Problem melden und spenden', (t) async {
    await open(t);
    await t.tap(find.text('Mehr'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Problem melden'), 400,
        scrollable: find.byType(Scrollable).first);
    await t.drag(find.byType(ListView).first, const Offset(0, -600));
    await t.pumpAndSettle();
    expect(find.textContaining('Entwickelt von Marcell Marko'), findsOneWidget);
    await t.tap(find.text('Problem melden'));
    await t.pumpAndSettle();
    expect(phone.opened.single.path, '/MCsumz/cycle-tracker/issues/new');
    expect(phone.opened.single.queryParameters['body'], contains(appVersion));
    await t.tap(find.text('App unterstützen'));
    await t.pumpAndSettle();
    expect('${phone.opened.last}', donateUrl);
    // Ohne Seite dafür kein Knopf.
    await t.pumpWidget(MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: AppSignature(phone: phone, donate: ''))));
    await t.pumpAndSettle();
    expect(find.text('Problem melden'), findsOneWidget);
    expect(find.text('App unterstützen'), findsNothing);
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

  testWidgets('Rausziehen eintragen, Hinweis lesen, neuer Eintrag zeigt ihn',
      (t) async {
    final s = await open(t);
    await s.addPeriod(addDays(today, -15));
    await t.pumpAndSettle();
    expect(find.textContaining('Pille danach'), findsNothing);
    await t.scrollUntilVisible(find.text('Heute eintragen'), 100,
        scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.text('Heute eintragen'));
    await t.pumpAndSettle();
    await t.tap(find.text('Heute eintragen'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Rausziehen'), 200,
        scrollable: find
            .descendant(
                of: find.byType(DaySheet), matching: find.byType(Scrollable))
            .first);
    await t.ensureVisible(find.text('Rausziehen'));
    await t.pumpAndSettle();
    await t.tap(find.text('Rausziehen'));
    await t.pumpAndSettle();
    expect(find.textContaining('oder Mo., 28. Dez. möglich'), findsWidgets);
    await t.tap(find.text('Speichern'));
    await t.pumpAndSettle();
    expect(s.log(today).sex, Sex.withdrawal);

    await t.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await t.pumpAndSettle();
    await t.tap(find.text('Gelesen'));
    await t.pumpAndSettle();
    expect(find.textContaining('Pille danach'), findsNothing);
    await s.setLog(addDays(today, -1), const DayLog(sex: Sex.unprotected));
    await t.pumpAndSettle();
    expect(find.textContaining('Pille danach'), findsOneWidget);
  });

  testWidgets('Überfällige Periode mit Datum für den Test', (t) async {
    final s = await open(t);
    await s.addPeriod(addDays(today, -30));
    await s.setLog(addDays(today, -15), const DayLog(sex: Sex.unprotected));
    await t.pumpAndSettle();
    expect(find.textContaining('seit 2 Tagen überfällig'), findsOneWidget);
    expect(find.textContaining('ab Di., 29. Dez. verlässlich'), findsOneWidget);
    expect(find.textContaining('Gerade:'), findsNothing);
  });

  Future<void> resume(WidgetTester t) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed
    ]) {
      t.binding.handleAppLifecycleStateChanged(state);
    }
    await t.pumpAndSettle();
  }

  testWidgets('Update: fragen, verschieben, laden, abbrechen, installieren',
      (t) async {
    updates.release = release('99.0.0');
    await open(t);
    expect(find.text('Version 99.0.0 ist da'), findsOneWidget);
    await t.tap(find.text('Später'));
    await t.pumpAndSettle();
    expect(find.text('Version 99.0.0 ist da'), findsNothing);

    // Beim Zurückkommen höchstens alle 5 Minuten suchen, und nach Später
    // erst in 3 Tagen wieder fragen.
    clock = clock.add(const Duration(minutes: 4));
    await resume(t);
    expect(updates.asked, 1);
    clock = clock.add(const Duration(days: 2));
    await resume(t);
    expect(updates.asked, 2);
    expect(find.text('Version 99.0.0 ist da'), findsNothing);
    clock = clock.add(const Duration(days: 1));
    await resume(t);
    expect(find.text('Version 99.0.0 ist da'), findsOneWidget);

    await t.tap(find.text('Aktualisieren (58 MB)'));
    await t.pump();
    expect(updates.onProgress!(.421), isTrue);
    await t.pump();
    expect(find.text('Wird geladen… 42 %'), findsOneWidget);
    await t.tap(find.text('Abbrechen'));
    expect(updates.onProgress!(.5), isFalse);
    updates.loading!.complete(false);
    await t.pumpAndSettle();
    expect(phone.installed, isEmpty);

    await t.tap(find.text('Aktualisieren (58 MB)'));
    await t.pump();
    updates.loading!.complete(true);
    await t.pumpAndSettle();
    expect(phone.installed.single, endsWith('/Cycle-Tracker-99.0.0.apk'));

    // In der Installation abgebrochen: Die Datei ist noch da.
    await t.tap(find.text('Jetzt installieren'));
    await t.pumpAndSettle();
    expect(phone.installed, hasLength(2));
    expect(updates.downloads, 2);

    // Falsche Prüfsumme: Meldung statt Installation.
    File(phone.installed.last).deleteSync();
    await t.tap(find.text('Jetzt installieren'));
    await t.pump();
    updates.loading!.completeError(DamagedFile());
    await t.pumpAndSettle();
    expect(find.textContaining('nicht die veröffentlichte'), findsOneWidget);
    expect(phone.installed, hasLength(2));

    // Auslassen: keine Frage und kein Punkt mehr, bis es eine neuere gibt.
    await t.tap(find.text('Diese Version auslassen'));
    await t.pumpAndSettle();
    clock = clock.add(const Duration(days: 9));
    await resume(t);
    expect(find.text('Version 99.0.0 ist da'), findsNothing);
    updates.release = release('99.0.1');
    clock = clock.add(const Duration(days: 1));
    await resume(t);
    expect(find.text('Version 99.0.1 ist da'), findsOneWidget);
  });

  testWidgets('Update: jedes Öffnen sucht, auch gleich noch einmal', (t) async {
    updates.release = null;
    final s = await open(t);
    expect(updates.asked, 1);
    // Neu gestartet, inzwischen ist eine Version erschienen.
    updates.release = release('99.0.0');
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(CycleTrackerApp(
      store: s,
      sync: FakeSync(s),
      reminders: Reminders(s, notifier: notifier, now: () => clock),
      lock: AppLock(s.prefs, now: () => clock, biometrics: biometrics),
      updater:
          Updater(s.prefs, client: updates, phone: phone, now: () => clock),
    ));
    await t.pumpAndSettle();
    expect(updates.asked, 2);
    expect(find.text('Version 99.0.0 ist da'), findsOneWidget);
  });

  testWidgets('Update: erscheint auch, während die App offen ist, einmal',
      (t) async {
    final news = find.text('Version 99.0.0 ist da');
    Future<void> minutes(int n) async {
      for (var i = 0; i < n; i++) {
        clock = clock.add(const Duration(minutes: 1));
        await t.pump(const Duration(minutes: 1));
        await t.pumpAndSettle();
      }
    }

    updates.release = null;
    await open(t);
    updates.release = release('99.0.0');
    await minutes(4);
    expect(updates.asked, 1);
    // Beim Tippen nicht, gleich danach schon.
    t.view.viewInsets = const FakeViewPadding(bottom: 900);
    await minutes(1);
    expect(updates.asked, 2);
    expect(news, findsNothing);
    t.view.viewInsets = FakeViewPadding.zero;
    await minutes(1);
    expect(updates.asked, 2);
    expect(news, findsOneWidget);
    // Weggewischt bleibt es bis zum nächsten Start weg.
    await t.tapAt(const Offset(195, 20));
    await t.pumpAndSettle();
    await minutes(30);
    expect(news, findsNothing);
    // Im Hintergrund wird nicht gesucht.
    final asked = updates.asked;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await minutes(30);
    expect(updates.asked, asked);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
  });

  testWidgets('Update: weggewischt kommt es beim nächsten Start wieder',
      (t) async {
    updates.release = release('99.0.0');
    final s = await open(t);
    await t.tapAt(const Offset(195, 20));
    await t.pumpAndSettle();
    expect(find.text('Version 99.0.0 ist da'), findsNothing);
    clock = clock.add(const Duration(hours: 1));
    await resume(t);
    expect(updates.asked, 2);
    expect(find.text('Version 99.0.0 ist da'), findsNothing);
    // Eine neuere wird trotzdem gezeigt.
    updates.release = release('99.0.1');
    clock = clock.add(const Duration(hours: 1));
    await resume(t);
    expect(find.text('Version 99.0.1 ist da'), findsOneWidget);
    await t.tapAt(const Offset(195, 20));
    await t.pumpAndSettle();
    final next =
        Updater(s.prefs, client: updates, phone: phone, now: () => clock);
    expect(next.shouldAsk, isTrue);
  });

  test('Update: Später gilt nur für diese Version, und Fehler nur kurz',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    Updater start([String current = '98.0.0']) => Updater(prefs,
        client: updates, phone: phone, current: current, now: () => clock);
    updates.release = release('99.0.0');
    var u = start();
    await u.checkIfDue();
    await u.later();
    expect(u.shouldAsk, isFalse);
    expect(start().shouldAsk, isFalse);
    updates.release = release('99.0.1');
    u = start();
    await u.checkIfDue();
    expect(u.shouldAsk, isTrue);

    // Kein Netz: nach einer Minute noch einmal, sonst nach fünf.
    updates
      ..offline = true
      ..asked = 0;
    u = start();
    await u.checkIfDue();
    await u.checkIfDue();
    expect(updates.asked, 1);
    updates.offline = false;
    clock = clock.add(const Duration(minutes: 1));
    await u.checkIfDue();
    expect(updates.asked, 2);
    clock = clock.add(const Duration(minutes: 4));
    await u.checkIfDue();
    expect(updates.asked, 2);
    clock = clock.add(const Duration(minutes: 1));
    await u.checkIfDue();
    expect(updates.asked, 3);

    // Gewünscht, aber von Hand installiert: Die nächste wird angeboten.
    await prefs.setInt('update_wanted', clock.millisecondsSinceEpoch);
    updates.release = release('99.0.2');
    u = start('99.0.1');
    await u.checkIfDue();
    expect(u.wanted, isFalse);
    expect(u.shouldAsk, isTrue);
  });

  testWidgets('Update: Neuigkeiten im Fenster und auf der eigenen Seite',
      (t) async {
    updates.release = release('99.0.0');
    await open(t);
    Finder rich(String s) => find.textContaining(s, findRichText: true);
    expect(rich('Pages follow the finger.'), findsOneWidget);
    for (final s in ['effective', 'Installs over', 'abc']) {
      expect(rich(s), findsNothing);
    }
    await t.tap(find.text('Später'));
    await t.pumpAndSettle();
    await openMore(t, 'Über die App');
    await t.scrollUntilVisible(find.text('Was ist neu'), 300,
        scrollable: find.byType(Scrollable).first);
    await Scrollable.ensureVisible(t.element(find.text('Was ist neu')),
        alignment: .5);
    await t.pumpAndSettle();
    // Echte Datei, daher außerhalb der Testzeit.
    await t.runAsync(() async {
      await t.tap(find.text('Was ist neu'));
      await t.pump();
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await t.pumpAndSettle();
    expect(find.text('99.0.0'), findsOneWidget);
    expect(rich('Pages follow the finger.'), findsOneWidget);
    expect(find.text(appVersion), findsOneWidget);
    expect(find.text('Installiert'), findsOneWidget);
  });

  testWidgets('Neuigkeiten: auch ausgelassene Versionen, von GitHub',
      (t) async {
    updates
      ..release = release('99.0.0')
      ..log = '# Changelog\n\n## 99.0.0 - 2027-02-02\n\n- Newest one\n\n'
          '## 98.0.0 - 2027-02-01\n\n- Left out\n\n'
          '## $appVersion - 2027-01-01\n\n- Installed one\n';
    final s = await open(t);
    await t.tap(find.text('Später'));
    await t.pumpAndSettle();
    final updater = Updater(s.prefs, client: updates, phone: phone);
    await updater.checkIfDue();
    unawaited(t.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) => ChangesScreen(updater: updater))));
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
    double top(String text) => t.getTopLeft(find.text(text)).dy;
    expect(find.text('Neu'), findsNWidgets(2));
    expect(top('99.0.0'), lessThan(top('98.0.0')));
    expect(top('98.0.0'), lessThan(top(appVersion)));
    expect(find.text('Installiert'), findsOneWidget);
  });

  testWidgets('Sperre: Zurück schließt nichts dahinter', (t) async {
    await open(t, pin: '2468');
    await enterPin(t, '2468');
    unawaited(t.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: TextField(autofocus: true)))));
    await t.pumpAndSettle();
    final field = find.byType(TextField, skipOffstage: false);
    bool focused() => t
        .state<EditableTextState>(
            find.byType(EditableText, skipOffstage: false))
        .widget
        .focusNode
        .hasFocus;
    expect(focused(), isTrue);
    // Ein kurzer Blick auf eine Benachrichtigung lässt die Tastatur offen.
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(focused(), isTrue);

    await away(t, const Duration(minutes: 1));
    expect(await t.binding.handlePopRoute(), isTrue);
    await t.pumpAndSettle();
    expect(field, findsOneWidget);
    await enterPin(t, '2468');
    expect(await t.binding.handlePopRoute(), isTrue);
    await t.pumpAndSettle();
    expect(field, findsNothing);
  });

  Future<void> leave(WidgetTester t) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused
    ]) {
      t.binding.handleAppLifecycleStateChanged(state);
    }
    await t.pump();
  }

  Future<void> comeBack(WidgetTester t) async {
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed
    ]) {
      t.binding.handleAppLifecycleStateChanged(state);
    }
    await t.pump();
  }

  testWidgets('Update: App gewechselt, öffnet sich beim Zurückkommen',
      (t) async {
    updates.release = release('99.0.0');
    await open(t);
    await t.tap(find.text('Aktualisieren (58 MB)'));
    await t.pump();
    await leave(t);
    updates.loading!.complete(true);
    await t.pump();
    await t.pump();
    // Aus dem Hintergrund würde Android sie nicht öffnen.
    expect(phone.installed, isEmpty);
    await comeBack(t);
    await t.pumpAndSettle();
    expect(phone.installed, hasLength(1));
    expect(updates.downloads, 1);

    // Danach nicht bei jedem Zurückkommen wieder.
    await leave(t);
    await comeBack(t);
    await t.pumpAndSettle();
    expect(phone.installed, hasLength(1));
  });

  testWidgets('Update: Fenster zu und im Hintergrund abgebrochen', (t) async {
    updates.release = release('99.0.0');
    await open(t);
    await t.tap(find.text('Aktualisieren (58 MB)'));
    await t.pump();
    await t.tap(find.text('Schließen'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(find.text('Version 99.0.0 ist da'), findsNothing);
    expect(updates.onProgress!(.3), isTrue);

    await leave(t);
    updates.loading!.completeError(const SocketException(''));
    await t.pump();
    await t.pump();
    expect(updates.downloads, 1);
    await comeBack(t);
    await t.pump();
    expect(updates.downloads, 2);
    // Offen geht es nach einem Aussetzer von selbst weiter.
    updates.loading!.completeError(const SocketException(''));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(updates.downloads, 3);
    updates.loading!.complete(true);
    await t.pumpAndSettle();
    expect(phone.installed, hasLength(1));
  });

  testWidgets('Update: App ganz geschlossen, geht beim Start weiter',
      (t) async {
    updates.release = release('99.0.0');
    final s = await open(t);
    await t.tap(find.text('Aktualisieren (58 MB)'));
    await t.pump();
    expect(updates.downloads, 1);

    // Neuer Start mit denselben Einstellungen, der Rest liegt noch da.
    final rest = File('${phone.dir.path}/Cycle-Tracker-99.0.0.apk.part')
      ..writeAsBytesSync([1]);
    final old = File('${phone.dir.path}/Cycle-Tracker-98.0.0.apk')
      ..writeAsBytesSync([1]);
    await t.pumpWidget(const SizedBox());
    updates = FakeUpdates()..release = release('99.0.0');
    Updater start() =>
        Updater(s.prefs, client: updates, phone: phone, now: () => clock);
    final updater = start();
    await updater.tidy();
    expect(rest.existsSync(), isTrue);
    expect(old.existsSync(), isFalse);
    final run = updater.setFront(true);
    await t.pump();
    expect(updates.downloads, 1);
    updates.loading!.complete(true);
    await t.pump();
    await run;
    expect(phone.installed, hasLength(1));

    // Abgebrochen oder lange her: nicht mehr von selbst.
    await start().setFront(true);
    expect(phone.installed, hasLength(1));
    await s.prefs.setInt('update_wanted', clock.millisecondsSinceEpoch);
    clock = clock.add(const Duration(days: 1));
    await start().setFront(true);
    expect(phone.installed, hasLength(1));
  });

  group('Update: Aufräumen', () {
    late SharedPreferences prefs;
    late File apk;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      apk = File('${phone.dir.path}/Cycle-Tracker-99.0.0.apk')
        ..writeAsBytesSync([1]);
      File('${apk.path}.part').writeAsBytesSync([1]);
      // Die Version ist gefunden, wie nach dem Suchen.
      await prefs.setString('update_found', release('99.0.0').encode());
    });

    Updater start([String current = '98.0.0']) => Updater(prefs,
        client: updates, phone: phone, current: current, now: () => clock);

    test('nach dem Update ist beim ersten Start alles weg', () async {
      final before = start();
      await before.tidy();
      expect(before.ready, isTrue);
      expect(apk.existsSync(), isTrue);

      final after = start('99.0.0');
      expect(after.available, isNull);
      await after.tidy();
      expect(phone.dir.listSync(), isEmpty);
      expect(after.ready, isFalse);
    });

    test('Auslassen löscht gleich und auch beim nächsten Start', () async {
      final updater = start();
      await updater.tidy();
      await prefs.setInt('update_wanted', clock.millisecondsSinceEpoch);
      await updater.skip();
      expect(phone.dir.listSync(), isEmpty);
      expect(updater.ready, isFalse);
      expect(updater.wanted, isFalse);
      expect(updater.available, isNotNull);

      apk.writeAsBytesSync([1]);
      await start().tidy();
      expect(phone.dir.listSync(), isEmpty);
    });

    test('Später: nach einem Abriss geht es nicht von selbst weiter', () async {
      final updater = start();
      await prefs.setInt('update_wanted', clock.millisecondsSinceEpoch);
      await updater.later();
      expect(updater.wanted, isFalse);
      expect(start().wanted, isFalse);
    });

    test('ausgelassen und doch geladen bleibt es liegen', () async {
      final updater = start();
      await updater.skip();
      final run = updater.update();
      await pumpEventQueue();
      expect(updater.skipped, isFalse);
      updates.loading!.complete(true);
      await run;
      expect(phone.installed, hasLength(1));
      // Zurück aus der Installation von Android, sie braucht die Datei noch.
      await updater.tidy();
      await start().tidy();
      expect(apk.existsSync(), isTrue);
    });
  });

  testWidgets('Update: gesperrt erst nach dem Entsperren', (t) async {
    updates.release = release('99.0.0');
    biometrics.ok = false;
    await open(t, pin: '2580');
    await enterPin(t, '2580');
    await t.tap(find.text('Aktualisieren (58 MB)'));
    await t.pump();
    await leave(t);
    updates.loading!.complete(true);
    await t.pump();
    clock = clock.add(const Duration(minutes: 5));
    await comeBack(t);
    await t.pumpAndSettle();
    expect(phone.installed, isEmpty);
    await enterPin(t, '2580');
    expect(phone.installed, hasLength(1));
  });

  testWidgets('Update: unter Mehr suchen und ausschalten', (t) async {
    updates.offline = true;
    await open(t);
    // Im Hintergrund keine Fehlermeldung.
    await openMore(t, 'Über die App');
    await t.scrollUntilVisible(find.text('Updates'), 200,
        scrollable: find.byType(Scrollable).first);
    await Scrollable.ensureVisible(t.element(find.text('Updates')),
        alignment: .5);
    await t.pumpAndSettle();
    expect(find.text('Du hast Version $appVersion.'), findsOneWidget);
    expect(find.textContaining('nicht erreichbar'), findsNothing);
    // Beim Öffnen sucht es gleich.
    await t.tap(find.text('Updates'));
    await t.pumpAndSettle();
    expect(find.textContaining('nicht erreichbar'), findsOneWidget);
    updates.offline = false;
    updates.release = release('0.0.1');
    await t.tap(find.text('Jetzt suchen'));
    await t.pumpAndSettle();
    expect(find.textContaining('Keine neuere gefunden'), findsOneWidget);

    await t.tap(find.text('Automatisch suchen'));
    await t.pumpAndSettle();
    final asked = updates.asked;
    updates.release = release('99.0.0');
    clock = clock.add(const Duration(days: 9));
    await resume(t);
    expect(updates.asked, asked);
    expect(find.text('Version 99.0.0 ist da'), findsNothing);
  });

  testWidgets('Update: fragt nicht über der Sperre', (t) async {
    updates.release = release('99.0.0');
    biometrics.ok = false;
    await open(t, pin: '2580');
    expect(find.text('Version 99.0.0 ist da'), findsNothing);
    await enterPin(t, '2580');
    expect(find.text('Version 99.0.0 ist da'), findsOneWidget);
  });

  testWidgets('Update: am iPhone öffnet sich GitHub', (t) async {
    updates.release = release('99.0.0');
    phone.canInstall = false;
    await open(t);
    expect(find.text('Version 99.0.0 ist da'), findsOneWidget);
    expect(find.textContaining('Aktualisieren ('), findsNothing);
    await t.tap(find.text('Auf GitHub öffnen'));
    await t.pumpAndSettle();
    expect('${phone.opened.single}',
        'https://github.com/MCsumz/cycle-tracker/releases/tag/v99.0.0');
    expect(updates.loading, isNull);
    expect(phone.installed, isEmpty);
  });

  testWidgets('Protokoll: ansehen, kopieren, leeren', (t) async {
    String? copied;
    t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'Clipboard.setData') {
        copied = (c.arguments as Map)['text'] as String;
      }
      return null;
    });
    await open(t);
    appLog
      ..clear()
      ..add('sync: ok');
    await openMore(t, 'Über die App');
    await t.scrollUntilVisible(find.text('Protokoll'), 300,
        scrollable: find.byType(Scrollable).first);
    await Scrollable.ensureVisible(t.element(find.text('Protokoll')),
        alignment: .5);
    await t.pumpAndSettle();
    await t.tap(find.text('Protokoll'));
    await t.pumpAndSettle();
    expect(find.textContaining('sync: ok'), findsOneWidget);
    await t.tap(find.byTooltip('Kopieren'));
    await t.pumpAndSettle();
    expect(copied, contains('Cycle Tracker $appVersion'));
    expect(copied, contains('sync: ok'));
    await t.tap(find.byTooltip('Löschen'));
    await t.pumpAndSettle();
    expect(find.text('Noch nichts da.'), findsOneWidget);
  });

  testWidgets('Vorschaubild nur ohne App-Sperre', (t) async {
    final calls = <Object?>[];
    const channel = MethodChannel('cycle_tracker/preview');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (c) {
      calls.add(c.arguments);
      return null;
    });
    final s = await open(t);
    final lock = AppLock(s.prefs);
    watchPreview(lock);
    expect(calls, [true]);
    await lock.setPin('2580');
    lock.onLifecycle(AppLifecycleState.hidden);
    lock.onLifecycle(AppLifecycleState.resumed);
    expect(calls, [true, false]);
    await lock.disable();
    expect(calls, [true, false, true]);

    // Beim Start mit Sperre bleibt es verborgen.
    await lock.setPin('2580');
    calls.clear();
    watchPreview(AppLock(s.prefs));
    expect(calls, [false]);
  });

  testWidgets('Adresse für unterwegs: eintragen, ablehnen, entfernen',
      (t) async {
    final s = await open(t);
    await s.prefs.setString('sync_address', 'server.local');
    await openMore(t, 'Mehrere Handys');
    await t.tap(find.text('Automatisch abgleichen'));
    await t.pumpAndSettle();
    expect(find.textContaining('Nicht eingerichtet'), findsOneWidget);

    Future<void> enter(String text) async {
      await t.tap(find.text('Adresse für unterwegs').first);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField), text);
      await t.tap(find.text('Speichern'));
      await t.pumpAndSettle();
    }

    // Ohne TLS nie.
    await enter('http://sync.example.com');
    expect(find.text('Das ist keine gültige Adresse'), findsOneWidget);
    expect(sync.publicAddress, isNull);
    await t.tap(find.text('Abbrechen'));
    await t.pumpAndSettle();

    final before = sync.count;
    sync.next = SyncError.refused;
    await enter('sync.example.com');
    expect(sync.publicAddress, 'https://sync.example.com');
    expect(sync.count, before + 1);
    expect(find.text('https://sync.example.com'), findsOneWidget);
    expect(find.textContaining('kennt dieses Handy nicht'), findsWidgets);

    sync.next = null;
    await enter('');
    expect(sync.publicAddress, isNull);
    expect(find.textContaining('Nicht eingerichtet'), findsOneWidget);
  });

  testWidgets('Uploads: nur die letzten fünf', (t) async {
    final s = await open(t);
    await s.prefs.setString('sync_address', 'server.local');
    await s.prefs.setString(
        'sync_uploads',
        jsonEncode([
          for (var i = 10; i > 0; i--)
            [DateTime(2026, 12, 23, 8, i).toIso8601String(), 'iPhone']
        ]));
    await openMore(t, 'Mehrere Handys');
    await t.tap(find.text('Automatisch abgleichen'));
    await t.pumpAndSettle();
    expect(find.text('iPhone'), findsNWidgets(5));
    expect(find.textContaining('08:10'), findsOneWidget);
    expect(find.textContaining('08:06'), findsOneWidget);
    expect(find.textContaining('08:05'), findsNothing);
  });

  testWidgets('PDF für den Arztbesuch speichern', (t) async {
    final files = FakeFiles();
    FilePickerPlatform.instance = files;
    final s = await open(t);
    await s.addPeriod(addDays(today, -5));
    await t.tap(find.text('Zyklen'));
    await t.pumpAndSettle();
    final button = find.text('PDF für den Arztbesuch');
    await t.scrollUntilVisible(button, 100,
        scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(button);
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await t.tap(button);
      for (var i = 0; i < 100 && files.bytes == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await t.pumpAndSettle();
    expect(files.name, 'cycle-tracker-2026-12-23.pdf');
    expect(String.fromCharCodes(files.bytes!.take(5)), '%PDF-');
    expect(find.text('Datei gespeichert.'), findsOneWidget);
  });

  testWidgets('Sicherung als Datei speichern und wieder importieren',
      (t) async {
    final files = FakeFiles();
    FilePickerPlatform.instance = files;
    final s = await open(t);
    await s.addPeriod(addDays(today, -5));
    await s.setLog(today, const DayLog(note: 'Grüße ő'));
    await openMore(t, 'Sicherung');
    Future<void> tap(String text) async {
      await t.scrollUntilVisible(find.text(text), 100,
          scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.text(text));
      await t.pumpAndSettle();
      await t.tap(find.text(text));
      await t.pumpAndSettle();
    }

    // Abgebrochen: keine Meldung.
    files.cancel = true;
    await tap('Als Datei speichern');
    expect(find.byType(SnackBar), findsNothing);
    files.cancel = false;
    await tap('Als Datei speichern');
    expect(files.name, 'cycle-tracker-2026-12-23.json');
    expect(jsonDecode(utf8.decode(files.bytes!)), isA<Map>());
    expect(find.text('Datei gespeichert.'), findsOneWidget);

    await s.deleteAll();
    await s.addPeriod(addDays(today, -40));
    await t.pumpAndSettle(const Duration(seconds: 5));
    await tap('Datei importieren');
    expect(find.textContaining('Perioden: 1'), findsOneWidget);
    await t.tap(find.text('Ersetzen'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ersetzen').last);
    await t.pumpAndSettle();
    expect(s.data.periods.single.start, addDays(today, -5));
    expect(s.log(today).note, 'Grüße ő');

    // Falsche Datei ändert nichts.
    files.bytes = Uint8List.fromList([0xff, 0xfe, 1, 2]);
    await t.pumpAndSettle(const Duration(seconds: 5));
    await tap('Datei importieren');
    expect(find.text('Das sind keine Daten aus dem Cycle Tracker.'),
        findsOneWidget);
    expect(s.data.periods, hasLength(1));
  });

  testWidgets('Von Hand abgleichen: ziehen und Ergebnis melden', (t) async {
    final s = await open(t);
    Future<void> pull(Finder f) async {
      await t.fling(f, const Offset(0, 400), 1000);
      await t.pumpAndSettle();
    }

    await t.tap(find.text('Kalender'));
    await t.pumpAndSettle();
    // Ohne Heimserver passiert beim Ziehen nichts.
    await pull(find.text('15'));
    expect(sync.count, 0);

    await s.prefs.setString('sync_address', '10.0.0.2');
    await s.setLanguage('de');
    sync.notifyListeners();
    await t.pumpAndSettle();
    await pull(find.text('15'));
    expect(sync.count, 1);
    expect(find.text('Abgeglichen.'), findsOneWidget);

    // Unterwegs. Die alte Meldung verschwindet sofort.
    sync.next = SyncError.unreachable;
    await pull(find.text('15'));
    expect(sync.count, 2);
    expect(find.text('Abgeglichen.'), findsNothing);
    expect(find.textContaining('Nicht abgeglichen'), findsOneWidget);
    await t.pumpAndSettle(const Duration(seconds: 5));
    expect(find.byType(SnackBar), findsNothing);

    // Wischen zur Seite wechselt weiter den Monat.
    await t.fling(find.text('15'), const Offset(-300, 0), 1000);
    await t.pumpAndSettle();
    expect(find.text('Januar 2027'), findsOneWidget);

    sync.next = null;
    await t.tap(find.text('Heute'));
    await t.pumpAndSettle();
    await pull(find.byType(ListView));
    expect(sync.count, 3);
    expect(find.text('Abgeglichen.'), findsOneWidget);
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
    await a.prefs.setString('sync_auth', 'ab' * 32);
    await a.prefs.setString('sync_enc', 'cd' * 32);
    await a.prefs.setString('sync_address', '10.0.0.2');
    final secrets = FakeSecrets();
    final sync = HomeSync(a, secrets: secrets);
    await sync.ready;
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
            .descendant(of: find.byType(GlassBar), matching: find.byIcon(icon))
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
