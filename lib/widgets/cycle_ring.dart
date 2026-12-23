import 'dart:math';

import 'package:flutter/material.dart';

import '../engine.dart';
import '../models.dart';
import '../ui.dart';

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
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        painter: _RingPainter(
            days, engine.today, AppColors.of(context), Theme.of(context)),
        child: Center(
          child: FractionallySizedBox(widthFactor: .58, child: child),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.days, this.today, this.colors, this.theme);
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
    for (var i = 0; i < days.length; i++) {
      final d = days[i];
      final solid = !d.forecast && d.color != DayColor.none;
      canvas.drawArc(
          rect,
          -pi / 2 + i * step + .012,
          step - .024,
          false,
          stroke
            ..color =
                d.forecast ? colors.soft(d.color) : colors.strong(d.color));
      if (every == 1 || i == 0 || (i + 1) % every == 0) {
        _number(canvas, i + 1, at(i, radius), 10.5,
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
              ..strokeWidth = 5
              ..color = colors.egg);
      }
      if (d.isPeriod || d.isPredictedPeriod) {
        _icon(canvas, Icons.water_drop, at(i, radius + 19), 12,
            d.forecast ? colors.redIcon.withValues(alpha: .5) : colors.redIcon);
      }
      if (d.isOvulation) {
        _icon(canvas, Icons.egg, at(i, radius + 19), 16, colors.egg);
      }
    }
    final now = days.indexWhere((d) => d.date == today);
    if (now >= 0) {
      final p = at(now, radius);
      canvas.drawCircle(p, 16, Paint()..color = theme.colorScheme.surface);
      canvas.drawCircle(p, 12, Paint()..color = theme.colorScheme.onSurface);
      _number(canvas, now + 1, p, 11, theme.colorScheme.surface);
    }
  }

  void _number(Canvas canvas, int n, Offset p, double size, Color c) {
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
