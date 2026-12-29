import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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
  static const _max = 200;

  SharedPreferences? _prefs;
  final _lines = <String>[];
  String _last = '';
  int _times = 1;

  /// Älteste zuerst.
  List<String> get lines => List.unmodifiable(_lines);

  void init(SharedPreferences prefs) {
    _prefs = prefs;
    _lines.insertAll(0, prefs.getStringList(_key) ?? const []);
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
    if (_lines.length > _max) _lines.removeRange(0, _lines.length - _max);
    _prefs?.setStringList(_key, _lines).ignore();
    notifyListeners();
  }

  void clear() {
    _lines.clear();
    _last = '';
    _prefs?.remove(_key).ignore();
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

/// Misst, wie flüssig die Seiten laufen. Eine Zeile je Seite, sobald die App
/// in den Hintergrund geht.
class FrameStats {
  FrameStats(this.log);
  final AppLog log;
  String page = 'today';
  final _pages = <String, _Frames>{};

  void onTimings(List<FrameTiming> timings) {
    final f = _pages.putIfAbsent(page, _Frames.new);
    for (final t in timings) {
      f.add(t.buildDuration, t.rasterDuration);
    }
  }

  void flush() {
    for (final MapEntry(:key, :value) in _pages.entries) {
      if (value.count >= 30) log.add('frames $key: $value');
    }
    _pages.clear();
  }
}

class _Frames {
  int count = 0;
  int slow = 0;
  final _build = _Times();
  final _raster = _Times();

  void add(Duration build, Duration raster) {
    count++;
    // Länger als ein Bild bei 60 Hz: sichtbar gestockt.
    if (max(build.inMicroseconds, raster.inMicroseconds) > 16667) slow++;
    _build.add(build);
    _raster.add(raster);
  }

  @override
  String toString() =>
      '$count, slow $slow (${(100 * slow / count).toStringAsFixed(1)}%), '
      'build $_build, raster $_raster';
}

/// Häufigkeit je Millisekunde, damit nichts Langes gespeichert wird.
class _Times {
  final _ms = List.filled(101, 0);
  int _count = 0;
  int _worst = 0;

  void add(Duration d) {
    _ms[min(100, d.inMilliseconds)]++;
    _count++;
    _worst = max(_worst, d.inMilliseconds);
  }

  int _below(double share) {
    var seen = 0;
    for (var i = 0; i < _ms.length; i++) {
      seen += _ms[i];
      if (seen >= _count * share) return i;
    }
    return 100;
  }

  @override
  String toString() => '${_below(.5)}/${_below(.95)}/$_worst ms';
}
