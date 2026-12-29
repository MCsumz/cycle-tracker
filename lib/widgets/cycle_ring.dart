import 'dart:math';

import 'package:flutter/foundation.dart';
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
          final built = part(t, .7, 1, Curves.easeInOutSine);
          return Stack(fit: StackFit.expand, children: [
            CustomPaint(painter: _HaloPainter(built, glow)),
            ring(context, t),
            CustomPaint(
                painter: _TodayPainter(built, glow, (now + .5) / days.length)),
            if (!standingStill(context))
              Idle(
                gap: const Duration(milliseconds: 10),
                builder: (context, seconds) => CustomPaint(
                    painter: _OrbitPainter(seconds, built, glow,
                        Theme.of(context).brightness == Brightness.dark)),
              ),
          ]);
        },
      ),
    );
  }
}

// Weiches Licht in der Farbe von heute. Es besteht aus Farbverläufen und
// nicht aus Unschärfe: Die wird bei jedem Bild neu berechnet, auch wenn sich
// dort nichts ändert.

double _ringRadius(Size size) => size.width / 2 - 26;

/// Schwach und ruhig hinter dem ganzen Ring.
class _HaloPainter extends CustomPainter {
  _HaloPainter(this.shown, this.color) : super(repaint: shown);
  final Animation<double> shown;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (shown.value <= 0) return;
    final center = size.center(Offset.zero);
    final radius = _ringRadius(size);
    const reach = 26.0;
    final edge = radius + reach;
    canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 * reach
          ..shader = RadialGradient(
            colors: [
              for (final a in const [0.0, .09, .32, .32, .09, .0])
                color.withValues(alpha: a * shown.value),
            ],
            stops: [
              for (final r in const [-reach, -18, -11, 11, 18, reach])
                (radius + r) / edge,
            ],
          ).createShader(Rect.fromCircle(center: center, radius: edge)));
  }

  @override
  bool shouldRepaint(_HaloPainter old) => old.color != color;
}

/// Rund um den heutigen Tag, [at] ist seine Stelle am Ring von 0 bis 1.
class _TodayPainter extends CustomPainter {
  _TodayPainter(this.shown, this.color, this.at) : super(repaint: shown);
  final Animation<double> shown;
  final Color color;
  final double at;

  @override
  void paint(Canvas canvas, Size size) {
    if (shown.value <= 0) return;
    final a = -pi / 2 + at * 2 * pi;
    final p =
        size.center(Offset.zero) + Offset(cos(a), sin(a)) * _ringRadius(size);
    const reach = 25.0;
    canvas.drawCircle(
        p,
        reach,
        Paint()
          ..shader = RadialGradient(
            colors: [
              for (final a in const [0.0, .8, .3, .0])
                color.withValues(alpha: a * shown.value),
            ],
            // Der Tag selbst bleibt frei.
            stops: const [15 / reach, 16 / reach, 20 / reach, 1],
          ).createShader(Rect.fromCircle(center: p, radius: reach)));
  }

  @override
  bool shouldRepaint(_TodayPainter old) => old.color != color || old.at != at;
}

/// Ein kleines Licht mit Schweif zieht innen am Ring entlang gleichmäßig
/// seine Runden. Es hat dort seine eigene Bahn, ist also immer ganz zu sehen
/// und verdeckt weder Tage noch Zahlen.
class _OrbitPainter extends CustomPainter {
  _OrbitPainter(this.seconds, this.shown, Color color, bool dark)
      : tint = dark ? Color.lerp(color, Colors.white, .4)! : color,
        core = dark ? Color.lerp(color, Colors.white, .85)! : color,
        super(repaint: Listenable.merge([seconds, shown]));
  final ValueListenable<double> seconds;
  final Animation<double> shown;
  final Color tint;
  final Color core;

  static const _round = 20.0;
  static const _tail = 1.9;

  @override
  void paint(Canvas canvas, Size size) {
    if (shown.value <= 0) return;
    final radius = _ringRadius(size) - 18;
    final box = Rect.fromCircle(center: Offset.zero, radius: radius);
    // Beim Einblenden wird nur diese Deckkraft kleiner.
    final paint = Paint()
      ..color = Colors.black.withValues(alpha: shown.value)
      ..style = PaintingStyle.stroke;
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..drawCircle(
          Offset.zero,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = tint.withValues(alpha: .16 * shown.value))
      ..rotate(-pi / 2 + seconds.value / _round * 2 * pi % (2 * pi) - _tail)
      ..drawArc(
          box,
          0,
          _tail,
          false,
          paint
            ..strokeWidth = 3.5
            ..shader = SweepGradient(
              endAngle: _tail,
              colors: [
                tint.withValues(alpha: 0),
                tint.withValues(alpha: .25),
                tint.withValues(alpha: .9),
              ],
              stops: const [0, .5, 1],
            ).createShader(box));
    final head = Offset(cos(_tail), sin(_tail)) * radius;
    canvas
      ..drawCircle(
          head,
          12,
          Paint()
            ..color = Colors.black.withValues(alpha: shown.value)
            ..shader = RadialGradient(
              colors: [
                tint.withValues(alpha: .6),
                tint.withValues(alpha: .18),
                tint.withValues(alpha: 0),
              ],
              stops: const [.25, .6, 1],
            ).createShader(Rect.fromCircle(center: head, radius: 12)))
      ..drawCircle(
          head, 3.8, Paint()..color = core.withValues(alpha: shown.value))
      ..restore();
  }

  @override
  bool shouldRepaint(_OrbitPainter old) => old.tint != tint || old.core != core;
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
