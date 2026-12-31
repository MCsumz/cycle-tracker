import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'version.dart';

/// Technisches Protokoll für die Fehlersuche. Es bleibt am Handy, bis man es
/// selbst kopiert oder teilt.
///
/// Hier darf nie stehen, was jemand eingetragen hat, und auch keine Adresse
/// und kein Schlüssel. Deshalb kommen Fehlermeldungen nicht im Wortlaut
/// hinein, siehe [brief].
class AppLog extends ChangeNotifier {
  static const _key = 'log';
  static const _max = 500;
  static const _saveAfter = Duration(seconds: 3);

  File? _file;
  Timer? _timer;

  /// Ein Schreiben nach dem anderen.
  Future<void> _writing = Future.value();
  final _lines = <String>[];
  String _last = '';
  int _times = 1;

  /// Älteste zuerst.
  List<String> get lines => List.unmodifiable(_lines);

  /// Liest, was vom letzten Mal da ist. Was inzwischen dazukam, bleibt.
  ///
  /// Das Protokoll hat eine eigene Datei: In den Einstellungen würde jede
  /// Zeile alles andere mit neu schreiben, auch die Einträge.
  Future<void> init(SharedPreferences prefs, Future<Directory> dir) async {
    try {
      final file = File('${(await dir).path}/log.txt');
      final old = [
        // Bis 0.8.0 lag es in den Einstellungen.
        ...?prefs.getStringList(_key),
        if (await file.exists()) ...await file.readAsLines(),
      ];
      _lines.insertAll(0, old);
      _trim();
      _file = file;
      await save();
      await prefs.remove(_key);
      notifyListeners();
    } catch (e) {
      // Nicht eintragen, das käme gleich wieder hierher.
      debugPrint('Protokoll: $e');
    }
  }

  void _trim() {
    if (_lines.length > _max) _lines.removeRange(0, _lines.length - _max);
  }

  void add(String text, {DateTime? at}) {
    // Dasselbe gleich noch einmal wird nur gezählt.
    if (text == _last && _lines.isNotEmpty) {
      _times++;
      _lines.removeLast();
    } else {
      _last = text;
      _times = 1;
    }
    final t = (at ?? DateTime.now()).toIso8601String();
    _lines.add('${t.substring(5, 10)} ${t.substring(11, 19)}  $text'
        '${_times > 1 ? ' (×$_times)' : ''}');
    _trim();
    if (_file != null) _timer ??= Timer(_saveAfter, save);
    notifyListeners();
  }

  /// Gleich schreiben, etwa bevor die App in den Hintergrund geht.
  Future<void> save() {
    _timer?.cancel();
    _timer = null;
    final file = _file;
    if (file == null) return _writing;
    final text = _lines.map((l) => '$l\n').join();
    return _writing = _writing.then((_) async {
      try {
        await file.writeAsString(text, flush: true);
      } catch (e) {
        debugPrint('Protokoll: $e');
      }
    });
  }

  void clear() {
    _lines.clear();
    _last = '';
    unawaited(save());
    notifyListeners();
  }

  void error(String where, Object e, [StackTrace? stack]) =>
      add('$where: ${brief(e, stack)}');

  /// Art des Fehlers und Stelle im eigenen Code. Der Wortlaut könnte
  /// Einträge oder die Adresse des Servers enthalten.
  static String brief(Object e, [StackTrace? stack]) {
    final code = switch (e) {
      SocketException(:final osError) when osError != null =>
        ' ${osError.errorCode}',
      PlatformException(:final code) => ' $code',
      _ => '',
    };
    final places = RegExp(r'package:cycle_tracker/([\w/]+\.dart:\d+)')
        .allMatches('${stack ?? ''}')
        .map((m) => m[1]!)
        .take(4)
        .join(' < ');
    return '${e.runtimeType}$code${places.isEmpty ? '' : ' at $places'}';
  }

  /// Mit Angaben zum Gerät, zum Kopieren und Teilen.
  String export() {
    final view = PlatformDispatcher.instance.implicitView;
    final size = view?.physicalSize;
    return [
      'Cycle Tracker $appVersion',
      '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      if (view != null)
        '${size!.width.round()}x${size.height.round()} '
            '@${view.devicePixelRatio.toStringAsFixed(2)} '
            '${view.display.refreshRate.round()} Hz',
      '',
      ..._lines,
    ].join('\n');
  }
}

final appLog = AppLog();

/// Misst, wie flüssig jede Seite läuft, gegen das Tempo, das der Bildschirm
/// wirklich hat: Bei 120 Hz bleiben nur 8,3 ms je Bild. Eine Zeile je Seite,
/// sobald man sie verlässt oder die App in den Hintergrund geht. Fenster von
/// unten zählen zur Seite darunter.
class FrameStats extends NavigatorObserver {
  FrameStats(this.log, {double Function()? refreshRate})
      : _refreshRate = refreshRate ?? _display;
  final AppLog log;
  final double Function() _refreshRate;

  /// Weniger sagt über eine Seite nichts aus.
  static const _enough = 60;
  static const _most = 6000;

  static double _display() {
    final views = PlatformDispatcher.instance.views;
    final rate = views.isEmpty ? 0.0 : views.first.display.refreshRate;
    return rate > 0 ? rate : 60;
  }

  String _page = 'today';
  final _open = <Route<dynamic>>[];
  final _build = <int>[];
  final _draw = <int>[];
  int _late = 0;
  double _rate = 60;

  set page(String name) {
    if (name == _page) return;
    flush();
    _page = name;
  }

  void onTimings(List<FrameTiming> timings) {
    _rate = _refreshRate();
    for (final t in timings) {
      final build = t.buildDuration.inMicroseconds;
      final draw = t.rasterDuration.inMicroseconds;
      _build.add(build);
      _draw.add(draw);
      if (max(build, draw) > 1000000 / _rate) _late++;
    }
    if (_build.length >= _most) flush();
  }

  void flush() {
    final n = _build.length;
    if (n >= _enough) {
      final where =
          _open.length < 2 ? _page : _open.last.settings.name ?? 'page';
      log.add('frames $where: $n at ${_rate.round()} Hz, late $_late '
          '(${(100 * _late / n).toStringAsFixed(1)}%), '
          'build ${_of(_build)}, draw ${_of(_draw)}');
    }
    _build.clear();
    _draw.clear();
    _late = 0;
  }

  /// Üblich, das langsamste Hundertstel und das schlechteste Bild.
  static String _of(List<int> micros) {
    final sorted = [...micros]..sort();
    String ms(int i) => (sorted[i] / 1000).toStringAsFixed(1);
    return '${ms(sorted.length ~/ 2)}/${ms(sorted.length * 99 ~/ 100)}/'
        '${ms(sorted.length - 1)} ms';
  }

  void _change(void Function() change) {
    flush();
    change();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) _change(() => _open.add(route));
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) _change(() => _open.remove(route));
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      didPop(route, previousRoute);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _change(() {
        _open.remove(oldRoute);
        if (newRoute is PageRoute) _open.add(newRoute);
      });
}
