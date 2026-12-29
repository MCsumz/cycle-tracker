import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'doc.dart';
import 'engine.dart';
import 'models.dart';
import 'ui.dart' show Accent;

/// Hält alle Daten, speichert sie lokal auf dem Gerät und rechnet neu.
class Store extends ChangeNotifier {
  Store._(this.prefs, this.doc, this._accepted, this._fixedToday, this._now) {
    _recompute();
  }

  static const _key = 'data';
  static const _brokenKey = 'data_broken';
  static const _acceptedKey = 'accepted';
  static const _languageKey = 'language';
  static const _accentKey = 'accent';
  static const _themeKey = 'theme';
  static const _glassKey = 'glass_menu';
  static const _emergencyKey = 'emergency_read';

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

  /// Aussehen, gilt nur für dieses Handy.
  Accent get accent =>
      Accent.values.asNameMap()[prefs.getString(_accentKey)] ?? Accent.rose;

  Future<void> setAccent(Accent a) async {
    await prefs.setString(_accentKey, a.name);
    notifyListeners();
  }

  /// Menü aus durchsichtigem Glas, wo das Handy es kann.
  bool get glassMenu => prefs.getBool(_glassKey) ?? true;

  Future<void> setGlassMenu(bool on) async {
    await prefs.setBool(_glassKey, on);
    notifyListeners();
  }

  ThemeMode get themeMode =>
      ThemeMode.values.asNameMap()[prefs.getString(_themeKey)] ??
      ThemeMode.system;

  Future<void> setThemeMode(ThemeMode m) async {
    await prefs.setString(_themeKey, m.name);
    notifyListeners();
  }

  /// Tage, deren Hinweis auf die Pille danach auf diesem Handy gelesen ist.
  List<String> get readEmergencies =>
      prefs.getStringList(_emergencyKey) ?? const [];

  Future<void> markEmergenciesRead(List<DateTime> days) async {
    await prefs.setStringList(_emergencyKey, [for (final d in days) dayKey(d)]);
    notifyListeners();
  }

  Future<void> setSpecialSituation(bool v) => _set({Doc.specialKey: v});

  Future<void> setUsualLength(UsualLength? v) =>
      _set({Doc.usualKey: v?.toJson()});

  Future<void> setStrictMode(bool v) => _set({Doc.strictKey: v});

  DayLog log(DateTime d) => data.logs[dayKey(d)] ?? const DayLog();

  /// Periode, in der [d] liegt.
  Period? periodOn(DateTime d) {
    final p = periodBefore(d);
    return p == null || d.isAfter(engine.periodEnd(p)) ? null : p;
  }

  List<DateTime> _daysOf(Period p) => [
        for (var d = p.start;
            !d.isAfter(engine.periodEnd(p));
            d = addDays(d, 1))
          d
      ];

  /// Verschiedene Einträge für [field] in der Periode [p].
  Set<Object> _entries(Period p, String field) => {
        doc.value(Doc.periodLogKey(p.start, field)),
        for (final d in _daysOf(p)) doc.value(Doc.logKey(d, field)),
      }.nonNulls.toSet();

  /// Was in [p] für alle Tage ohne eigenen Eintrag gilt. Steht bisher nur an
  /// einzelnen Tagen etwas (vor 0.3.3) und überall dasselbe, zählt das.
  Object? _forPeriod(Period p, String field) {
    final entries = _entries(p, field);
    return doc.value(Doc.periodLogKey(p.start, field)) ??
        (entries.length == 1 ? entries.single : null);
  }

  /// Wie [log], in einer Periode ergänzt um das, was für alle ihre Tage gilt.
  DayLog fullLog(DateTime d) {
    final p = periodOn(d);
    if (p == null) return log(d);
    return DayLog.fromFields({
      ...log(d).toFields(),
      for (final f in DayLog.periodFields)
        f: doc.value(Doc.logKey(d, f)) ?? _forPeriod(p, f),
    });
  }

  /// Sind Blutung und Schmerzen in [p] überall gleich eingetragen?
  bool sameAllPeriod(Period p) =>
      DayLog.periodFields.every((f) => _entries(p, f).length <= 1);

  /// Schreibt nur die Felder, die sich gegenüber [before] geändert haben.
  /// Was inzwischen vom anderen Handy kam, bleibt so erhalten. Mit
  /// [wholePeriod] gelten Blutung und Schmerzen für die ganze Periode.
  Future<void> setLog(DateTime d, DayLog l,
      {DayLog? before, bool wholePeriod = false}) {
    final old = (before ?? fullLog(d)).toFields();
    final fields = l.toFields();
    final p = periodOn(d);
    final values = {
      for (final e in fields.entries)
        if ('${e.value}' != '${old[e.key]}') Doc.logKey(d, e.key): e.value,
    };
    if (p != null) {
      for (final f in DayLog.periodFields) {
        final whole = Doc.periodLogKey(p.start, f);
        if (wholePeriod) {
          values[whole] = fields[f];
          for (final x in _daysOf(p)) {
            values[Doc.logKey(x, f)] = null;
          }
        } else if (values.containsKey(Doc.logKey(d, f))) {
          // „Keine“ muss hier ausdrücklich dastehen, sonst gälte wieder die
          // Angabe für die ganze Periode.
          values[Doc.logKey(d, f)] ??= f == 'pain' ? 0 : Bleeding.none.name;
        }
      }
    }
    return _set(values);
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

  Future<void> removePeriod(Period p) => _set({
        Doc.periodKey(p.start): null,
        for (final f in DayLog.periodFields) Doc.periodLogKey(p.start, f): null,
      });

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
