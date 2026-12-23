import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart';

import 'engine.dart';
import 'insights.dart';
import 'l10n/app_localizations.dart';
import 'models.dart';
import 'store.dart';
import 'ui.dart' show Format;

/// Übersicht für den Arztbesuch auf einer A4-Seite: die letzten zwölf Zyklen
/// und der laufende. Sex und Notizen bleiben absichtlich draußen.
Future<Uint8List> cycleReport(Store store, AppLocalizations l) async {
  // Die eingebauten PDF-Schriften können kein ő und ű.
  Future<Font> font(String name) async =>
      Font.ttf(await rootBundle.load('assets/fonts/$name.ttf'));
  final doc = Document(
    title: l.reportTitle,
    theme: ThemeData.withFont(
      base: await font('Roboto-Regular'),
      bold: await font('Roboto-Bold'),
    ),
  );
  final e = store.engine;
  final s = e.stats;
  final i = Insights(store);
  final cycles = e.cycles.reversed.take(learnedCycles + 1).toList();
  final bleeding = i.bleedingDays;
  final ovulation = i.ovulation;
  final luteal = i.lutealDays;

  final facts = [
    if (s.count > 0)
      (
        l.reportLength,
        l.reportLengthValue(s.typical, s.shortest!, s.longest!, s.count)
      ),
    if (bleeding != null) (l.bleeding, l.bleedingAverage(l.decimal(bleeding))),
    if (ovulation != null)
      (
        l.ovulationMeasured,
        ovulation.first == ovulation.last
            ? l.ovulationSame(ovulation.first, ovulation.count)
            : l.ovulationRange(ovulation.first, ovulation.last, ovulation.count)
      ),
    if (luteal != null) (l.phaseLuteal, l.bleedingAverage(l.decimal(luteal))),
  ];

  List<String> row(Cycle c) {
    final w = i.worst(c);
    final days = c.period.length;
    return [
      l.shortDate(c.start),
      c.length == null
          ? l.running(daysBetween(c.start, e.today) + 1)
          : l.days(c.length!),
      days == null ? '–' : l.days(days),
      w.bleeding == Bleeding.none ? '–' : l.bleedingLabel(w.bleeding),
      w.pain == 0 ? '–' : l.painLabel(w.pain),
      c.shift == null ? '–' : l.reportDay(c.ovulationDay),
      [
        if (c.unusual) l.unusualCycle,
        if (c.ovulationPainDays.isNotEmpty)
          l.rowOvulationPain(c.ovulationPainDays.join(', ')),
      ].join('\n'),
    ];
  }

  final small = TextStyle(fontSize: 9, color: PdfColors.grey700);
  doc.addPage(Page(
    pageFormat: PdfPageFormat.a4,
    margin: const EdgeInsets.all(40),
    build: (_) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.reportTitle,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text(l.reportDate(l.shortDate(e.today)), style: small),
        SizedBox(height: 18),
        Text('${l.reportName}: ______________________________'),
        SizedBox(height: 18),
        for (final (title, value) in facts)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(children: [
              SizedBox(
                width: 150,
                child:
                    Text(title, style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              Expanded(child: Text(value)),
            ]),
          ),
        SizedBox(height: 12),
        TableHelper.fromTextArray(
          headers: [
            l.reportStart,
            l.reportCycle,
            l.period,
            l.reportStrength,
            l.pain,
            l.reportOvulation,
            l.reportRemark,
          ],
          data: [for (final c in cycles) row(c)],
          headerStyle: TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
          cellStyle: const TextStyle(fontSize: 9),
          headerDecoration: const BoxDecoration(color: PdfColors.grey200),
          border: TableBorder.all(color: PdfColors.grey400, width: .5),
          cellPadding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
          columnWidths: const {
            0: FlexColumnWidth(1.4),
            1: FlexColumnWidth(1.5),
            2: FlexColumnWidth(1.2),
            3: FlexColumnWidth(1.2),
            4: FlexColumnWidth(1.2),
            5: FlexColumnWidth(1.3),
            6: FlexColumnWidth(2.2),
          },
        ),
        Spacer(),
        Text(l.reportFooter, style: small),
      ],
    ),
  ));
  return doc.save();
}
