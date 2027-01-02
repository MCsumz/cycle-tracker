/// Rechenkern: bestimmt rote und grüne Tage.
///
/// Grundsatz: Im Zweifel ist ein Tag rot. Die Regeln im Einzelnen stehen in
/// docs/METHOD.md, jede davon ist in test/engine_test.dart abgedeckt.
library;

import 'dart:math';

import 'models.dart';

enum DayColor { green, red, none }

enum Phase { menstruation, follicular, fertile, ovulation, luteal }

/// Warum ein Tag seine Farbe hat. Die Texte dazu stehen in lib/l10n.
enum Reason {
  noPeriod,
  special,
  tempConfirmed,
  tempDropped,
  longerThanAll,
  calendarAfter,
  calendarBefore,
  strictNoTemps,
  waiting,
  unusual,
  tooFew,
  outside,
  variable,
  lateSign,
  earlySign,
  maybeSpotting,
  possible,
  tooFar,
  forecastVariable,
  forecastOverdue,
  forecastGreen,
}

/// Ab so vielen abgeschlossenen Zyklen gibt es grüne Tage nach Kalender.
const minCycles = 6;

/// Ab so vielen Zyklen entfällt der Sicherheitsaufschlag der Lernphase.
const learnedCycles = 12;

/// Schwanken die Zyklen stärker, weist der Kalender kein Grün mehr aus.
const maxSpread = 10;

/// Außerhalb dieser Zykluslängen gilt der Kalender nicht (wie bei Persona).
const minLength = 23;
const maxLength = 35;

class CycleStats {
  CycleStats(List<int> all, [this.usual])
      : lengths = all.where((l) => l >= 15 && l <= 60).toList(),
        excluded = all.where((l) => l < 15 || l > 60).length,
        outside = all.where((l) => l < minLength || l > maxLength).length;

  /// Angabe aus Erfahrung für den Anfang.
  final UsualLength? usual;

  /// Verwertbare Zykluslängen, älteste zuerst (höchstens die letzten 12).
  final List<int> lengths;

  /// Nicht verwertbare Abstände (vermutlich vergessener Eintrag oder
  /// Zwischenblutung).
  final int excluded;

  /// Zyklen außerhalb von [minLength] bis [maxLength] Tagen.
  final int outside;

  int get count => lengths.length;
  bool get enough => count >= minCycles;
  bool get learning => count < learnedCycles;
  int? get shortest => lengths.isEmpty ? null : lengths.reduce(min);
  int? get longest => lengths.isEmpty ? null : lengths.reduce(max);
  int get spread => lengths.isEmpty ? 0 : longest! - shortest!;

  /// Median der letzten sechs Zyklen. Fehlende füllt die eigene Angabe auf,
  /// ab sechs Zyklen zählen also nur noch die eingetragenen.
  int get typical {
    final recent = [
      ...lengths.sublist(max(0, count - minCycles)),
      if (usual != null)
        for (var i = count; i < minCycles; i++) usual!.typical,
    ]..sort();
    if (recent.isEmpty) return 28;
    final m = recent.length ~/ 2;
    return recent.length.isOdd
        ? recent[m]
        : ((recent[m - 1] + recent[m]) / 2).round();
  }

  /// Kürzeste und längste Länge, mit der gerechnet wird. In der Lernphase
  /// mindestens die Spanne 26 bis 32 Tage. Sind früher kürzere Zyklen
  /// vorgekommen, bleiben die ersten Tage so lange rot, auch wenn die sechs
  /// eingetragenen länger waren: Die Angabe macht nie einen Tag grün.
  int get calcShortest => learning
      ? min(min(shortest ?? 26, 26), usual?.shortest ?? 26)
      : shortest!;
  int get calcLongest => learning ? max(longest ?? 32, 32) : longest!;

  /// So kurze Zyklen laut Angabe, dass der Kalender am Anfang kein Grün gibt.
  bool get short => learning && (usual?.shortest ?? minLength) < minLength;
}

/// Bestätigter Temperaturanstieg nach der 3-über-6-Regel.
class TempShift {
  const TempShift(this.firstHighDay, this.confirmedDay, this.coverline);

  /// Zyklustag der ersten höheren Messung.
  final int firstHighDay;

  /// Zyklustag der Messung, mit der die Auswertung abgeschlossen ist.
  final int confirmedDay;
  final int coverline;

  /// So viele Tage nach der ersten höheren Messung zählt ein Rückfall noch.
  /// Später sinkt die Temperatur oft schon vor der nächsten Periode.
  static const watch = 9;

