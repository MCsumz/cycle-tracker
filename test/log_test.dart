import 'dart:io';
import 'dart:ui';

import 'package:cycle_tracker/log.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final at = DateTime(2026, 12, 29, 9, 5, 7);

  test('zählt Wiederholungen, begrenzt und überlebt einen Neustart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final log = AppLog()..init(prefs);
    log
      ..add('a', at: at)
      ..add('b', at: at)
      ..add('b', at: at)
      ..add('b', at: at);
    expect(log.lines, ['12-29 09:05:07  a', '12-29 09:05:07  b (×3)']);
    expect((AppLog()..init(prefs)).lines, log.lines);
    for (var i = 0; i < 300; i++) {
      log.add('$i');
    }
    expect(log.lines, hasLength(200));
    expect(log.lines.last, endsWith('299'));
    log.clear();
    expect((AppLog()..init(prefs)).lines, isEmpty);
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

  test('Bilder je Seite', () {
    final log = AppLog();
    final frames = FrameStats(log);
    FrameTiming timing(int build, int raster) => FrameTiming(
        vsyncStart: 0,
        buildStart: 0,
        buildFinish: build * 1000,
        rasterStart: 0,
        rasterFinish: raster * 1000,
        rasterFinishWallTime: 0);
    frames.onTimings([
      for (var i = 0; i < 95; i++) timing(2, 5),
      for (var i = 0; i < 5; i++) timing(3, 40),
    ]);
    frames.page = 'calendar';
    frames.onTimings([timing(1, 1)]);
    frames.flush();
    expect(
        log.lines.single,
        contains(
            'frames today: 100, slow 5 (5.0%), build 2/2/3 ms, raster 5/5/40 ms'));
    frames.flush();
    expect(log.lines, hasLength(1));
  });
}
