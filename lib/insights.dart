import 'dart:math';

import 'engine.dart';
import 'models.dart';
import 'store.dart';

/// So viele Tage nach dem Sex ist die Pille danach höchstens möglich.
const morningAfterDays = 5;

/// Auswertungen für die Seite „Zyklen“. Jeder Wert ist null, solange die Daten
/// dafür nicht reichen. Auf die Farben hat nichts davon Einfluss.
class Insights {
  Insights(this.store);
  final Store store;

  CycleEngine get _e => store.engine;

  /// So lange nach dem Sex ist ein Schwangerschaftstest verlässlich.
  static const testAfterDays = 21;

  /// Größter Unterschied zwischen den Zyklen, ab drei Zyklen.
  int? get spread => _e.stats.count < 3 ? null : _e.stats.spread;

  /// Perioden pro Jahr, ab drei Zyklen.
  int? get perYear =>
      _e.stats.count < 3 ? null : (365 / _e.stats.typical).round();

  /// Um wie viele Tage die Vorhersage der nächsten Periode im Schnitt daneben
  /// lag, ab drei Vergleichen. Vorhergesagt wird nur mit den Zyklen davor.
  double? get predictionError {
    final all = _e.stats.lengths;
    final errors = [
      for (var i = 3; i < all.length; i++)
        (CycleStats(all.sublist(0, i)).typical - all[i]).abs()
    ];
    return errors.length < 3 ? null : _mean(errors);
  }

  List<Period> get _ended => [for (final c in _e.cycles) c.period]
      .where((p) => p.end != null)
      .toList();

  /// Durchschnittliche Dauer der Blutung, ab zwei Perioden.
  double? get bleedingDays =>
      _ended.length < 2 ? null : _mean([for (final p in _ended) p.length!]);

  /// Stärkste Blutung und Schmerzen, wie sie in den meisten Perioden waren.
  /// Ab zwei Perioden mit Angaben.
  Bleeding? get usualBleeding =>
      _mostCommon((l) => l.bleeding.index, (v) => Bleeding.values[v]);
  int? get usualPain => _mostCommon((l) => l.pain, (v) => v);

  /// Stärkste Blutung und Schmerzen in der Periode von [c].
  ({Bleeding bleeding, int pain}) worst(Cycle c) {
    var bleeding = 0, pain = 0;
    for (var d = c.start;
        !d.isAfter(_e.periodEnd(c.period));
        d = addDays(d, 1)) {
      final l = store.fullLog(d);
      bleeding = max(bleeding, l.bleeding.index);
      pain = max(pain, l.pain);
    }
    return (bleeding: Bleeding.values[bleeding], pain: pain);
  }

  T? _mostCommon<T>(int Function(DayLog) value, T Function(int) result) {
    final counts = <int, int>{};
    var periods = 0;
    for (final c in _e.cycles) {
      final w = worst(c);
      final most = value(DayLog(bleeding: w.bleeding, pain: w.pain));
      // 0 heißt nicht eingetragen oder keine, das lässt sich nicht trennen.
      if (most == 0) continue;
      periods++;
      counts[most] = (counts[most] ?? 0) + 1;
    }
    if (periods < 2) return null;
    final best = counts.entries.reduce((a, b) =>
        b.value > a.value || b.value == a.value && b.key > a.key ? b : a);
    return result(best.key);
  }

  List<Cycle> get _measured => _e.cycles.where((c) => c.shift != null).toList();

  /// Frühester und spätester gemessener Eisprung, ab zwei Messungen.
  ({int first, int last, int count})? get ovulation {
    final days = [for (final c in _measured) c.ovulationDay];
    return days.length < 2
        ? null
        : (first: days.reduce(min), last: days.reduce(max), count: days.length);
  }

  /// Tage vom gemessenen Eisprung bis zur nächsten Periode, ab zwei Zyklen.
  double? get lutealDays {
    final days = [
      for (final c in _measured)
        if (c.length != null) c.length! - c.ovulationDay
    ];
    return days.length < 2 ? null : _mean(days);
  }

