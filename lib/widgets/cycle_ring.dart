import 'dart:math';

import 'package:flutter/material.dart';

import '../engine.dart';
import '../models.dart';
import '../ui.dart';
import 'motion.dart';

/// Der laufende Zyklus als Ring: ein Segment je Tag.
class CycleRing extends StatelessWidget {
  const CycleRing({super.key, required this.engine, required this.child});
  final CycleEngine engine;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = engine.current;
    final days = <DayInfo>[];
    if (c != null) {
      final elapsed = daysBetween(c.start, engine.today) + 1;
      final expected = daysBetween(c.start, engine.nextPeriod!);
      for (var i = 0; i < min(max(elapsed, expected), 60); i++) {
        days.add(engine.info(addDays(c.start, i)));
      }
    }
    final colors = AppColors.of(context);
    final now = days.indexWhere((d) => d.date == engine.today);
    final glow = now < 0 || days[now].color == DayColor.none
        ? Theme.of(context).colorScheme.onSurface
        : colors.strong(days[now].color);
    Widget light(Animation<double> opacity, {required _Light kind}) =>
        FadeTransition(
          opacity: opacity,
          child: RepaintBoundary(
            child: CustomPaint(
                size: Size.infinite,
                painter: _LightPainter(kind, glow, now, days.length)),
          ),
        );
    Widget ring(BuildContext context, Animation<double> t) => RepaintBoundary(
          child: CustomPaint(
            painter:
                _RingPainter(days, engine.today, colors, Theme.of(context), t),
            child: Center(
              child: FractionallySizedBox(
                widthFactor: .58,
                child: FadeTransition(
                  opacity: part(t, .08, .25),
                  alwaysIncludeSemantics: true,
                  child: ScaleTransition(
                    scale: Tween(begin: .6, end: 1.0)
                        .animate(part(t, .08, .35, Curves.easeOutBack)),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        );
    return AspectRatio(
      aspectRatio: 1,
      // Mit einer neuen Periode baut sich der Ring neu auf.
      child: Reveal(
        key: ValueKey(c?.start),
        delay: const Duration(milliseconds: 120),
        duration: const Duration(milliseconds: 3000),
        builder: (context, t) {
          if (now < 0) return ring(context, t);
          // Steht der Ring, atmet er langsam, und ein Licht wandert in der
          // Farbe von heute rundherum. Gemalt wird das Licht nur einmal,
          // danach nur noch gedreht und ein- und ausgeblendet.
          final built = part(t, .85, 1);
          return Breathe(
            duration: const Duration(milliseconds: 3800),
            builder: (context, breath) => ScaleTransition(
              scale: Tween(begin: 1.0, end: 1.02).animate(Times(breath, built)),
              child: Stack(fit: StackFit.expand, children: [
                light(Times(breath, built), kind: _Light.halo),
                if (!standingStill(context))
                  Breathe(
                    round: true,
                    duration: const Duration(seconds: 15),
                    builder: (context, turn) => RotationTransition(
                      turns: turn,
                      child: light(
                          Times(Tween(begin: .55, end: 1.0).animate(breath),
                              built),
                          kind: _Light.wander),
                    ),
                  ),
                ring(context, t),
                light(Times(breath, built), kind: _Light.today),
              ]),
            ),
          );
        },
      ),
    );
  }
}

enum _Light {
  /// Schwach hinter dem ganzen Ring.
  halo,

  /// Ein heller Bogen hinter dem Ring, der rundherum wandert.
  wander,

  /// Vorne rund um den heutigen Tag.
  today,
}

/// Licht in der Farbe von heute. Die Tagesfarben und Zahlen selbst übermalt
/// es nicht.
class _LightPainter extends CustomPainter {
  _LightPainter(this.kind, this.color, this.now, this.count);
  final _Light kind;
  final Color color;
  final int now;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 26;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..color = color.withValues(alpha: .4)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    switch (kind) {
      case _Light.halo:
        canvas.drawCircle(center, radius, paint);
      case _Light.wander:
        canvas.drawCircle(
            center,
            radius,
            paint
              ..strokeWidth = 32
              ..color = Colors.black
              ..shader = SweepGradient(
                colors: [
                  for (final a in const [0.0, .0, .25, .85, .25, .0, .0])
                    color.withValues(alpha: a)
                ],
                stops: const [0, .22, .36, .5, .64, .78, 1],
              ).createShader(Rect.fromCircle(center: center, radius: radius)));
      case _Light.today:
        final a = -pi / 2 + (now + .5) * 2 * pi / count;
        final p = center + Offset(cos(a), sin(a)) * radius;
        canvas
          ..clipPath(Path()
            ..fillType = PathFillType.evenOdd
            ..addRect(Offset.zero & size)
            ..addOval(Rect.fromCircle(center: p, radius: 13)))
          ..drawCircle(
              p,
              18,
              Paint()
                ..color = color.withValues(alpha: .9)
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    }
  }

  @override
  bool shouldRepaint(_LightPainter old) =>
      old.color != color || old.now != now || old.count != count;
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.days, this.today, this.colors, this.theme, this.t)
      : super(repaint: t);

  /// Bis [_intro] klappen die Tage der Reihe nach auf, danach pulsiert der
  /// heutige Tag noch dreimal.
  final Animation<double> t;
  static const _intro = .45;
  final List<DayInfo> days;
  final DateTime today;
  final AppColors colors;
  final ThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 26;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22;
    if (days.isEmpty) {
      canvas.drawCircle(center, radius, stroke..color = colors.none);
      return;
    }
    final step = 2 * pi / days.length;
    Offset at(int i, double r) {
      final a = -pi / 2 + (i + .5) * step;
      return center + Offset(cos(a), sin(a)) * r;
    }

    // Bei sehr langen Zyklen ist nicht für jede Zahl Platz.
    final every = step * radius >= 16 ? 1 : 5;
    final intro = min(1.0, t.value / _intro);
    double grown(double from, double length, Curve curve) =>
        curve.transform(((intro - from) / length).clamp(0.0, 1.0));
    for (var i = 0; i < days.length; i++) {
      final d = days[i];
      final start = .55 * i / days.length;
      final open = grown(start, .25, Curves.easeOutBack);
      final late = grown(start + .12, .3, Curves.easeOutBack);
      if (open <= 0) break;
      final solid = !d.forecast && d.color != DayColor.none;
      canvas.drawArc(
          rect,
          -pi / 2 + i * step + .012,
          step - .024,
          false,
          stroke
            ..strokeWidth = 22 * open
            ..color =
                d.forecast ? colors.soft(d.color) : colors.strong(d.color));
      if (every == 1 || i == 0 || (i + 1) % every == 0) {
        _number(canvas, i + 1, at(i, radius), 10.5 * open,
            solid ? Colors.white : theme.colorScheme.onSurface);
      }
      if (d.isFertileWindow) {
        canvas.drawArc(
            Rect.fromCircle(center: center, radius: radius + 16),
            -pi / 2 + i * step,
            step,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5 * min(1, open)
              ..color = colors.egg);
      }
      if (d.isPeriod || d.isPredictedPeriod) {
        _icon(canvas, Icons.water_drop, at(i, radius + 19), 12 * late,
            d.forecast ? colors.redIcon.withValues(alpha: .5) : colors.redIcon);
      }
      if (d.isOvulation) {
        _icon(canvas, Icons.egg, at(i, radius + 19), 16 * late, colors.egg);
      }
    }
    _head(canvas, center, radius, intro);
    final now = days.indexWhere((d) => d.date == today);
    if (now >= 0) {
      final p = at(now, radius);
      final size = grown(.7, .3, Curves.easeOutBack);
      final pulse = (t.value - _intro) / (1 - _intro) * 3;
      final day = days[now];
      final glow = day.color == DayColor.none
          ? theme.colorScheme.onSurface
          : colors.strong(day.color);
      if (pulse > 0 && pulse < 3) {
        final x = Curves.easeOut.transform(pulse % 1);
        final fade = 1 - pulse / 3 * .5;
        canvas
          ..drawCircle(
              p,
              18 + 10 * x,
              Paint()
                ..color = glow.withValues(alpha: .7 * (1 - x) * fade)
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10))
          ..drawCircle(
              p,
              16 + 22 * x,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 3 * (1 - x) + .5
                ..color = glow.withValues(alpha: .6 * (1 - x) * fade));
      }
      if (size <= 0) return;
      canvas.drawCircle(
          p, 16 * size, Paint()..color = theme.colorScheme.surface);
      canvas.drawCircle(
          p, 12 * size, Paint()..color = theme.colorScheme.onSurface);
      _number(canvas, now + 1, p, 11 * size, theme.colorScheme.surface);
    }
  }

  /// Ein leuchtender Kopf läuft beim Aufbauen vorneweg, mit Lichtschweif.
  void _head(Canvas canvas, Offset center, double radius, double intro) {
    final turns = min(1.0, intro / .62);
    final fade = 1 - _part(intro, .62, .8);
    if (turns <= 0 || fade <= 0) return;
    final sweep = 2 * pi * turns;
    final a = -pi / 2 + sweep;
    final head = center + Offset(cos(a), sin(a)) * radius;
    final i = min(days.length - 1, (turns * days.length).floor());
    final color = days[i].color == DayColor.none
        ? theme.colorScheme.onSurface
        : colors.strong(days[i].color);
    final length = min(sweep, 1.2);
    if (length > .01) {
      final box = Rect.fromCircle(center: center, radius: radius);
      canvas.drawArc(
          box,
          a - length,
          length,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 12
            ..strokeCap = StrokeCap.round
            ..shader = SweepGradient(
              endAngle: length,
              colors: [
                Colors.white.withValues(alpha: 0),
                Colors.white.withValues(alpha: .6 * fade),
              ],
              transform: GradientRotation(a - length),
            ).createShader(box));
    }
    canvas
      ..drawCircle(
          head,
          22,
          Paint()
            ..color = color.withValues(alpha: .8 * fade)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13))
      ..drawCircle(
          head,
          6,
          Paint()
            ..color = Colors.white.withValues(alpha: .95 * fade)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
  }

  static double _part(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  void _number(Canvas canvas, int n, Offset p, double size, Color c) {
    if (size <= 0) return;
    final t = TextPainter(
      text: TextSpan(
        text: '$n',
        style: TextStyle(
            fontFamily: theme.textTheme.labelSmall?.fontFamily,
            fontSize: size,
            fontWeight: FontWeight.bold,
            color: c),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    t.paint(canvas, p - Offset(t.width / 2, t.height / 2));
  }

  void _icon(Canvas canvas, IconData icon, Offset p, double size, Color c) {
    if (size <= 0) return;
    final t = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
            fontSize: size,
            fontFamily: icon.fontFamily,
            package: icon.fontPackage,
            color: c),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    t.paint(canvas, p - Offset(t.width / 2, t.height / 2));
  }

  @override
  bool shouldRepaint(_RingPainter old) => true;
}
