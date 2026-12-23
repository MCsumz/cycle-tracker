import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'doc.dart';
import 'engine.dart';
import 'models.dart';

/// Hält alle Daten, speichert sie lokal auf dem Gerät und rechnet neu.
class Store extends ChangeNotifier {
  Store._(this.prefs, this.doc, this._accepted, this._fixedToday, this._now) {
    _recompute();
  }

  static const _key = 'data';
  static const _brokenKey = 'data_broken';
  static const _acceptedKey = 'accepted';
  static const _languageKey = 'language';

  static Future<Store> load({DateTime? today, int Function()? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    var doc = Doc();
    var accepted = prefs.getBool(_acceptedKey);
    if (raw != null) {
      try {
        doc = Doc.parse(raw);
        // 0.1.0 hatte die Bestätigung noch bei den Daten.
        accepted ??= raw.contains('"accepted":true');
      } catch (_) {
        // Nicht lesbare Daten aufheben statt überschreiben.
        await prefs.setString(_brokenKey, raw);
      }
    }
    return Store._(
      prefs,
      doc,
      accepted ?? false,
      today,
      now ?? () => DateTime.now().millisecondsSinceEpoch ~/ 1000,
    );
  }

  final SharedPreferences prefs;
  final DateTime? _fixedToday;
  final int Function() _now;
  bool _accepted;
  Doc doc;
  late AppData data;
  late CycleEngine engine;

  DateTime get today => _fixedToday ?? todayDate();

  void _recompute() {
    data = doc.toData(accepted: _accepted);
    engine = CycleEngine(data, today);
  }

  /// Nach Mitternacht oder beim Zurückkehren in die App aufrufen.
  void refreshDay() {
    if (engine.today != today) {
      _recompute();
      notifyListeners();
    }
  }

  Future<void> _changed() async {
    _recompute();
    notifyListeners();
    await prefs.setString(_key, doc.encode());
  }

  Future<void> _set(Map<String, Object?> values) async {
    final now = _now();
    var changed = false;
    values.forEach((k, v) => changed = doc.set(k, v, now) || changed);
    if (changed) await _changed();
  }

  Future<void> accept() async {
    _accepted = true;
    await prefs.setBool(_acceptedKey, true);
    await _changed();
  }

  /// Gilt nur für dieses Handy. null = Sprache des Handys.
  String? get language => prefs.getString(_languageKey);

  Future<void> setLanguage(String? code) async {
    code == null
        ? await prefs.remove(_languageKey)
        : await prefs.setString(_languageKey, code);
    notifyListeners();
  }

  Future<void> setSpecialSituation(bool v) => _set({Doc.specialKey: v});

  Future<void> setStrictMode(bool v) => _set({Doc.strictKey: v});

  DayLog log(DateTime d) => data.logs[dayKey(d)] ?? const DayLog();

  /// Schreibt nur die Felder, die sich gegenüber [before] geändert haben.
  /// Was inzwischen vom anderen Handy kam, bleibt so erhalten.
  Future<void> setLog(DateTime d, DayLog l, {DayLog? before}) {
    final old = (before ?? log(d)).toFields();
    return _set({
      for (final e in l.toFields().entries)
        if ('${e.value}' != '${old[e.key]}') Doc.logKey(d, e.key): e.value,
    });
  }

  /// Markiert den Zyklus, in dem [d] liegt, oder nimmt die Markierung zurück.
  Future<void> setUnusual(DateTime d, bool on) {
    final c = engine.cycleFor(d);
    return _set({
      if (on)
        Doc.unusualKey(d): true
      else
        for (final x in data.unusualDays)
          if (engine.cycleFor(x)?.start == c?.start) Doc.unusualKey(x): null,
    });
  }

  Period? periodStartingOn(DateTime d) {
    for (final p in data.periods) {
      if (p.start == d) return p;
    }
    return null;
  }

  /// Letzte Periode, die an oder vor [d] begonnen hat.
  Period? periodBefore(DateTime d) {
    Period? found;
    for (final p in data.periods) {
      if (!p.start.isAfter(d)) found = p;
    }
    return found;
  }

  /// Kleinster Abstand in Tagen zu einem anderen Periodenbeginn.
  int? distanceToNearestStart(DateTime d) {
    int? best;
    for (final p in data.periods) {
      final n = daysBetween(p.start, d).abs();
      if (n > 0 && (best == null || n < best)) best = n;
    }
    return best;
  }

  Future<void> addPeriod(DateTime start) async {
    if (periodStartingOn(start) == null) await _set({Doc.periodKey(start): ''});
  }

  Future<void> setPeriodEnd(Period p, DateTime? end) =>
      _set({Doc.periodKey(p.start): end == null ? '' : dayKey(end)});

  Future<void> removePeriod(Period p) => _set({Doc.periodKey(p.start): null});

  /// Führt Daten eines anderen Geräts mit den eigenen zusammen.
  Future<bool> mergeIn(Doc other) async {
    if (!doc.merge(other)) return false;
    await _changed();
    return true;
  }

  /// Macht [backup] zum neuen Stand, auch gegenüber verbundenen Geräten.
  Future<void> restore(Doc backup) => _set({
        for (final k in {...doc.entries.keys, ...backup.entries.keys})
          k: backup.value(k),
      });

  /// Löscht alles auf diesem Gerät, ohne es anderen Geräten mitzuteilen.
  Future<void> deleteAll() {
    doc = Doc();
    return _changed();
  }
}
