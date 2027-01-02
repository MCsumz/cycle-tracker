import 'dart:math';

import 'package:flutter/material.dart';

import '../engine.dart';
import '../insights.dart';
import '../models.dart';
import '../report.dart';
import '../save_file.dart';
import '../store.dart';
import '../sync/home_sync.dart';
import '../ui.dart';
import '../widgets/motion.dart';
import 'day_sheet.dart';
import 'sync_screen.dart';

class CyclesScreen extends StatelessWidget {
  const CyclesScreen({super.key, required this.store, required this.sync});
  final Store store;
  final HomeSync sync;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final e = store.engine;
    final s = e.stats;
    final list = e.cycles.reversed.toList();
    return SyncList(
      sync: sync,
      children: [
        Section(
          title: l.evaluation,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _Stat(l.typical,
                      s.count == 0 && s.usual == null ? '–' : '${s.typical}'),
                  _Stat(l.shortest, '${s.shortest ?? '–'}'),
                  _Stat(l.longest, '${s.longest ?? '–'}'),
                  _Stat(l.tabCycles, '${s.count}'),
                ],
              ),
              const SizedBox(height: 14),
              Reveal(
                delay: const Duration(milliseconds: 150),
                duration: const Duration(milliseconds: 900),
                builder: (context, t) => AnimatedBuilder(
                  animation: t,
                  builder: (context, _) => LinearProgressIndicator(
                    value: min(1, s.count / learnedCycles) *
                        Curves.easeOutCubic.transform(t.value),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                !s.learning
                    ? l.learned(s.count)
                    : l.learning(s.count, learnedCycles),
              ),
              if (e.calendarUsable)
                Text(l.calendarRed(e.calendarFirstRed, e.calendarLastRed)),
              if (store.data.strictMode) Text(l.strictActive),
              if (s.count >= 2) ...[
                const SizedBox(height: 16),
                Text(l.lengthChart,
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                SizedBox(
                    height: 130, child: DrawIn(child: LengthChart(stats: s))),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        InsightSection(store: store),
        if (e.current != null) ...[
          const SizedBox(height: 12),
          Section(
            title: l.chartTitle,
            child: e.current!.readings.length < 2
                ? Text(l.chartEmpty)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                          height: 180,
                          child: DrawIn(child: TempChart(cycle: e.current!))),
                      const SizedBox(height: 8),
                      Text(e.current!.shift == null
                          ? l.riseMissing
                          : e.current!.droppedOn(
                                  daysBetween(e.current!.start, e.today) + 1)
                              ? l.reasonTempDropped
                              : l.riseConfirmed(
                                  e.current!.shift!.confirmedDay)),
                    ],
                  ),
          ),
        ],
        const SizedBox(height: 12),
        FunFacts(store: store),
        const SizedBox(height: 12),
        DidYouKnow(today: store.today),
        const SizedBox(height: 12),
        Section(
          title: l.history,
          child: list.isEmpty
              ? Text(l.historyEmpty)
              : Column(children: [
                  for (final c in list)
                    _CycleRow(
                      cycle: c,
                      engine: e,
                      onTap: () => showDaySheet(context, store, c.start),
                    ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => saveFile(
                        context,
                        'cycle-tracker-${dayKey(store.today)}.pdf',
                        'application/pdf',
                        () => cycleReport(store, l)),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(l.reportButton),
                  ),
                  const SizedBox(height: 4),
                  Text(l.reportSub,
                      style: Theme.of(context).textTheme.bodySmall),
                ]),
        ),
      ],
    );
  }
}