  /// Ob an Zyklustag [n] die Temperatur wieder gefallen und seither nicht neu
  /// gestiegen ist. Eine einzelne tiefe Messung kann ein Ausrutscher sein, aber
  /// auch der Anfang eines Rückfalls, und das weiß man erst danach.
  bool droppedOn(int n, List<Reading> readings) {
    var dropped = false;
    for (final r in readings) {
      if (r.day > n) break;
      if (r.day <= confirmedDay) continue;
      if (r.centi > coverline) {
        dropped = false;
      } else if (r.day <= firstHighDay + watch) {
        dropped = true;
      }
    }
    return dropped;
  }
}

class Reading {
  const Reading(this.day, this.centi);
  final int day;
  final int centi;
}

/// Drei aufeinanderfolgende Messungen liegen über den sechs davor, die dritte
/// mindestens 0,2 °C darüber. Ist sie das nicht, muss eine vierte mindestens
/// 0,1 °C darüber liegen (strenger als Sensiplan, weil hier die Kontrolle
/// durch den Zervixschleim fehlen kann).
TempShift? findTempShift(List<Reading> r) {
  for (var i = 6; i + 2 < r.length; i++) {
    final cover = r.sublist(i - 6, i).map((e) => e.centi).reduce(max);
    if (r[i].day - r[i - 6].day > 12) continue; // zu lückenhaft
    bool high(int k) => r[k].centi > cover && r[k].day - r[k - 1].day <= 2;
    if (!high(i) || !high(i + 1) || !high(i + 2)) continue;
    int? done;
    if (r[i + 2].centi >= cover + 20) {
      done = i + 2;
    } else if (i + 3 < r.length &&
        high(i + 3) &&
        r[i + 3].centi >= cover + 10) {
      done = i + 3;
    }
    if (done == null) continue;
    // Fällt die Temperatur danach dauerhaft zurück, war es kein Eisprung
    // (z. B. Infekt).
    var lows = 0;
    var relapsed = false;
    for (var k = done + 1; k < r.length; k++) {
      if (r[k].day > r[i].day + TempShift.watch) break;
      lows = r[k].centi <= cover ? lows + 1 : 0;
      if (lows >= 3) {
        relapsed = true;
        break;
      }
    }
    if (relapsed) continue;
    return TempShift(r[i].day, r[done].day, cover);
  }
  return null;
}

/// Ein Zyklus samt seiner Rot/Grün-Grenzen.
class Cycle {
  Cycle({
    required this.start,
    required this.length,
    required this.period,
    required this.readings,
    required this.shift,
    required this.ovulationDay,
    required this.firstRed,
    required this.greenFrom,
    required this.limit,
    required this.tempMode,
    required this.shortBefore,
    required this.earlySign,
    required this.signExtends,
    required this.ovulationPainDays,
    required this.unusual,
  });

  final DateTime start;

  /// null = laufender Zyklus.
  final int? length;
  final Period period;
  final List<Reading> readings;
  final TempShift? shift;

  /// Geschätzter, bei [shift] gemessener Eisprung (Zyklustag).
  final int ovulationDay;

  /// Erster roter Zyklustag.
  final int firstRed;

  /// Erster grüner Zyklustag nach dem Eisprung, null = noch nicht frei.
  final int? greenFrom;

  /// Letzter Zyklustag, für den der Kalender noch etwas aussagt.
  final int? limit;

  /// Es wird regelmäßig gemessen, also entscheidet die Temperatur.
  final bool tempMode;
  final bool shortBefore;
  final bool earlySign;
  final bool signExtends;

  /// Zyklustage mit Mittelschmerz.
  final List<int> ovulationPainDays;

  /// Als ungewöhnlich markiert: Grün nur nach Temperatur.
  final bool unusual;

  bool droppedOn(int n) => shift?.droppedOn(n, readings) ?? false;
}

class DayInfo {
  const DayInfo({
    required this.date,
    this.color = DayColor.none,
    this.reason = Reason.noPeriod,
    this.confirmed = false,
    this.forecast = false,
    this.cycleDay,
    this.phase,
    this.isPeriod = false,
    this.isPredictedPeriod = false,
    this.isOvulation = false,
    this.beforeOvulation = false,
  });

  final DateTime date;
  final DayColor color;
  final Reason reason;

  /// Grün, weil der Eisprung per Temperatur nachgewiesen ist.
  final bool confirmed;
  final bool forecast;
  final int? cycleDay;
  final Phase? phase;
  final bool isPeriod;
  final bool isPredictedPeriod;
  final bool isOvulation;

