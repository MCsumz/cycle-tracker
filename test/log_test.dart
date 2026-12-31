import 'dart:io';
import 'dart:ui';

import 'package:cycle_tracker/log.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final at = DateTime(2026, 12, 29, 9, 5, 7);

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('cycle-log'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<AppLog> open(SharedPreferences prefs) async {
    final log = AppLog();
    await log.init(prefs, Future.value(dir));
    return log;
  }

  test('zählt Wiederholungen, begrenzt und überlebt einen Neustart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final log = await open(prefs);
    log
      ..add('a', at: at)
      ..add('b', at: at)
      ..add('b', at: at)
      ..add('b', at: at);
    expect(log.lines, ['12-29 09:05:07  a', '12-29 09:05:07  b (×3)']);
    await log.save();
    expect((await open(prefs)).lines, log.lines);
    for (var i = 0; i < 700; i++) {
      log.add('$i');
    }
    expect(log.lines, hasLength(500));
    expect(log.lines.last, endsWith('699'));
    log.clear();
    await log.save();
    expect((await open(prefs)).lines, isEmpty);
    // In den Einstellungen steht nichts davon.
    expect(prefs.getKeys(), isEmpty);
  });

  test('übernimmt das alte Protokoll und was vor dem Laden kam', () async {
    SharedPreferences.setMockInitialValues({
      'log': ['12-28 10:00:00  alt'],
    });
    final prefs = await SharedPreferences.getInstance();
    final log = AppLog()..add('neu', at: at);
    await log.init(prefs, Future.value(dir));
    expect(log.lines, ['12-28 10:00:00  alt', '12-29 09:05:07  neu']);
    expect(prefs.getStringList('log'), isNull);
    expect((await open(prefs)).lines, log.lines);
  });

  test('ohne Ordner läuft es weiter', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final log = AppLog();
    await log.init(prefs, Future.error(const FileSystemException('weg')));
    log.add('a');
    await log.save();
    expect(log.lines, hasLength(1));
  });

  test('Fehler ohne ihren Wortlaut', () {
    const secret = 'server.local 2026-12-13 geheim';
    final stack = StackTrace.fromString('#0 x (package:flutter/a.dart:1:2)\n'
        '#1 y (package:cycle_tracker/sync/client.dart:42:7)\n'
        '#2 z (package:cycle_tracker/main.dart:7:1)');
    for (final e in [
      const FormatException(secret, secret),
      const SocketException(secret, osError: OSError(secret, 111)),
      const HttpException(secret),
      PlatformException(code: 'update', message: secret, details: secret),
      StateError(secret),
      ArgumentError(secret),
    ]) {
      final text = AppLog.brief(e, stack);
      expect(text, isNot(contains('geheim')));
      expect(text, isNot(contains('server')));
      expect(text, contains('sync/client.dart:42 < main.dart:7'));
    }
    expect(AppLog.brief(const SocketException('', osError: OSError('', 111))),
        contains('111'));
  });

  test('Bilder je Seite, am Tempo des Bildschirms gemessen', () {
    var rate = 60.0;
    final log = AppLog();
    final frames = FrameStats(log, refreshRate: () => rate);
    FrameTiming timing(int build, int raster) => FrameTiming(
        vsyncStart: 0,
        buildStart: 0,
        buildFinish: build * 1000,
        rasterStart: 0,
        rasterFinish: raster * 1000,
        rasterFinishWallTime: 0);
    final some = [
      for (var i = 0; i < 95; i++) timing(2, 10),
      for (var i = 0; i < 5; i++) timing(3, 40),
    ];
    frames.onTimings(some);
    frames.page = 'calendar';
    // Zu wenige.
    frames.onTimings([timing(1, 1)]);
    frames.flush();
    expect(
        log.lines.single,
        contains('frames today: 100 at 60 Hz, late 5 (5.0%), '
            'build 2.0/3.0/3.0 ms, draw 10.0/40.0/40.0 ms'));

    // 10 ms reichen bei 60 Hz, bei 120 Hz nicht.
    rate = 120;
    frames.onTimings(some);
    final home = MaterialPageRoute<void>(builder: (_) => const SizedBox());
    final page = MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'LogScreen'),
        builder: (_) => const SizedBox());
    frames.didPush(home, null);
    expect(log.lines.last, contains('calendar: 100 at 120 Hz, late 100'));
    frames.didPush(page, home);
    frames.onTimings(some);
    frames.didPop(page, home);
    expect(log.lines.last, contains('frames LogScreen: 100'));
    frames.onTimings(some);
    frames.flush();
    expect(log.lines.last, contains('frames calendar: 100'));
  });
}
