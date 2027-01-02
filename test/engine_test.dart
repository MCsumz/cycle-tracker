import 'dart:math';

import 'package:cycle_tracker/engine.dart';
import 'package:cycle_tracker/models.dart';
import 'package:cycle_tracker/reminders.dart';
import 'package:flutter_test/flutter_test.dart';

final base = DateTime.utc(2026, 1, 1);

/// Perioden mit den angegebenen Zykluslängen, die letzte läuft noch.
AppData history(List<int> lengths) {
  var d = base;
  final periods = [Period(d, addDays(d, 4))];
  for (final l in lengths) {
    d = addDays(d, l);
    periods.add(Period(d, addDays(d, 4)));
  }
  return AppData(periods: periods, strictMode: false);
}

final year = List.filled(12, 28);
List<int> twice(List<int> l) => [...l, ...l];

DateTime day(AppData a, int cycleDay) =>
    addDays(a.periods.last.start, cycleDay - 1);

CycleEngine at(AppData a, int cycleDay) => CycleEngine(a, day(a, cycleDay));

String colors(AppData a, int today, int from, int to) {
  final e = at(a, today);
  return [
    for (var n = from; n <= to; n++)
      switch (e.info(day(a, n)).color) {
        DayColor.green => 'G',
        DayColor.red => 'R',
        DayColor.none => '-',
      }
  ].join();
}

void log(AppData a, int cycleDay, DayLog l) =>
    a.logs[dayKey(day(a, cycleDay))] = l;

void temps(AppData a, int firstDay, List<int> centi) {
  for (var i = 0; i < centi.length; i++) {
    log(a, firstDay + i, DayLog(tempCenti: centi[i]));
  }
}

const low = [3640, 3645, 3642, 3638, 3650, 3644, 3641, 3647, 3643];