  /// Einer der fünf Tage vor dem (meist nur geschätzten) Eisprung. Bei kurzen
  /// Zyklen kann das noch während der Periode sein.
  final bool beforeOvulation;
  bool get isFertileWindow => beforeOvulation && color != DayColor.green;
}

class CycleEngine {
  CycleEngine(this.data, this.today) {
    final p = [...data.periods]..sort((a, b) => a.start.compareTo(b.start));
    final gaps = [
      for (var i = 1; i < p.length; i++) daysBetween(p[i - 1].start, p[i].start)
    ];
    // Nach einer langen Pause (Schwangerschaft, Hormone) wird neu gelernt.
    final recent = gaps.sublist(gaps.lastIndexWhere((g) => g > 90) + 1);
    stats = CycleStats(
        recent.sublist(max(0, recent.length - 12)), data.usualLength);
    final ended = [
      for (final x in p)
        if (x.length != null) x.length!
    ];
    periodLength = ended.isEmpty
        ? 5
        : (ended.reduce((a, b) => a + b) / ended.length).round().clamp(1, 10);
    for (var i = 0; i < p.length; i++) {
      cycles.add(_cycle(
        p[i],
        i + 1 < p.length ? gaps[i] : null,
        i > 0 ? gaps[i - 1] : null,
      ));
    }
  }

  final AppData data;
  final DateTime today;
  late final CycleStats stats;
  late final int periodLength;
  final List<Cycle> cycles = [];

  Cycle? get current => cycles.isEmpty ? null : cycles.last;

  /// Darf der Kalender allein grüne Tage ausweisen?
  bool get calendarUsable =>
      stats.enough &&
      stats.outside == 0 &&
      stats.spread <= maxSpread &&
      !data.strictMode &&
      !data.specialSituation;

  /// Erster roter Tag: kürzester Zyklus minus 21 ist der letzte grüne, nie
  /// später als Tag 7 (Standard-Days-Methode), in der Lernphase Tag 5. Waren
  /// die Zyklen laut Angabe schon kürzer als [minLength], ist es Tag 1.
  int get calendarFirstRed => stats.short
      ? 1
      : max(0, min(stats.calcShortest - 21, stats.learning ? 5 : 7)) + 1;

  /// Letzter roter Tag: längster Zyklus minus 9, nie vor Tag 19. Damit ist
  /// auch eine kurze zweite Zyklushälfte von 10 Tagen abgedeckt.
  int get calendarLastRed => max(19, stats.calcLongest - 9);

  Cycle _cycle(Period p, int? length, int? before) {
    final end = length ?? max(1, daysBetween(p.start, today) + 1);
    final readings = <Reading>[];
    final eggwhite = <int>[];
    final anyMucus = <int>[];
    final lh = <int>[];
    final pain = <int>[];
    for (var d = 1; d <= end; d++) {
      final log = data.logs[dayKey(addDays(p.start, d - 1))];
      if (log == null) continue;
      if (log.tempCenti != null && !log.disturbed) {
        readings.add(Reading(d, log.tempCenti!));
      }
      if (log.mucus == Mucus.eggwhite) eggwhite.add(d);
      if (log.mucus == Mucus.creamy || log.mucus == Mucus.eggwhite) {
        anyMucus.add(d);
      }
      if (log.lh == LhTest.positive) lh.add(d);
      if (log.ovulationPain) pain.add(d);
    }
    final shift = findTempShift(readings);
    final last = addDays(p.start, end - 1);
    final unusual =
        data.unusualDays.any((d) => !d.isBefore(p.start) && !d.isAfter(last));
    final byCalendar = calendarUsable && !unusual;

    // Beginn der roten Tage.
    final shortBefore = before != null && before < 21;
    var firstRed = byCalendar && !shortBefore ? calendarFirstRed : 1;
    var earlySign = false;
    for (final d in [...anyMucus, ...lh, ...pain]) {
      if (d < firstRed) {
        firstRed = d;
        earlySign = true;
      }
    }

    // Ende der roten Tage. Dehnbarer Schleim, ein positiver LH-Test oder
    // Mittelschmerz schieben es auf frühestens vier Tage danach. Mittelschmerz
    // kann vor, bei oder nach dem Eisprung auftreten und beweist ihn nicht.
    final signs = [...eggwhite, ...lh, ...pain];
    final tempMode = readings.length >= 6;
    int? greenFrom;
    var signExtends = false;
    if (data.specialSituation) {
      greenFrom = null;
    } else if (shift != null) {
      final base = shift.confirmedDay + 1;
      greenFrom = [
        base,
        for (final d in signs)
          if (d <= shift.confirmedDay) d + 4,
      ].reduce(max);
      signExtends = greenFrom > base;
    } else if (!tempMode && byCalendar) {
      final base = calendarLastRed + 1;
      greenFrom = [base, for (final d in signs) d + 4].reduce(max);
      signExtends = greenFrom > base;
    }

    final int ovulation;
    if (shift != null) {
      ovulation = max(1, shift.firstHighDay - 1);
    } else if (lh.isNotEmpty) {
      ovulation = lh.first + 1;
    } else if (pain.isNotEmpty) {
      ovulation = pain.last;
    } else {
      ovulation = max(1, (length ?? stats.typical) - 14);
    }

    return Cycle(
      start: p.start,
      length: length,
      period: p,
      readings: readings,
      shift: shift,
      ovulationDay: ovulation,
      firstRed: firstRed,
      greenFrom: greenFrom,
      limit: calendarUsable ? stats.calcLongest : null,
      tempMode: tempMode,
      shortBefore: shortBefore,
      earlySign: earlySign,
      signExtends: signExtends,
      ovulationPainDays: pain,
      unusual: unusual,
    );
  }