class InsightSection extends StatelessWidget {
  const InsightSection({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final i = Insights(store);
    const row = InsightRow.new;
    final sex = i.lastUnprotected;
    final spread = i.spread;
    final error = i.predictionError;
    final bleeding = i.bleedingDays;
    final strength = i.usualBleeding;
    final pain = i.usualPain;
    final last = i.lastPeriod;
    final ovulation = i.ovulation;
    final luteal = i.lutealDays;
    final match = i.painMatches;
    final later = [
      if (spread == null) l.laterRegular,
      if (bleeding == null) l.laterBleeding,
      if (ovulation == null) l.laterOvulation,
    ];
    return Section(
      title: l.statistics,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (sex != null)
            row(
                Icons.event_available,
                l.testTitle,
                l.testText(
                    l.day(sex), l.day(addDays(sex, Insights.testAfterDays)))),
          if (spread != null)
            row(
                Icons.straighten,
                spread <= 7
                    ? l.regularYes
                    : spread <= maxSpread
                        ? l.regularSomewhat
                        : l.regularNo,
                l.regularText(spread, i.perYear!)),
          if (error != null)
            row(Icons.track_changes, l.predictionTitle,
                l.predictionText(l.decimal(error))),
          if (bleeding != null || last != null)
            row(
                Icons.water_drop_outlined,
                l.period,
                [
                  if (bleeding != null) l.bleedingAverage(l.decimal(bleeding)),
                  if (strength != null)
                    l.bleedingUsual(l.bleedingLabel(strength))
                  else if (last != null && last.bleeding != Bleeding.none)
                    l.bleedingLast(l.bleedingLabel(last.bleeding)),
                  if (pain != null)
                    l.painUsual(l.painLabel(pain))
                  else if (last != null && last.pain > 0)
                    l.painLast(l.painLabel(last.pain)),
                  if (bleeding != null && bleeding > 8) l.bleedingLong,
                ].join('\n')),
          if (ovulation != null)
            row(
                Icons.egg_outlined,
                l.ovulationMeasured,
                [
                  ovulation.first == ovulation.last
                      ? l.ovulationSame(ovulation.first, ovulation.count)
                      : l.ovulationRange(
                          ovulation.first, ovulation.last, ovulation.count),
                  if (luteal != null) l.lutealText(l.decimal(luteal)),
                ].join('\n')),
          if (match != null)
            row(Icons.bolt, l.ovulationPain,
                l.painMatch(match.close, match.count)),
          if (later.isNotEmpty)
            Text('${l.laterTitle} ${later.join(', ')}.',
                style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class InsightRow extends StatelessWidget {
  const InsightRow(this.icon, this.title, this.text, {super.key});
  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: theme.colorScheme.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                Text(text),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class FunFacts extends StatelessWidget {
  const FunFacts({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final i = Insights(store);
    final perMonth = i.sexPerMonth;
    final sexDay = i.sexWeekday;
    final periodDay = i.periodWeekday;
    final cycles = store.engine.cycles.length;
    return Section(
      title: l.funFacts,
      child: Column(
        children: [
          InsightRow(
              Icons.favorite_border,
              l.sex,
              i.sexDays.isEmpty
                  ? l.funSexNone
                  : [
                      l.funSexMonth(i.sexThisMonth),
                      [
                        for (final x in Sex.values)
                          if (x != Sex.none && i.sexCount(x) > 0)
                            '${i.sexCount(x)}× ${l.sexLabel(x)}'
                      ].join(' · '),
                      if (perMonth != null)
                        l.funSexAverage(l.decimal(perMonth)),
                      if (sexDay != null)
                        l.funSexWeekday(l.weekdayName(sexDay)),
                    ].join('\n')),
          if (cycles > 0)
            InsightRow(
                Icons.water_drop_outlined,
                l.period,
                [
                  l.funPeriodDays(i.periodDays, cycles),
                  if (periodDay != null)
                    l.funPeriodWeekday(l.weekdayName(periodDay)),
                ].join('\n')),
        ],
      ),
    );
  }
}

/// Jeden Tag etwas anderes, Tippen zeigt das Nächste.
class DidYouKnow extends StatefulWidget {
  const DidYouKnow({super.key, required this.today});
  final DateTime today;

  @override
  State<DidYouKnow> createState() => _DidYouKnowState();
}

class _DidYouKnowState extends State<DidYouKnow> {
  int _skip = 0;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final facts = [l.know1, l.know2, l.know3, l.know4, l.know5, l.know6];
    final day = daysBetween(DateTime.utc(2026), widget.today);
    return Section(
      title: l.didYouKnow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSize(
            duration: Duration(milliseconds: motionOff(context) ? 0 : 250),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: double.infinity,
              child: TweenAnimationBuilder(
                key: ValueKey(_skip),
                tween: Tween(
                    begin: _skip == 0 || motionOff(context) ? 1.0 : 0.0,
                    end: 1.0),
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                builder: (context, v, child) => Opacity(
                  opacity: v,
                  alwaysIncludeSemantics: true,
                  child: Transform.translate(
                      offset: Offset(24 * (1 - v), 0), child: child),
                ),
                child: Text(facts[(day + _skip) % facts.length]),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() => _skip++),
              child: Text(l.nextFact),
            ),
          ),
        ],
      ),
    );
  }
}

/// Länge der letzten Zyklen. Alle Werte stehen auch darunter im Verlauf.
class LengthChart extends StatelessWidget {
  const LengthChart({super.key, required this.stats});
  final CycleStats stats;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '${context.l.lengthChart}: ${stats.lengths.join(', ')}',
        child: CustomPaint(
          size: Size.infinite,
          painter: _LengthPainter(stats, Theme.of(context), context.l),
        ),
      );
}

class _LengthPainter extends CustomPainter {
  _LengthPainter(this.stats, this.theme, this.l);
  final CycleStats stats;
  final ThemeData theme;
  final AppLocalizations l;

  @override
  void paint(Canvas canvas, Size size) {
    final v = stats.lengths;
    // Mindestens zehn Tage hoch, sonst sehen kleine Unterschiede groß aus.
    final mid = (stats.shortest! + stats.longest!) / 2;
    final half = max(5.0, stats.spread / 2 + 1);
    final lo = mid - half, hi = mid + half;
    const top = 22.0, side = 16.0;
    final h = size.height - 2 * top;
    Offset at(int i) => Offset(
        side + i * (size.width - 2 * side) / (v.length - 1),
        top + (hi - v[i]) / (hi - lo) * h);
    void label(String s, Offset p, {required bool below}) {
      final t = TextPainter(
        text: TextSpan(text: s, style: theme.textTheme.labelMedium),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(canvas, p - Offset(t.width / 2, below ? 0 : t.height));
    }

    final y = top + (hi - stats.typical) / (hi - lo) * h;
    canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()
          ..color = theme.colorScheme.outlineVariant
          ..strokeWidth = 1.5);
    final color = theme.colorScheme.primary;
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < v.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke);
    final shown = {
      v.indexOf(stats.shortest!),
      v.indexOf(stats.longest!),
      v.length - 1,
    };
    for (var i = 0; i < v.length; i++) {
      canvas.drawCircle(
          at(i), 6, Paint()..color = theme.cardTheme.color ?? Colors.white);
      canvas.drawCircle(at(i), 4, Paint()..color = color);
      if (shown.contains(i)) {
        final below = v[i] < stats.typical;
        label('${v[i]}', at(i) + Offset(0, below ? 6 : -6), below: below);
      }
    }
  }

  @override
  bool shouldRepaint(_LengthPainter old) => true;
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          PopIn(
            child:
                Text(value, style: Theme.of(context).textTheme.headlineSmall),
          ),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ]),
      );
}

