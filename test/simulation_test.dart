import 'dart:math';

import 'package:cycle_tracker/engine.dart';
import 'package:cycle_tracker/models.dart';
import 'package:flutter_test/flutter_test.dart';

/// Simuliert Frauen mit unterschiedlich regelmäßigen Zyklen und zählt, wie
/// viele der grünen Tage in Wahrheit im fruchtbaren Fenster (Eisprung und die
/// 5 Tage davor) liegen. Die Farbe wird jeden Tag nur mit den Daten bestimmt,
/// die an diesem Tag bekannt sind. In 5 % der Zyklen verspätet sich der
/// Eisprung um 4 bis 12 Tage (Stress, Krankheit, Reise).
({
  int green,
  int wrong,
  int days,
  int wrongCycles,
  int cycles,
  int early,
  int falseShift
}) simulate(
    {required bool temps,
    required double sd,
    bool strict = false,
    int women = 150}) {
  final rnd = Random(7);
  double gauss() =>
      sqrt(-2 * log(1 - rnd.nextDouble())) * cos(2 * pi * rnd.nextDouble());
  var green = 0,
      wrong = 0,
      days = 0,
      wrongCycles = 0,
      cycles = 0,
      early = 0,
      falseShift = 0;
  for (var w = 0; w < women; w++) {
    final meanOv = 14.5 + gauss() * 1.8;
    final meanLuteal = 13 + gauss();
    final a = AppData(strictMode: strict);
    var start = DateTime.utc(2024, 1, 1);
    for (var c = 0; c < 24; c++) {
      final late = rnd.nextDouble() < .05 ? 4 + rnd.nextInt(9) : 0;
      final ov = max(8, (meanOv + gauss() * sd).round()) + late;
      final luteal = (meanLuteal + gauss()).round().clamp(9, 16);
      a.periods.add(Period(start, addDays(start, 4)));
      var bad = false;
      for (var n = 1; n <= ov + luteal; n++) {
        final d = addDays(start, n - 1);
        if (temps && n >= 5 && rnd.nextDouble() > .1) {
          final t = 3645 + (n > ov ? 32 : 0) + gauss() * 6;
          a.logs[dayKey(d)] = DayLog(tempCenti: t.round());
        }
        if (c < 6) continue;
        days++;
        final info = CycleEngine(a, d).info(d);
        if (info.color != DayColor.green) continue;
        green++;
        if (n >= ov - 5 && n <= ov) {
          wrong++;
          if (n <= 7) early++;
          if (info.confirmed) falseShift++;
          bad = true;
        }
      }
      if (c >= 6) {
        cycles++;
        if (bad) wrongCycles++;
      }
      start = addDays(start, ov + luteal);
    }
  }
  return (
    green: green,
    wrong: wrong,
    days: days,
    wrongCycles: wrongCycles,
    cycles: cycles,
    early: early,
    falseShift: falseShift
  );
}

void main() {
  test('Simulation: grüne Tage im echten fruchtbaren Fenster', () {
    for (final sd in [1.0, 2.0, 3.0]) {
      for (final (t, strict) in [(false, false), (true, false), (true, true)]) {
        final r = simulate(temps: t, sd: sd, strict: strict);
        // ignore: avoid_print
        print('Streuung $sd, Temperatur $t, streng $strict: '
            'grün ${(100 * r.green / r.days).toStringAsFixed(0)} % der Tage, '
            'falsch grün ${(100 * r.wrong / r.green).toStringAsFixed(2)} % der grünen Tage, '
            'betroffene Zyklen ${(100 * r.wrongCycles / r.cycles).toStringAsFixed(1)} % '
            '(Tage: ${r.early} am Zyklusanfang, ${r.falseShift} falscher Temperaturanstieg, ${r.wrong - r.early - r.falseShift} Kalenderende)');
        expect(r.wrong / r.green, lessThan(.05));
      }
    }
  });
}
