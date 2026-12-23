/// Speicher- und Austauschformat.
///
/// Alle Daten liegen als flache Liste von Feldern vor, jedes mit dem Zeitpunkt
/// seiner letzten Änderung. Beim Zusammenführen gewinnt je Feld die neuere
/// Änderung. Dadurch ist es egal, in welcher Reihenfolge und wie oft zwei
/// Geräte abgleichen, und gelöschte Einträge kommen nicht zurück.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'models.dart';

/// [v] ist null, wenn das Feld gelöscht wurde.
typedef DocEntry = ({int t, Object? v});

class Doc {
  Doc([Map<String, DocEntry>? entries]) : entries = entries ?? {};

  static const specialKey = 's/special';
  static const strictKey = 's/strict';
  static const usualKey = 's/usual';
  static const _compactPrefix = 'CTX1:';

  final Map<String, DocEntry> entries;

  static String periodKey(DateTime start) => 'p/${dayKey(start)}';

  /// Angabe für die ganze Periode, Felder wie bei [logKey].
  static String periodLogKey(DateTime start, String field) =>
      'q/${dayKey(start)}/$field';
  static String unusualKey(DateTime day) => 'u/${dayKey(day)}';
  static String logKey(DateTime day, String field) => 'l/${dayKey(day)}/$field';

  /// Liest JSON (auch das Format von 0.1.0) oder die kompakte Form.
  /// Wirft [FormatException], sobald ein bekanntes Feld nicht stimmt: Halb
  /// gelesene Daten könnten falsche grüne Tage ergeben.
  factory Doc.parse(String text) {
    try {
      var s = text.trim();
      if (s.startsWith(_compactPrefix)) {
        s = utf8.decode(
          gzip.decode(base64Url.decode(s.substring(_compactPrefix.length))),
        );
      }
      final j = jsonDecode(s) as Map;
      final doc = switch (j['format']) {
        1 => _fromFormat1(j),
        2 => Doc({
            for (final e in (j['e'] as Map).entries)
              e.key as String: (
                t: (e.value as List)[0] as int,
                v: (e.value as List)[1] as Object?,
              ),
          }),
        _ => throw const FormatException('Unbekanntes Format'),
      };
      doc.toData();
      return doc;
    } on FormatException {
      rethrow;
    } catch (e) {
      throw FormatException('Keine Cycle-Tracker-Daten: $e');
    }
  }

  static Doc _fromFormat1(Map<dynamic, dynamic> j) {
    final doc = Doc();
    for (final p in j['periods'] as List) {
      doc.entries[periodKey(parseDay((p as Map)['start'] as String))] = (
        t: 1,
        v: p['end'] ?? '',
      );
    }
    for (final e in ((j['logs'] as Map?) ?? {}).entries) {
      final log = Map<String, dynamic>.from(e.value as Map);
      if (log['temp'] != null && log.remove('disturbed') == true) {
        log['temp'] = [log['temp'], 1];
      }
      for (final f in log.entries) {
        doc.entries[logKey(parseDay(e.key as String), f.key)] = (
          t: 1,
          v: f.value,
        );
      }
    }
    if (j['specialSituation'] == true) {
      doc.entries[specialKey] = (t: 1, v: true);
    }
    return doc;
  }

  /// Immer gleiche Schreibweise, damit gleiche Daten gleichen Text ergeben.
  String encode() {
    final keys = entries.keys.toList()..sort();
    return jsonEncode({
      'format': 2,
      'e': {
        for (final k in keys) k: [entries[k]!.t, entries[k]!.v],
      },
    });
  }

  /// Zum Verschicken als Text.
  String encodeCompact() =>
      '$_compactPrefix${base64Url.encode(gzip.encode(utf8.encode(encode())))}';

  Object? value(String key) => entries[key]?.v;

  /// Setzt ein Feld. Gibt false zurück, wenn sich nichts ändert.
  bool set(String key, Object? v, int now) {
    final old = entries[key];
    if (jsonEncode(old?.v) == jsonEncode(v)) return false;
    entries[key] = (t: max(now, (old?.t ?? 0) + 1), v: v);
    return true;
  }

  /// Übernimmt alles Neuere aus [other]. Gibt true zurück, wenn sich etwas
  /// geändert hat.
  bool merge(Doc other) {
    var changed = false;
    for (final e in other.entries.entries) {
      final mine = entries[e.key];
      if (mine == null || _newer(e.value, mine)) {
        entries[e.key] = e.value;
        changed = true;
      }
    }
    return changed;
  }

  /// Bei gleicher Zeit entscheidet der Inhalt, damit beide Geräte gleich
  /// entscheiden ("true" schlägt "false", also die strengere Einstellung).
  static bool _newer(DocEntry a, DocEntry b) =>
      a.t != b.t ? a.t > b.t : jsonEncode(a.v).compareTo(jsonEncode(b.v)) > 0;

  AppData toData({bool accepted = false}) {
    final periods = <Period>[];
    final fields = <String, Map<String, Object>>{};
    final unusual = <DateTime>{};
    final periodFields = <String, Map<String, Object>>{};
    for (final e in entries.entries) {
      final v = e.value.v;
      final parts = e.key.split('/');
      if (v == null) continue;
      if (parts.length == 2 && parts[0] == 'p') {
        final end = v as String;
        final start = _day(parts[1]);
        final last = end.isEmpty ? null : _day(end);
        if (last != null && last.isBefore(start)) {
          throw const FormatException('Periodenende vor dem Beginn');
        }
        periods.add(Period(start, last));
      } else if (parts.length == 2 && parts[0] == 'u') {
        if (v as bool) unusual.add(_day(parts[1]));
      } else if (parts.length == 3 && parts[0] == 'q') {
        (periodFields[dayKey(_day(parts[1]))] ??= {})[parts[2]] = v;
      } else if (parts.length == 3 && parts[0] == 'l') {
        (fields[dayKey(_day(parts[1]))] ??= {})[parts[2]] = v;
      }
    }
    periods.sort((a, b) => a.start.compareTo(b.start));
    return AppData(
      periods: periods,
      logs: {
        for (final e in fields.entries) e.key: DayLog.fromFields(e.value),
      },
      periodLogs: {
        for (final e in periodFields.entries) e.key: DayLog.fromFields(e.value),
      },
      unusualDays: unusual,
      usualLength: switch (value(usualKey)) {
        null => null,
        final v => UsualLength.fromJson(v),
      },
      accepted: accepted,
      specialSituation: (value(specialKey) as bool?) ?? false,
      strictMode: (value(strictKey) as bool?) ?? false,
    );
  }

  static DateTime _day(String s) {
    final d = parseDay(s);
    if (dayKey(d) != s) throw FormatException('Kein gültiges Datum: $s');
    return d;
  }
}
