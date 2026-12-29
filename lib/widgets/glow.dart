import 'dart:math';

import 'package:flutter/material.dart';

import 'motion.dart';

// Licht über fertigen Widgets: nur darübergemalt, nimmt keine Berührungen
// und ist weg, sobald es gespielt hat.

double _part(double t, double from, double to, [Curve curve = Curves.linear]) =>
    curve.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

/// Ein Lichtstreifen läuft einmal über die Karte, und ihr farbiges Leuchten
/// flammt dabei kurz auf und bleibt dann schwach.
class GlowCard extends StatelessWidget {
  const GlowCard(
      {super.key,
      required this.color,
      required this.radius,
      required this.child});
  final Color color;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final rest = dark ? .35 : .28;
    return Reveal(
      delay: const Duration(milliseconds: 250),
      duration: const Duration(milliseconds: 1400),
      builder: (context, t) => AnimatedBuilder(
        animation: t,
        builder: (context, child) {
          final v = t.value;
          final flare = sin(_part(v, 0, .6) * pi);
          return DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: rest * v + .35 * flare),
                  blurRadius: 18 + 14 * flare,
                  spreadRadius: 4 * flare - 2,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: CustomPaint(
              foregroundPainter: _Sheen(v, radius),
              child: child,
            ),
          );
        },
        child: child,
      ),
    );
  }
}

class _Sheen extends CustomPainter {
  _Sheen(this.v, this.radius);
  final double v;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final s = _part(v, .1, .85, Curves.easeInOut);
    if (s <= 0 || s >= 1) return;
    final box = Offset.zero & size;
    final at = -1.8 + 3.6 * s;
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(radius)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(at - .55, -.6),
          end: Alignment(at + .55, .6),
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: .32),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(box),
    );
  }

  @override
  bool shouldRepaint(_Sheen old) => old.v != v;
}

/// Leuchtet nach [delay] ein paar Mal um sein Kind auf.
class GlowPulse extends StatelessWidget {
  const GlowPulse(
      {super.key,
      required this.color,
      required this.radius,
      required this.child,
      this.delay = const Duration(milliseconds: 700),
      this.times = 2});
  final Color color;
  final double radius;
  final Duration delay;
  final int times;
  final Widget child;

  @override
  Widget build(BuildContext context) => Reveal(
        delay: delay,
        duration: Duration(milliseconds: 900 * times),
        builder: (context, t) => CustomPaint(
          painter: _Pulse(t, color, radius, times),
          child: child,
        ),
      );
}

class _Pulse extends CustomPainter {
  _Pulse(this.t, this.color, this.radius, this.times) : super(repaint: t);
  final Animation<double> t;
  final Color color;
  final double radius;
  final int times;

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    if (v <= 0 || v >= 1) return;
    final x = (v * times) % 1;
    final g = sin(x * pi) * (1 - v * .5);
    final box =
        (Offset.zero & size).inflate(2 + 6 * Curves.easeOut.transform(x));
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(radius + 4)),
      Paint()
        ..color = color.withValues(alpha: .75 * g)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
  }

  @override
  bool shouldRepaint(_Pulse old) => true;
}

/// Für das gewählte Symbol der Leiste unten: hüpft beim Erscheinen kurz und
/// leuchtet dabei.
class NavPop extends StatefulWidget {
  const NavPop({super.key, required this.child, required this.color});
  final Widget child;
  final Color color;

  @override
  State<NavPop> createState() => _NavPopState();
}

class _NavPopState extends State<NavPop> with SingleTickerProviderStateMixin {
  late final _run = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_run.isAnimating || _run.isCompleted) return;
    if (motionOff(context)) {
      _run.value = 1;
    } else {
      _run.forward();
    }
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _run,
        builder: (context, child) {
          final v = _run.value;
          final up = _part(v, 0, .3, Curves.easeOut);
          final down = _part(v, .3, 1, Curves.elasticOut);
          final scale = 1 + .22 * up - .22 * down;
          final glow = sin(_part(v, 0, .8) * pi);
          return CustomPaint(
            painter: glow <= 0 ? null : _IconGlow(widget.color, glow),
            child: Transform.scale(scale: scale, child: child),
          );
        },
        child: widget.child,
      );
}

class _IconGlow extends CustomPainter {
  _IconGlow(this.color, this.g);
  final Color color;
  final double g;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawCircle(
      size.center(Offset.zero),
      size.shortestSide * (.5 + .25 * g),
      Paint()
        ..color = color.withValues(alpha: .55 * g)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));

  @override
  bool shouldRepaint(_IconGlow old) => old.g != g || old.color != color;
}

/// Leuchtet hinter seinem Kind ruhig auf und ab, solange es zu sehen ist.
class Halo extends StatelessWidget {
  const Halo(
      {super.key,
      required this.color,
      required this.radius,
      required this.child});
  final Color color;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Breathe(
              builder: (context, t) =>
                  CustomPaint(painter: _HaloPainter(t, color, radius)),
            ),
          ),
          child,
        ],
      );
}

class _HaloPainter extends CustomPainter {
  _HaloPainter(this.t, this.color, this.radius) : super(repaint: t);
  final Animation<double> t;
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (t.value <= 0) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius((Offset.zero & size).inflate(1 + 2 * t.value),
          Radius.circular(radius)),
      Paint()
        ..color = color.withValues(alpha: .8 * t.value)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
  }

  @override
  bool shouldRepaint(_HaloPainter old) =>
      old.color != color || old.radius != radius;
}
