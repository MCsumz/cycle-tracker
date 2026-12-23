import 'dart:math';

import 'package:flutter/material.dart';

import '../engine.dart';
import '../store.dart';
import '../sync/home_sync.dart';
import '../ui.dart';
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
                  _Stat(l.typical, s.count == 0 ? '–' : '${s.typical}'),
                  _Stat(l.shortest, '${s.shortest ?? '–'}'),
                  _Stat(l.longest, '${s.longest ?? '–'}'),
                  _Stat(l.tabCycles, '${s.count}'),
                ],
              ),
              const SizedBox(height: 14),
              LinearProgressIndicator(
                value: min(1, s.count / learnedCycles),
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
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
            ],
          ),
        ),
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
                          height: 180, child: TempChart(cycle: e.current!)),
                      const SizedBox(height: 8),
                      Text(e.current!.shift != null
                          ? l.riseConfirmed(e.current!.shift!.confirmedDay)
                          : l.riseMissing),
                    ],
                  ),
          ),
        ],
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
                ]),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Text(value, style: Theme.of(context).textTheme.headlineSmall),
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
            LayoutBuilder(builder: (context, box) {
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
            }),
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
