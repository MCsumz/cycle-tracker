import 'dart:convert';
import 'dart:ui';

import 'package:cycle_tracker/doc.dart';
import 'package:cycle_tracker/engine.dart';
import 'package:cycle_tracker/insights.dart';
import 'package:cycle_tracker/l10n/app_localizations.dart';
import 'package:cycle_tracker/models.dart';
import 'package:cycle_tracker/report.dart';
import 'package:cycle_tracker/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

final today = DateTime.utc(2026, 12, 23);

/// Zyklen mit den angegebenen Längen, der laufende ist an Tag 10.
Future<Store> demo(List<int> lengths) async {
  SharedPreferences.setMockInitialValues({});
  final s = await Store.load(today: today);
  var d = addDays(today, -9);
  await s.addPeriod(d);
  for (final l in lengths.reversed) {
    d = addDays(d, -l);
    await s.addPeriod(d);
  }
  return s;
}

void main() {
  test('Ohne Daten gibt es keine Aussagen', () async {
    for (final s in [
      await demo([]),
      await Store.load(today: today).then((s) async {
        await s.deleteAll();
        return s;
      })
    ]) {
      final i = Insights(s);
      expect([
        i.spread, i.perYear, i.predictionError, i.bleedingDays, //
        i.usualBleeding, i.usualPain, i.ovulation, i.lutealDays,
        i.painMatches, i.lastUnprotected,
      ], everyElement(isNull));
    }
  });

  test('Regelmäßigkeit und Vorhersage', () async {
    expect(Insights(await demo([24, 26])).spread, isNull);
    final i = Insights(await demo([24, 24, 24, 26, 24, 21]));
    expect(i.spread, 5);
    expect(i.perYear, 15);
    // Vorhergesagt jeweils 24: daneben um 2, 0 und 3 Tage.
    expect(i.predictionError, closeTo(5 / 3, 1e-9));
    expect(Insights(await demo([24, 24, 24, 26, 24])).predictionError, isNull);
  });

  test('Blutung und Schmerzen', () async {
    final s = await demo([24, 24]);
    final p = s.data.periods;
    await s.setPeriodEnd(p[0], addDays(p[0].start, 3));
    expect(Insights(s).bleedingDays, isNull);
    await s.setPeriodEnd(p[1], addDays(p[1].start, 4));
    expect(Insights(s).bleedingDays, 4.5);
    await s.setLog(p[0].start, const DayLog(bleeding: Bleeding.heavy, pain: 1),
        wholePeriod: true);
    expect(Insights(s).usualBleeding, isNull);
    await s.setLog(addDays(p[1].start, 1),
        const DayLog(bleeding: Bleeding.heavy, pain: 3));
    await s.setLog(p[2].start, const DayLog(bleeding: Bleeding.light, pain: 1));
    expect(Insights(s).usualBleeding, Bleeding.heavy);
    expect(Insights(s).usualPain, 1);
  });

  test('Gemessener Eisprung und Eisprungschmerz', () async {
    final s = await demo([26, 27]);
    const t = [3640, 3645, 3642, 3638, 3650, 3644, 3670, 3675, 3680];
    for (final (n, shift) in [(0, 6), (1, 8)]) {
      final start = s.data.periods[n].start;
      for (var i = 0; i < t.length; i++) {
        await s.setLog(addDays(start, shift + i), DayLog(tempCenti: t[i]));
      }
    }
    final i = Insights(s);
    expect(i.ovulation, (first: 12, last: 14, count: 2));
    expect(i.lutealDays, 13.5);
    expect(i.painMatches, isNull);
    // Tag 13 (daneben um 1) und Tag 10 (daneben um 4).
    for (final (n, day) in [(0, 13), (1, 10)]) {
      final d = addDays(s.data.periods[n].start, day - 1);
      await s.setLog(
          d, DayLog(tempCenti: s.log(d).tempCenti, ovulationPain: true));
    }
    expect(Insights(s).painMatches, (close: 1, count: 2));
  });

  test('Ungeschützter Sex zählt nur im laufenden Zyklus', () async {
    final s = await demo([24]);
    final start = s.data.periods.last.start;
    await s.setLog(addDays(start, -1), const DayLog(sex: Sex.unprotected));
    await s.setLog(today, const DayLog(sex: Sex.protected));
    expect(Insights(s).lastUnprotected, isNull);
    await s.setLog(addDays(start, 2), const DayLog(sex: Sex.unprotected));
    await s.setLog(addDays(start, 5), const DayLog(sex: Sex.unprotected));
    expect(Insights(s).lastUnprotected, addDays(start, 5));
  });

  test('Fun Facts: Sex pro Monat und Wochentage', () async {
    final s = await demo([28, 28, 28]);
    expect(Insights(s).sexThisMonth, 0);
    expect(Insights(s).sexPerMonth, isNull);
    // Vier Perioden, alle am selben Wochentag (14. 12. ist ein Montag).
    expect(Insights(s).periodWeekday, DateTime.monday);
    expect(Insights(s).periodDays, 20);
    Future<void> sex(int y, int m, int d) =>
        s.setLog(DateTime.utc(y, m, d), const DayLog(sex: Sex.protected));
    // September ist angebrochen und zählt nicht, Oktober 1, November 2.
    await sex(2026, 9, 26);
    await sex(2026, 10, 3);
    await sex(2026, 11, 7);
    expect(Insights(s).sexWeekday, isNull);
    await sex(2026, 11, 8);
    await sex(2026, 12, 12);
    final i = Insights(s);
    expect(i.sexPerMonth, 1.5);
    expect(i.sexThisMonth, 1);
    expect(i.sexWeekday, DateTime.saturday);
  });

  test('Letzte Periode zählt schon ab einer', () async {
    final s = await demo([]);
    expect(Insights(s).lastPeriod, isNull);
    await s.setLog(
        s.data.periods.single.start, const DayLog(bleeding: Bleeding.heavy));
    expect(Insights(s).lastPeriod, (bleeding: Bleeding.heavy, pain: 0));
  });

  test('Pille danach: nur riskanter Sex an roten Tagen, höchstens fünf Tage',
      () async {
    final s = await demo([24]); // laufender Zyklus seit 14. 12.
    Future<void> sex(int ago, Sex v) =>
        s.setLog(addDays(today, -ago), DayLog(sex: v));
    await sex(6, Sex.unprotected);
    await sex(3, Sex.protected);
    expect(Insights(s).emergencyDays, isEmpty);
    await sex(5, Sex.withdrawal);
    await sex(0, Sex.unprotected);
    expect(Insights(s).emergencyDays, [addDays(today, -5), today]);
    expect(Insights(s).lastUnprotected, today);
    expect(
        Insights(s).isEmergency(addDays(today, 1), Sex.unprotected), isFalse);

    // An einem grünen Tag kommt der Hinweis nicht.
    final green = await demo(List.filled(12, 28));
    final day = green.engine.current!.start;
    expect(green.engine.info(day).color, DayColor.green);
    expect(
        Insights(green).isEmergency(addDays(day, 0), Sex.unprotected), isFalse);
  });

  test('Sex aus dem vorigen Zyklus löst keinen Hinweis aus', () async {
    final s = await demo([24]);
    await s.addPeriod(addDays(today, -1));
    await s.setLog(addDays(today, -2), const DayLog(sex: Sex.unprotected));
    expect(Insights(s).emergencyDays, isEmpty);
  });

  test('Rausziehen bleibt beim Speichern erhalten', () async {
    final s = await demo([]);
    await s.setLog(today, const DayLog(sex: Sex.withdrawal));
    final read = Doc.parse(s.doc.encode()).toData();
    expect(read.logs[dayKey(today)]!.sex, Sex.withdrawal);
    expect(Insights(s).sexCount(Sex.withdrawal), 1);
  });

  test('Überfällig erst nach dem erwarteten Tag', () async {
    Future<int?> late(int day) async {
      final s = await demo([24, 24, 24, 24, 24, 24]);
      await s.removePeriod(s.data.periods.last);
      await s.addPeriod(addDays(today, 1 - day));
      return Insights(s).lateDays;
    }

    // Typisch 24 Tage: Tag 25 wäre der erste Tag der nächsten Periode.
    expect([await late(24), await late(25), await late(26), await late(30)],
        [null, null, 1, 5]);
  });

  test('PDF für den Arztbesuch in allen Sprachen', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting();
    for (final s in [await demo([]), await demo(List.filled(20, 27))]) {
      for (final code in ['de', 'en', 'hu']) {
        final pdf = await cycleReport(s, lookupAppLocalizations(Locale(code)));
        expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
        expect(RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(pdf)).length,
            1);
      }
    }
  });
}
