import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'engine.dart';
import 'models.dart';

/// Hält alle Daten, speichert sie lokal auf dem Gerät und rechnet neu.
class Store extends ChangeNotifier {
  Store(this._prefs, this.data, {DateTime? today}) : _fixedToday = today {
    _recompute();
  }

  static const _key = 'data';
  static const _brokenKey = 'data_broken';

  static Future<Store> load({DateTime? today}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    var data = AppData();
    if (raw != null) {
      try {
        data = _decode(raw);
      } catch (_) {
        // Nicht lesbare Daten aufheben statt überschreiben.
        await prefs.setString(_brokenKey, raw);
      }
    }
    return Store(prefs, data, today: today);
  }

  static AppData _decode(String raw) =>
      AppData.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));

  final SharedPreferences _prefs;
  final DateTime? _fixedToday;
  AppData data;
  late CycleEngine engine;

  DateTime get today => _fixedToday ?? todayDate();

  void _recompute() => engine = CycleEngine(data, today);

  /// Nach Mitternacht oder beim Zurückkehren in die App aufrufen.
  void refreshDay() {
    if (engine.today != today) {
      _recompute();
      notifyListeners();
    }
  }

  Future<void> _changed() async {
    data.periods.sort((a, b) => a.start.compareTo(b.start));
    _recompute();
    notifyListeners();
    await _prefs.setString(_key, jsonEncode(data.toJson()));
  }

  Future<void> accept() {
    data.accepted = true;
    return _changed();
  }

  Future<void> setSpecialSituation(bool v) {
    data.specialSituation = v;
    return _changed();
  }

  DayLog log(DateTime d) => data.logs[dayKey(d)] ?? const DayLog();

  Future<void> setLog(DateTime d, DayLog l) {
    if (l.isEmpty) {
      data.logs.remove(dayKey(d));
    } else {
      data.logs[dayKey(d)] = l;
    }
    return _changed();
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
    if (periodStartingOn(start) != null) return;
    data.periods.add(Period(start));
    await _changed();
  }

  Future<void> movePeriod(Period p, DateTime start) {
    p.start = start;
    if (p.end != null && p.end!.isBefore(start)) p.end = null;
    return _changed();
  }

  Future<void> setPeriodEnd(Period p, DateTime? end) {
    p.end = end;
    return _changed();
  }

  Future<void> removePeriod(Period p) {
    data.periods.remove(p);
    return _changed();
  }

  String export() => jsonEncode(data.toJson());

  /// Ersetzt alle Daten. Wirft FormatException, wenn der Text nicht passt.
  Future<void> import(String text) {
    final AppData next;
    try {
      next = _decode(text.trim());
    } catch (_) {
      throw const FormatException('Keine Cycle-Tracker-Daten');
    }
    next.accepted = data.accepted;
    data = next;
    return _changed();
  }

  Future<void> deleteAll() {
    data = AppData(accepted: data.accepted);
    return _changed();
  }
}