class _CycleRow extends StatelessWidget {
  const _CycleRow(
      {required this.cycle, required this.engine, required this.onTap});
  final Cycle cycle;
  final CycleEngine engine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l = context.l;
    final len = cycle.length;
    final odd = len != null && (len < minLength || len > maxLength);
    final days = len ?? engine.today.difference(cycle.start).inDays + 1;
    final bleed = cycle.period.length;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(l.since(l.shortDate(cycle.start)))),
                Text(len == null ? l.running(days) : l.days(len),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 4),
            DrawIn(
                duration: const Duration(milliseconds: 700),
                child: LayoutBuilder(builder: (context, box) {
                  final unit = box.maxWidth / 45;
                  return Stack(children: [
                    Container(
                      width: min(box.maxWidth, unit * days),
                      height: 10,
                      decoration: BoxDecoration(
                          color: colors.none,
                          borderRadius: BorderRadius.circular(5)),
                    ),
                    Container(
                      width: unit * min(days, bleed ?? engine.periodLength),
                      height: 10,
                      decoration: BoxDecoration(
                          color: colors.red,
                          borderRadius: BorderRadius.circular(5)),
                    ),
                  ]);
                })),
            const SizedBox(height: 2),
            Text(
              [
                if (bleed != null) l.rowBleeding(bleed),
                if (cycle.shift != null) l.rowOvulation(cycle.ovulationDay),
                if (cycle.ovulationPainDays.isNotEmpty)
                  l.rowOvulationPain(cycle.ovulationPainDays.join(', ')),
                if (cycle.unusual) l.rowUnusual,
                if (odd) l.rowOdd,
              ].join(' · '),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class TempChart extends StatelessWidget {
  const TempChart({super.key, required this.cycle});
  final Cycle cycle;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.infinite,
        painter: _TempPainter(
            cycle, AppColors.of(context), Theme.of(context), context.l),
      );
}

class _TempPainter extends CustomPainter {
  _TempPainter(this.cycle, this.colors, this.theme, this.l);
  final Cycle cycle;
  final AppColors colors;
  final ThemeData theme;
  final AppLocalizations l;

  @override
  void paint(Canvas canvas, Size size) {
    final r = cycle.readings;
    final values = r.map((e) => e.centi);
    final lo = (values.reduce(min) - 5) ~/ 10 * 10;
    final hi = ((values.reduce(max) + 14) ~/ 10) * 10;
    final lastDay = max(28, r.last.day);
    const left = 42.0, bottom = 20.0;
    final w = size.width - left - 8, h = size.height - bottom - 8;
    Offset at(num day, num centi) => Offset(
        left + (day - 1) / (lastDay - 1) * w, 8 + (hi - centi) / (hi - lo) * h);
    final grid = Paint()..color = theme.colorScheme.outlineVariant;
    void label(String s, Offset p, {bool center = false}) {
      final t = TextPainter(
        text: TextSpan(text: s, style: theme.textTheme.labelSmall),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(canvas, p - Offset(center ? t.width / 2 : 0, 0));
    }

    final stepY = hi - lo > 60 ? 20 : 10;
    for (var v = lo; v <= hi; v += stepY) {
      canvas.drawLine(at(1, v), at(lastDay, v), grid);
      label(l.temp(v), Offset(0, at(1, v).dy - 7));
    }
    for (var d = 1; d <= lastDay; d += 7) {
      label('$d', Offset(at(d, lo).dx, size.height - 14), center: true);
    }
    final shift = cycle.shift;
    if (shift != null) {
      canvas.drawLine(
          at(1, shift.coverline),
          at(lastDay, shift.coverline),
          Paint()
            ..color = colors.green
            ..strokeWidth = 2);
    }
    final line = Paint()
      ..color = theme.colorScheme.primary
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final path = Path();
    for (var i = 0; i < r.length; i++) {
      final p = at(r[i].day, r[i].centi);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, line);
    for (final e in r) {
      canvas.drawCircle(
          at(e.day, e.centi), 4, Paint()..color = theme.colorScheme.primary);
    }
  }

  @override
  bool shouldRepaint(_TempPainter old) => true;
}