void main() {
  group('Übliche Zykluslänge', () {
    AppData usual(List<int> h, int s, int t, int l) {
      final a = history(h);
      return AppData(periods: a.periods, usualLength: UsualLength(s, t, l));
    }

    test('Schätzung rechnet damit, bis sechs Zyklen eingetragen sind', () {
      // Beginn 2. 12., meist 23 Tage: Eisprung 10. 12., Periode 25. 12.
      final a = AppData(
          periods: [Period(DateTime.utc(2026, 12, 2))],
          usualLength: const UsualLength(22, 23, 27));
      final e = CycleEngine(a, DateTime.utc(2026, 12, 23));
      expect(e.nextPeriod, DateTime.utc(2026, 12, 25));
      bool gold(int d) => e.info(DateTime.utc(2026, 12, d)).isFertileWindow;
      expect([
        for (var d = 1; d <= 24; d++)
          if (gold(d)) d
      ], [
        5,
        6,
        7,
        8,
        9
      ]);
      expect(e.info(DateTime.utc(2026, 12, 10)).isOvulation, isTrue);
      // Der 5. ist noch Periode und trotzdem fruchtbar.
      expect(e.info(DateTime.utc(2026, 12, 5)).isPeriod, isTrue);

      // Eigene Zyklen lösen die Angabe nach und nach ab, ab sechs ganz.
      expect([
        for (var n = 0; n <= 7; n++)
          at(usual(List.filled(n, 30), 22, 23, 27), 1).stats.typical
      ], [
        23,
        23,
        23,
        27,
        30,
        30,
        30,
        30
      ]);
      expect(at(usual([31, 25, 31, 25, 25, 26], 21, 40, 45), 1).stats.typical,
          at(history([31, 25, 31, 25, 25, 26]), 1).stats.typical);
    });

    test('kurze Zyklen: am Anfang kein Grün nach Kalender', () {
      final h = List.filled(6, 25);
      expect(colors(history(h), 20, 1, 5), contains('G'));
      expect(colors(usual(h, 22, 23, 27), 20, 1, 20), 'R' * 20);
      expect(at(usual(h, 22, 23, 27), 1).stats.short, isTrue);
      // Nach zwölf Zyklen zählen nur noch die eigenen Daten.
      expect(colors(usual(year, 22, 23, 27), 28, 1, 28),
          colors(history(year), 28, 1, 28));
    });

    test('macht nie einen Tag grün, der es sonst nicht wäre', () {
      final rnd = Random(3);
      for (var i = 0; i < 400; i++) {
        final h = List.generate(rnd.nextInt(14), (_) => 22 + rnd.nextInt(14));
        final v = List.generate(3, (_) => 15 + rnd.nextInt(46))..sort();
        final a = history(h), b = usual(h, v[0], v[1], v[2]);
        if (rnd.nextBool()) {
          for (final x in [a, b]) {
            temps(x, 8, [...low, 3670, 3675, 3680]);
          }
        }
        final now = 1 + rnd.nextInt(45);
        final x = colors(a, now, 1, 90), y = colors(b, now, 1, 90);
        for (var n = 0; n < 90; n++) {
          if (y[n] == 'G') {
            expect(x[n], 'G', reason: '$h $v heute $now Tag ${n + 1}');
          }
        }
      }
    });
  });

  group('Ungewöhnlicher Zyklus', () {
    test('Kalender gibt kein Grün, auch nicht in der Vorschau', () {
      final a = history(year);
      expect(colors(a, 28, 1, 28), contains('G'));
      a.unusualDays.add(day(a, 12));
      for (final now in [12, 20, 28, 40]) {
        expect(colors(a, now, 1, 60), 'R' * 60, reason: 'Tag $now');
      }
      expect(at(a, 25).info(day(a, 25)).reason, Reason.unusual);
    });

    test('Temperatur macht weiter grün', () {
      final a = history(year)..unusualDays.add(base);
      a.unusualDays.add(day(a, 3));
      temps(a, 8, [...low, 3670, 3675, 3680]);
      final e = at(a, 20);
      expect(e.info(day(a, 19)).color, DayColor.red);
      expect(e.info(day(a, 20)).confirmed, isTrue);
      expect(e.info(day(a, 2)).color, DayColor.red);
    });

    test('gilt nur für diesen Zyklus', () {
      final a = history(year);
      final normal = colors(a, 28, 1, 28);
      a.unusualDays.add(addDays(a.periods.last.start, -1));
      expect(colors(a, 28, 1, 28), normal);
      expect(at(a, 28).cycles.where((c) => c.unusual), hasLength(1));
    });
  });

  test('Erinnerungen: nur offene Termine, Messung schon eingetragen', () {
    final a = history(year);
    temps(a, 10, [3640]);
    final e = at(a, 10);
    final d = day(a, 10);
    final now = DateTime(d.year, d.month, d.day, 5);
    final plan =
        planReminders(e, now, period: false, temperatureMinutes: 6 * 60 + 30);
    expect(plan, hasLength(29));
    expect(plan.first.at, DateTime(d.year, d.month, d.day + 1, 6, 30));
    // Am zweiten Tag nach dem Termin bleibt die Erinnerung an Tag 5.
    final n = e.nextPeriod!;
    final late = DateTime(n.year, n.month, n.day + 2, 20);
    expect(
        planReminders(CycleEngine(a, addDays(n, 2)), late,
                period: true, temperatureMinutes: null)
            .map((r) => r.at),
        [DateTime(n.year, n.month, n.day + 5, 19)]);
    expect(
        planReminders(CycleEngine(AppData(), n), now,
            period: true, temperatureMinutes: null),
        isEmpty);
  });

  group('Kalender', () {
    test('ohne genug Zyklen ist jeder Tag rot', () {
      for (final h in [
        <int>[],
        [28],
        [28, 29]
      ]) {
        expect(colors(history(h), 35, 1, 35), 'R' * 35);
        expect(colors(history(h), 1, 1, 60).contains('G'), isFalse);
      }
    });

    test('Lernphase rechnet mit mindestens 26 bis 32 Tagen', () {
      final a = history(List.filled(6, 28));
      // 1-5 grün, 6-23 rot, 24-32 grün, danach überfällig.
      expect(colors(a, 34, 1, 34), '${'G' * 5}${'R' * 18}${'G' * 9}${'R' * 2}');
    });

    test('nach zwölf Zyklen zählen die eigenen Längen', () {
      final a = history(twice([28, 27, 29, 28, 30, 28]));
      // kürzester 27 -> grün bis 6; längster 30 -> rot bis 21.
      expect(colors(a, 32, 1, 32), '${'G' * 6}${'R' * 15}${'G' * 9}${'R' * 2}');
    });

    test('nie großzügiger als die Standard-Days-Methode (8 bis 19 rot)', () {
      for (var s = 20; s <= 40; s++) {
        for (var l = s; l <= 45; l++) {
          final e = at(history(twice([s, l, s, l, s, l])), 1);
          expect(e.calendarFirstRed, lessThanOrEqualTo(8));
          expect(e.calendarLastRed, greaterThanOrEqualTo(19));
        }
      }
    });

    test('das echte fruchtbare Fenster ist für jede bekannte Länge rot', () {
      // Eisprung 10 bis 15 Tage vor der nächsten Periode, Spermien 5 Tage.
      for (var s = 21; s <= 38; s++) {
        for (var l = s; l <= 42; l++) {
          final e = at(history(twice([s, l, s, l, s, l])), 1);
          for (final len in [s, l]) {
            for (var luteal = 10; luteal <= 15; luteal++) {
              final ov = len - luteal;
              expect(e.calendarLastRed, greaterThanOrEqualTo(ov + 1));
              expect(e.calendarFirstRed,
                  lessThanOrEqualTo(ov - 5 < 1 ? 1 : ov - 5));
            }
          }
        }
      }
    });

    test('sehr kurze Zyklen haben am Anfang keine grünen Tage', () {
      expect(colors(history([20, ...year.skip(1)]), 1, 1, 1), 'R');
    });

    test('Blutung nach weniger als 21 Tagen macht den Anfang rot', () {
      expect(colors(history([...year, 20]), 5, 1, 5), 'R' * 5);
    });

    test('besondere Situation: alles rot', () {
      final a = history(year)..specialSituation = true;
      temps(a, 6, [...low, 3670, 3672, 3675]);
      expect(colors(a, 28, 1, 28), 'R' * 28);
    });

    test('nach langer Pause beginnt das Lernen neu', () {
      final e = at(history([...year, 300, 28]), 1);
      expect(e.stats.count, 1);
      expect(e.calendarUsable, isFalse);
    });

    test('ein Zyklus außerhalb von 23 bis 35 Tagen sperrt den Kalender', () {
      for (final odd in [22, 36, 70]) {
        final a = history([odd, ...year.skip(1)]);
        expect(at(a, 1).calendarUsable, isFalse, reason: '$odd');
        expect(colors(a, 28, 1, 60).contains('G'), isFalse, reason: '$odd');
        expect(at(a, 28).info(day(a, 28)).reason, Reason.outside);
      }
      for (final ok in [23, 35]) {
        expect(
            at(history(twice([ok, 28, 29, 30, 28, 29])), 1).stats.outside, 0);
      }
    });
  });

  group('Strenger Modus', () {
    test('ist am Anfang aus', () {
      expect(AppData().strictMode, isFalse);
    });

    test('kein Grün vom Kalender, auch nicht in der Prognose', () {
      final a = history(year)..strictMode = true;
      expect(colors(a, 1, 1, 70), 'R' * 70);
      expect(colors(a, 28, 1, 70), 'R' * 70);
      expect(at(a, 28).info(day(a, 28)).reason, Reason.strictNoTemps);
    });

    test('Grün nur ab bestätigtem Anstieg bis zur nächsten Periode', () {
      final a = history(year)..strictMode = true;
      temps(a, 6, [...low, 3670, 3672, 3675]);
      expect(colors(a, 28, 1, 28), '${'R' * 17}${'G' * 11}');
      expect(at(a, 16).info(day(a, 16)).reason, Reason.waiting);
      // Die nächste Periode kann ab Tag 24 kommen, danach beginnt wieder Rot.
      expect(colors(a, 18, 18, 60), '${'G' * 6}${'R' * 37}');
    });

    test('ist nie großzügiger als der normale Modus', () {
      for (final h in [
        year,
        twice([26, 30, 28, 27, 29, 28])
      ]) {
        for (final withTemps in [false, true]) {
          final a = history(h);
          if (withTemps) temps(a, 6, [...low, 3670, 3672, 3675]);
          for (var t = 1; t <= 30; t++) {
            a.strictMode = false;
            final loose = colors(a, t, 1, 80);
            a.strictMode = true;
            final strict = colors(a, t, 1, 80);
            for (var i = 0; i < 80; i++) {
              if (strict[i] == 'G') expect(loose[i], 'G', reason: '$t/$i');
            }
          }
        }
      }
    });
  });

  test('stark schwankende Zyklen sperren den Kalender', () {
    final a = history(twice([24, 35, 28, 29, 27, 30]));
    expect(colors(a, 35, 1, 35), 'R' * 35);
  });

  group('Körperzeichen', () {
    test('Schleim beendet die grünen Tage am Anfang', () {
      final a = history(year);
      log(a, 5, const DayLog(mucus: Mucus.creamy));
      expect(colors(a, 7, 1, 7), 'GGGGRRR');
    });

    test('später LH-Test verschiebt das Ende, früher verkürzt es nicht', () {
      final a = history(year);
      log(a, 20, const DayLog(lh: LhTest.positive));
      expect(colors(a, 26, 19, 26), 'RRRRRGGG');
      final b = history(year);
      log(b, 11, const DayLog(lh: LhTest.positive));
      expect(colors(b, 21, 14, 21), 'RRRRRRGG');
    });
  });

  test('fruchtbarste Tage: die fünf vor dem Eisprung, nie auf Grün', () {
    final e = at(history([]), 20);
    final a = history([]);
    expect([
      for (var n = 1; n <= 28; n++)
        if (e.info(day(a, n)).isFertileWindow) n
    ], [
      9,
      10,
      11,
      12,
      13
    ]);
    for (final h in [
      year,
      twice([24, 23, 26, 25, 24, 26])
    ]) {
      for (var n = 1; n <= 60; n++) {
        final i = at(history(h), 1).info(day(history(h), n));
        if (i.color == DayColor.green) expect(i.isFertileWindow, isFalse);
      }
    }
  });

  group('Eisprungschmerz', () {
    test('beendet frühes Grün und schiebt spätes Grün hinaus', () {
      final a = history(year);
      log(a, 5, const DayLog(ovulationPain: true));
      expect(colors(a, 7, 1, 7), 'GGGGRRR');
      final b = history(year);
      log(b, 20, const DayLog(ovulationPain: true));
      expect(colors(b, 26, 19, 26), 'RRRRRGGG');
    });

    test('macht nie einen Tag grün', () {
      for (final h in [<int>[], year]) {
        for (var p = 1; p <= 28; p++) {
          final plain = history(h), pain = history(h);
          log(pain, p, const DayLog(ovulationPain: true));
          for (var t = p; t <= 28; t++) {
            final before = colors(plain, t, 1, 70);
            final after = colors(pain, t, 1, 70);
            for (var i = 0; i < 70; i++) {
              if (after[i] == 'G') {
                expect(before[i], 'G', reason: 'Schmerz $p, heute $t, Tag $i');
              }
            }
          }
        }
      }
    });

    test('schätzt den Eisprung, die Temperatur hat Vorrang', () {
      final a = history(year);
      log(a, 17, const DayLog(ovulationPain: true));
      expect(at(a, 18).current!.ovulationDay, 17);
      final b = history([]);
      temps(b, 6, [...low, 3670, 3672, 3675]);
      log(b, 13, const DayLog(tempCenti: 3647, ovulationPain: true));
      expect(at(b, 18).current!.ovulationDay, 14);
      expect(colors(b, 18, 17, 18), 'RG');
    });
  });

  group('Temperatur', () {
    test('bestätigter Anstieg gibt ab dem Folgetag frei, auch ohne Verlauf',
        () {
      final a = history([]);
      temps(a, 6, [...low, 3670, 3672, 3675]); // Anstieg an Tag 15 bis 17
      expect(colors(a, 28, 14, 28), 'RRRR${'G' * 11}');
      final e = at(a, 28);
      expect(e.current!.ovulationDay, 14);
      expect(e.info(day(a, 18)).confirmed, isTrue);
    });

    test('dritte Messung unter 0,2 Grad braucht eine vierte', () {
      final a = history([]);
      temps(a, 6, [...low, 3660, 3662, 3665]);
      expect(at(a, 17).current!.shift, isNull);
      log(a, 18, const DayLog(tempCenti: 3664));
      expect(at(a, 18).current!.shift!.confirmedDay, 18);
    });

    test('gestörte Messungen zählen nicht', () {
      final a = history([]);
      temps(a, 6, [...low, 3670, 3672]);
      log(a, 17, const DayLog(tempCenti: 3690, disturbed: true));
      expect(at(a, 17).current!.shift, isNull);
    });

    test('Fieber mit Rückfall gilt nicht als Eisprung', () {
      final a = history([]);
      temps(a, 1, [...low, 3720, 3750, 3760, 3645, 3643, 3641]);
      expect(at(a, 15).current!.shift, isNull);
    });

    test('fällt die Temperatur wieder, ist es rot, bis sie neu steigt', () {
      AppData rise(List<int> after) {
        final a = history([]);
        temps(a, 6, [...low, 3670, 3672, 3675, ...after]); // frei ab Tag 18
        return a;
      }

      // Ein Ausrutscher kostet nur die Tage bis zur nächsten hohen Messung.
      expect(colors(rise([3670, 3645, 3671]), 20, 17, 20), 'RGRG');
      expect(at(rise([3670, 3645]), 19).info(day(history([]), 19)).reason,
          Reason.tempDropped);
      // Ohne neue Messung bleibt es rot, auch in der Prognose.
      expect(colors(rise([3670, 3645]), 22, 18, 30), 'G${'R' * 12}');
      expect(at(rise([3670, 3645]), 22).info(day(history([]), 22)).confirmed,
          isFalse);
      // Zwei tiefe nacheinander, dann wieder hoch.
      expect(colors(rise([3645, 3645, 3671]), 21, 17, 21), 'RRRGG');
      // Drei heben den Anstieg auf wie bisher.
      final a = rise([3645, 3645, 3645]);
      expect(at(a, 20).current!.shift, isNull);
      // Gestört zählt weder als Rückfall noch als neuer Anstieg.
      final b = rise([3670]);
      log(b, 19, const DayLog(tempCenti: 3640, disturbed: true));
      expect(colors(b, 20, 18, 20), 'GGG');
      final c = rise([3670, 3645]);
      log(c, 20, const DayLog(tempCenti: 3680, disturbed: true));
      expect(colors(c, 20, 18, 20), 'GRR');
      // Kurz vor der Periode sinkt sie ohnehin.
      final d = rise([for (var i = 18; i <= 24; i++) 3670, 3645, 3645]);
      expect(colors(d, 26, 18, 26), 'G' * 9);
    });

    test('ein Rückfall macht auch mit Verlauf keinen künftigen Tag grün', () {
      final a = history(year);
      temps(a, 6, [...low, 3670, 3672, 3675, 3670]);
      expect(colors(a, 18, 19, 60), contains('G'));
      log(a, 19, const DayLog(tempCenti: 3645));
      expect(colors(a, 19, 19, 110), isNot(contains('G')));
    });

    test('wer misst, bekommt ohne Anstieg kein Grün vom Kalender', () {
      final a = history(year);
      temps(a, 8, low);
      expect(colors(a, 26, 20, 26), 'R' * 7);
    });

    test('Schleimhöhepunkt nahe am Anstieg verschiebt die Freigabe', () {
      final a = history([]);
      temps(a, 6, [...low, 3670, 3672, 3675]);
      log(a, 16, const DayLog(tempCenti: 3672, mucus: Mucus.eggwhite));
      expect(colors(a, 21, 17, 21), 'RRRGG');
    });
  });

  group('Prognose', () {
    test('künftiges Grün gilt für jeden möglichen Periodenbeginn', () {
      for (final h in [
        List.filled(6, 28),
        [26, 31, 28, 29, 27, 30],
        year,
        twice([25, 34, 28, 29, 27, 30]),
      ]) {
        final a = history(h);
        for (final today in [1, 10, 22, 27]) {
          final e = at(a, today);
          final lo = e.stats.calcShortest, hi = e.stats.calcLongest;
          for (var n = today + 1; n <= 110; n++) {
            if (e.info(day(a, n)).color != DayColor.green) continue;
            for (var x = lo; x <= hi; x++) {
              for (var y = lo; y <= hi; y++) {
                // Zyklustag, wenn die nächsten Zyklen x und y Tage dauern.
                final c = n <= x
                    ? n
                    : n <= x + y
                        ? n - x
                        : n - x - y;
                expect(c < e.calendarFirstRed || c > e.calendarLastRed, isTrue,
                    reason: '$h heute $today, Tag $n, Längen $x/$y');
              }
            }
          }
        }
      }
    });

    test('nach kurzer Zukunft gibt es keine Aussage mehr', () {
      final a = history(year);
      expect(at(a, 1).info(day(a, 120)).color, DayColor.none);
    });

    test('nächste Periode und Eisprung', () {
      final a = history(year);
      final e = at(a, 3);
      expect(e.nextPeriod, day(a, 29));
      expect(e.info(day(a, 14)).isOvulation, isTrue);
      expect(e.info(day(a, 29)).isPredictedPeriod, isTrue);
      expect(e.info(day(a, 42)).isOvulation, isTrue);
    });

    test('überfällig: nichts Grünes in der Zukunft', () {
      final a = history(year);
      expect(at(a, 33).overdue, isTrue);
      expect(colors(a, 33, 33, 60).contains('G'), isFalse);
    });

    test('ohne Einträge keine Aussage', () {
      final e = CycleEngine(AppData(), base);
      expect(e.info(base).color, DayColor.none);
      expect(e.nextPeriod, isNull);
    });
  });

  test('Sommerzeit verschiebt keine Tage', () {
    expect(
        daysBetween(dayOf(DateTime(2026, 3, 28)), dayOf(DateTime(2026, 3, 30))),
        2);
    expect(addDays(DateTime.utc(2026, 10, 24), 2), DateTime.utc(2026, 10, 26));
  });
}