  /// Letzter angezeigter Blutungstag.
  DateTime periodEnd(Period p) {
    if (p.end != null) return p.end!;
    final guess = addDays(p.start, periodLength - 1);
    return guess.isAfter(today) && !p.start.isAfter(today) ? today : guess;
  }

  /// Voraussichtlicher Beginn der nächsten Periode.
  DateTime? get nextPeriod {
    final c = current;
    if (c == null) return null;
    final measured = c.shift != null;
    return addDays(c.start, measured ? c.ovulationDay + 14 : stats.typical);
  }

  /// Tage über dem längsten bekannten Zyklus ohne neue Periode.
  bool get overdue {
    final c = current;
    if (c == null || c.shift != null) return false;
    return daysBetween(c.start, today) + 1 > stats.calcLongest;
  }

  /// Hochlage länger als 18 Tage: Schwangerschaftstest sinnvoll.
  bool get longHighPhase {
    final c = current;
    if (c?.shift == null) return false;
    return daysBetween(c!.start, today) + 1 - c.shift!.firstHighDay >= 18;
  }

  Cycle? cycleFor(DateTime d) {
    for (final c in cycles.reversed) {
      if (!d.isBefore(c.start)) return c;
    }
    return null;
  }

  DayInfo info(DateTime date) {
    final c = cycleFor(date);
    if (c == null) return DayInfo(date: date);
    final n = daysBetween(c.start, date) + 1;
    if (date.isAfter(today)) return _forecast(date, c, n);
    final (color, reason) = _color(c, n);
    final bleeding = !date.isAfter(periodEnd(c.period));
    return DayInfo(
      date: date,
      color: color,
      reason: reason,
      confirmed: color == DayColor.green &&
          c.shift != null &&
          c.greenFrom != null &&
          n >= c.greenFrom!,
      cycleDay: n,
      phase: _phase(n, c.ovulationDay, bleeding),
      isPeriod: bleeding,
      isOvulation: n == c.ovulationDay,
      beforeOvulation: _before(n, c.ovulationDay),
    );
  }

  (DayColor, Reason) _color(Cycle c, int n) {
    if (data.specialSituation) {
      return (DayColor.red, Reason.special);
    }
    final from = c.greenFrom;
    if (from != null && n >= from) {
      if (c.shift != null) {
        return c.droppedOn(n)
            ? (DayColor.red, Reason.tempDropped)
            : (DayColor.green, Reason.tempConfirmed);
      }
      if (n > c.limit!) {
        return (DayColor.red, Reason.longerThanAll);
      }
      return (DayColor.green, Reason.calendarAfter);
    }
    if (n < c.firstRed) {
      return (DayColor.green, Reason.calendarBefore);
    }
    if (data.strictMode && c.shift == null) {
      return (
        DayColor.red,
        c.tempMode ? Reason.waiting : Reason.strictNoTemps,
      );
    }
    if (c.unusual && c.shift == null) return (DayColor.red, Reason.unusual);
    if (!stats.enough && !c.tempMode) {
      return (DayColor.red, Reason.tooFew);
    }
    if (stats.outside > 0 && !c.tempMode) {
      return (DayColor.red, Reason.outside);
    }
    if (stats.spread > maxSpread && !c.tempMode) {
      return (
        DayColor.red,
        Reason.variable,
      );
    }
    if (c.tempMode && c.shift == null && n > calendarLastRed) {
      return (DayColor.red, Reason.waiting);
    }
    if (c.signExtends && n > calendarLastRed) {
      return (DayColor.red, Reason.lateSign);
    }
    if (c.earlySign && n < calendarFirstRed) {
      return (DayColor.red, Reason.earlySign);
    }
    if (c.shortBefore && n < calendarFirstRed) {
      return (DayColor.red, Reason.maybeSpotting);
    }
    return (DayColor.red, Reason.possible);
  }