  /// Wie oft der Eisprungschmerz höchstens einen Tag neben dem gemessenen
  /// Eisprung lag.
  ({int close, int count})? get painMatches {
    final c = _measured.where((c) => c.ovulationPainDays.isNotEmpty);
    return c.isEmpty
        ? null
        : (
            close: c
                .where((c) => c.ovulationPainDays
                    .any((d) => (d - c.ovulationDay).abs() <= 1))
                .length,
            count: c.length
          );
  }

  /// Riskanter Sex an roten Tagen dieses Zyklus, für den die Pille danach
  /// noch möglich ist, ältester Tag zuerst.
  List<DateTime> get emergencyDays => [
        for (var n = morningAfterDays; n >= 0; n--)
          if (isEmergency(
              addDays(_e.today, -n), store.log(addDays(_e.today, -n)).sex))
            addDays(_e.today, -n)
      ];

  bool isEmergency(DateTime d, Sex sex) {
    final start = _e.current?.start;
    return sex.risky &&
        !d.isAfter(_e.today) &&
        daysBetween(d, _e.today) <= morningAfterDays &&
        (start == null || !d.isBefore(start)) &&
        _e.info(d).color != DayColor.green;
  }

  /// Seit so vielen Tagen ist die Periode überfällig, null = ist sie nicht.
  int? get lateDays {
    final next = _e.nextPeriod;
    return next == null || !next.isBefore(_e.today)
        ? null
        : daysBetween(next, _e.today);
  }

  /// Anzahl der eingetragenen Tage je Art.
  int sexCount(Sex s) => store.data.logs.values.where((l) => l.sex == s).length;

  /// Letzter Sex ohne sicheren Schutz im laufenden Zyklus.
  DateTime? get lastUnprotected {
    final c = _e.current;
    if (c == null) return null;
    for (var d = _e.today; !d.isBefore(c.start); d = addDays(d, -1)) {
      if (store.log(d).sex.risky) return d;
    }
    return null;
  }

  /// Angaben zur letzten Periode, für die etwas eingetragen ist.
  ({Bleeding bleeding, int pain})? get lastPeriod {
    for (final c in _e.cycles.reversed) {
      final w = worst(c);
      if (w.bleeding != Bleeding.none || w.pain > 0) return w;
    }
    return null;
  }

  /// Tage mit Sex, älteste zuerst. Je Tag gibt es nur einen Eintrag.
  late final List<DateTime> sexDays = [
    for (final e in store.data.logs.entries)
      if (e.value.sex != Sex.none) parseDay(e.key)
  ]..sort();

  int get sexThisMonth => sexDays
      .where((d) => d.year == _e.today.year && d.month == _e.today.month)
      .length;

  /// Schnitt der vollen Monate nach dem Monat des ersten Eintrags. Der erste
  /// und der laufende Monat sind unvollständig und zählen nicht.
  double? get sexPerMonth {
    if (sexDays.isEmpty) return null;
    final first = sexDays.first, now = _e.today;
    final months = (now.year - first.year) * 12 + now.month - first.month - 1;
    if (months < 1) return null;
    final from = DateTime.utc(first.year, first.month + 1);
    final to = DateTime.utc(now.year, now.month);
    final n = sexDays.where((d) => !d.isBefore(from) && d.isBefore(to)).length;
    return n / months;
  }

  /// Häufigster Wochentag (1 = Montag), ab fünf Tagen mit Sex.
  int? get sexWeekday => _topWeekday(sexDays, 5);

  /// Wochentag, an dem die Periode am öftesten beginnt, ab vier Perioden.
  int? get periodWeekday =>
      _topWeekday([for (final c in _e.cycles) c.start], 4);

  /// null bei Gleichstand.
  static int? _topWeekday(List<DateTime> days, int atLeast) {
    if (days.length < atLeast) return null;
    final n = List.filled(8, 0);
    for (final d in days) {
      n[d.weekday]++;
    }
    final best = n.reduce(max);
    return n.where((x) => x == best).length == 1 ? n.indexOf(best) : null;
  }

  /// Alle bisher eingetragenen Tage mit Periode.
  int get periodDays => [
        for (final c in _e.cycles)
          daysBetween(c.start, _e.periodEnd(c.period)) + 1
      ].fold(0, (a, b) => a + b);

  static double _mean(List<int> v) => v.reduce((a, b) => a + b) / v.length;
}