  DayInfo _forecast(DateTime date, Cycle c, int n) {
    final typical = stats.typical;
    var next = nextPeriod!;
    if (!next.isAfter(today)) next = addDays(today, 1);
    final second = addDays(next, typical);

    // Phase und Symbole nach dem wahrscheinlichsten Verlauf.
    final inNext = !date.isBefore(next);
    final base = !inNext
        ? c.start
        : date.isBefore(second)
            ? next
            : second;
    final day = daysBetween(base, date) + 1;
    final ovulation = inNext ? max(1, typical - 14) : c.ovulationDay;
    final known = daysBetween(c.start, date) < 2 * typical + 35;
    final predicted = inNext && day <= periodLength;
    final running = !inNext && c.period.end == null && day <= periodLength;

    var (color, reason) = _forecastColor(date, c, n);
    // Ist der Anstieg gerade fraglich, dann auch alles, was auf ihm aufbaut.
    if (color == DayColor.green && c.droppedOn(n)) {
      (color, reason) = (DayColor.red, Reason.tempDropped);
    }
    return DayInfo(
      date: date,
      color: color,
      reason: reason,
      forecast: true,
      cycleDay: known ? day : null,
      phase: known ? _phase(day, ovulation, predicted || running) : null,
      isPredictedPeriod: known && (predicted || running),
      isOvulation: known && day == ovulation,
      beforeOvulation: known && _before(day, ovulation),
    );
  }

  /// Ein künftiger Tag ist nur grün, wenn er es für jeden denkbaren Beginn
  /// der nächsten Perioden wäre.
  (DayColor, Reason) _forecastColor(DateTime date, Cycle c, int n) {
    const none = (DayColor.none, Reason.tooFar);
    const variable = (DayColor.red, Reason.forecastVariable);
    if (!calendarUsable || (c.unusual && c.shift == null)) {
      final (color, reason) = _color(c, n);
      if (n <= 35) {
        final maybeNext = n - 1 >= c.ovulationDay + 9;
        return color == DayColor.green && maybeNext
            ? variable
            : (color, reason);
      }
      return n <= 70 ? (DayColor.red, _color(c, 1).$2) : none;
    }
    if (overdue) {
      return daysBetween(today, date) <= 14
          ? (DayColor.red, Reason.forecastOverdue)
          : none;
    }
    final lo = stats.calcShortest;
    final hi = stats.calcLongest;
    final measured = c.shift != null;
    // Frühester und spätester Beginn der nächsten Periode (Tage nach Start).
    final lo1 = measured ? c.ovulationDay + 9 : lo;
    final hi1 = measured ? c.ovulationDay + 17 : hi;
    final offset = n - 1;
    if (offset < lo1) return _color(c, n);
    bool redIn(int a, int b) =>
        offset >= a + calendarFirstRed - 1 && offset <= b + calendarLastRed - 1;
    if (redIn(lo1, hi1) || redIn(lo1 + lo, hi1 + hi)) return variable;
    if (offset < lo1 + calendarFirstRed - 1) {
      // Entweder noch dieser Zyklus oder schon die ersten Tage des nächsten.
      return c.greenFrom != null && n >= c.greenFrom!
          ? (DayColor.green, Reason.forecastGreen)
          : _color(c, n);
    }
    if (offset > hi1 + hi + calendarLastRed - 1) return none;
    return (DayColor.green, Reason.forecastGreen);
  }

  static bool _before(int n, int ovulation) =>
      n < ovulation && n >= ovulation - 5;

  Phase _phase(int n, int ovulation, bool bleeding) {
    if (bleeding) return Phase.menstruation;
    if (n == ovulation) return Phase.ovulation;
    if (n > ovulation) return Phase.luteal;
    if (_before(n, ovulation)) return Phase.fertile;
    return Phase.follicular;
  }
}
