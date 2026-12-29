import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

/// Kleine Animationen. Sie ändern nur, wie etwas erscheint, nie was dasteht:
/// Eine Tagesfarbe ist vom ersten Bild an die richtige. Sind Animationen am
/// Handy ausgeschaltet, ist alles sofort da.
bool motionOff(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion;

/// Abschnitt [from] bis [to] von [t] als eigene Animation.
Animation<double> part(Animation<double> t, double from, double to,
        [Curve curve = Curves.easeOutCubic]) =>
    t.drive(CurveTween(curve: Interval(from, min(to, 1), curve: curve)));

/// Spielt einmal von 0 bis 1, sobald es am Bildschirm zu sehen ist.
class Reveal extends StatefulWidget {
  const Reveal(
      {super.key,
      required this.builder,
      this.duration = const Duration(milliseconds: 700),
      this.delay = Duration.zero});
  final Widget Function(BuildContext context, Animation<double> t) builder;
  final Duration duration;

  /// Gilt nur beim Öffnen der Seite, nicht für erst später Hingescrolltes.
  final Duration delay;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final _total = widget.delay + widget.duration;
  late final _begin = widget.delay.inMicroseconds / _total.inMicroseconds;
  late final _run = AnimationController(vsync: this, duration: _total);
  late final _t = part(_run, _begin, 1, Curves.linear);
  ScrollPosition? _scroll;
  bool _started = false;
  bool _checking = false;

  // Sonst liefe es beim Zurückscrollen jedes Mal wieder.
  @override
  bool get wantKeepAlive => true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    if (motionOff(context)) {
      _started = true;
      _run.value = 1;
      return;
    }
    final scroll = Scrollable.maybeOf(context)?.position;
    if (scroll != _scroll) {
      _scroll?.removeListener(_onScroll);
      _scroll = scroll?..addListener(_onScroll);
    }
    _check(scrolled: false);
  }

  void _onScroll() => _check(scrolled: true);

  /// Erst nach dem Bild steht fest, was wo liegt.
  void _check({required bool scrolled}) {
    if (_started || _checking) return;
    _checking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checking = false;
      if (!mounted || _started || !inView(context)) return;
      _started = true;
      _scroll?.removeListener(_onScroll);
      _run.forward(from: scrolled ? _begin : 0);
    });
  }

  @override
  void didUpdateWidget(Reveal old) {
    super.didUpdateWidget(old);
    _check(scrolled: false);
  }

  @override
  void dispose() {
    _scroll?.removeListener(_onScroll);
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.builder(context, _t);
  }
}

/// Karten einer Seite kommen nacheinander von unten.
List<Widget> staggered(List<Widget> children) {
  var i = 0;
  return [
    for (final c in children)
      if (c is SizedBox)
        c
      else
        Reveal(
          duration: const Duration(milliseconds: 420),
          delay: Duration(milliseconds: 60 * min(i++, 6)),
          builder: (context, t) => FadeTransition(
            opacity: part(t, 0, 1),
            alwaysIncludeSemantics: true,
            child: AnimatedBuilder(
              animation: t,
              builder: (context, child) => Transform.translate(
                // Tippen trifft schon dort, wo die Karte stehen bleibt.
                transformHitTests: false,
                offset: Offset(
                    0, 28 * (1 - Curves.easeOutCubic.transform(t.value))),
                child: child,
              ),
              child: c,
            ),
          ),
        ),
  ];
}

/// Springt beim Erscheinen auf seine Größe.
class PopIn extends StatelessWidget {
  const PopIn({super.key, required this.child, this.delay = Duration.zero});
  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) => Reveal(
        delay: delay,
        duration: const Duration(milliseconds: 800),
        builder: (context, t) => ScaleTransition(
          scale: part(t, 0, 1, const ElasticOutCurve(.6)),
          child: child,
        ),
      );
}

/// Zeichnet ein Diagramm oder einen Balken von links nach rechts auf.
class DrawIn extends StatelessWidget {
  const DrawIn(
      {super.key,
      required this.child,
      this.duration = const Duration(milliseconds: 1000)});
  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) => Reveal(
        delay: const Duration(milliseconds: 150),
        duration: duration,
        builder: (context, t) => ClipRect(
          clipper: _FromLeft(part(t, 0, 1, Curves.easeInOutCubic)),
          child: child,
        ),
      );
}

class _FromLeft extends CustomClipper<Rect> {
  _FromLeft(this.t) : super(reclip: t);
  final Animation<double> t;

  // Fertig ist nichts mehr abgeschnitten, auch nicht am Rand.
  @override
  Rect getClip(Size size) => t.value >= 1
      ? (Offset.zero & size).inflate(1000)
      : Rect.fromLTRB(-20, -20, size.width * t.value, size.height + 20);

  @override
  bool shouldReclip(_FromLeft old) => old.t != t;
}

/// Gibt unter dem Finger etwas nach. Beobachtet nur, Tippen und Ziehen
/// funktionieren wie sonst.
class Press extends StatefulWidget {
  const Press({super.key, required this.child, this.scale = .96});
  final Widget child;
  final double scale;

  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  Offset? _down;

  void _set(Offset? p) {
    if (mounted && (p == null) != (_down == null)) setState(() => _down = p);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (e) => _set(e.position),
        onPointerMove: (e) {
          if (_down != null && (e.position - _down!).distance > 10) _set(null);
        },
        onPointerUp: (_) => _set(null),
        onPointerCancel: (_) => _set(null),
        child: AnimatedScale(
          scale: _down == null || motionOff(context) ? 1 : widget.scale,
          duration: Duration(milliseconds: _down == null ? 260 : 90),
          curve: _down == null ? Curves.easeOutBack : Curves.easeOut,
          child: widget.child,
        ),
      );
}

/// Spielt kurz, wenn sich [value] ändert: als Hüpfer, wenn es mehr wird,
/// oder mit [shake] als Schütteln.
class React extends StatefulWidget {
  const React(
      {super.key,
      required this.value,
      required this.child,
      this.shake = false});
  final int value;
  final bool shake;
  final Widget child;

  @override
  State<React> createState() => _ReactState();
}

class _ReactState extends State<React> with SingleTickerProviderStateMixin {
  late final _run = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.shake ? 420 : 900),
      value: 1);

  @override
  void didUpdateWidget(React old) {
    super.didUpdateWidget(old);
    if (widget.value > old.value && !motionOff(context)) _run.forward(from: 0);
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
          if (widget.shake) {
            return Transform.translate(
                offset: Offset(sin(v * pi * 6) * 12 * (1 - v), 0),
                child: child);
          }
          // Erst warten, bis das Eingabefenster weg ist.
          final t = ((v - .3) / .7).clamp(0.0, 1.0);
          return Transform.scale(
              scale: 1 + sin(t * pi * 3) * .45 * (1 - t), child: child);
        },
        child: widget.child,
      );
}

/// Dreht sich, solange [on] gilt.
class Spin extends StatefulWidget {
  const Spin({super.key, required this.on, required this.child});
  final bool on;
  final Widget child;

  @override
  State<Spin> createState() => _SpinState();
}

class _SpinState extends State<Spin> with SingleTickerProviderStateMixin {
  late final _run = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));

  void _update() {
    if (widget.on && !motionOff(context)) {
      if (!_run.isAnimating) _run.repeat();
    } else if (_run.isAnimating) {
      // Die angefangene Runde noch fertig drehen.
      _run.forward().then((_) => _run.value = 0, onError: (_) {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void didUpdateWidget(Spin old) {
    super.didUpdateWidget(old);
    if (old.on != widget.on) _update();
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RotationTransition(turns: _run, child: widget.child);
}

/// Die Seiten der Leiste unten: Beim Wechsel schiebt die neue die alte zur
/// Seite, von rechts, wenn sie weiter rechts liegt.
class SlidingTabs extends StatefulWidget {
  const SlidingTabs({super.key, required this.index, required this.builder});
  final int index;
  final Widget Function(int index) builder;

  @override
  State<SlidingTabs> createState() => _SlidingTabsState();
}

class _SlidingTabsState extends State<SlidingTabs>
    with SingleTickerProviderStateMixin {
  late final _run = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 340), value: 1)
    ..addStatusListener((s) {
      if (s.isCompleted && _leaving != null) setState(() => _leaving = null);
    });
  late final _t = CurvedAnimation(parent: _run, curve: Curves.easeInOutCubic);
  int? _leaving;

  @override
  void didUpdateWidget(SlidingTabs old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    if (motionOff(context)) {
      _leaving = null;
      return;
    }
    _leaving = old.index;
    _run.forward(from: 0);
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  double _offset(int i) {
    final leaving = _leaving;
    if (leaving == null) return 0;
    final side = widget.index > leaving ? 1.0 : -1.0;
    return i == widget.index ? side * (1 - _t.value) : -side * _t.value;
  }

  Widget _page(int i) => KeyedSubtree(
        key: ValueKey(i),
        child: IgnorePointer(
          ignoring: i != widget.index,
          child: ExcludeSemantics(
            excluding: i != widget.index,
            child: AnimatedBuilder(
              animation: _t,
              builder: (context, child) => FractionalTranslation(
                  translation: Offset(_offset(i), 0), child: child),
              child: RepaintBoundary(child: widget.builder(i)),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_leaving != null) _page(_leaving!),
            _page(widget.index),
          ],
        ),
      );
}

/// Ob Dauerbewegungen wie [Idle] laufen. In den Tests aus, denn die
/// warten, bis sich nichts mehr bewegt.
var standingMotion = true;

/// Ob [Idle] hier stillsteht.
bool standingStill(BuildContext context) =>
    !standingMotion || motionOff(context);

/// Zeit für Dauerbewegungen, in Sekunden. Sie läuft für alle gleich weiter,
/// daher springt nichts, wenn eine Seite neu gebaut wird.
///
/// Ein normaler Ticker lässt das Handy bei 120 Hz die ganze Seite 120-mal in
/// der Sekunde neu zeichnen. Hier liegen mindestens [gap] dazwischen, und was
/// nicht zu sehen ist, hält ganz an. Ohne Animationen bleibt es bei 0.
class Idle extends StatefulWidget {
  const Idle({super.key, required this.gap, required this.builder});
  final Duration gap;
  final Widget Function(BuildContext context, ValueListenable<double> seconds)
      builder;

  @override
  State<Idle> createState() => _IdleState();
}

class _IdleState extends State<Idle> {
  final _seconds = ValueNotifier(0.0);
  bool _on = false;
  Timer? _wait;
  int? _frame;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final on = TickerMode.valuesOf(context).enabled && !standingStill(context);
    if (on == _on) return;
    _on = on;
    on ? _next() : _stop();
  }

  void _next() =>
      _frame = SchedulerBinding.instance.scheduleFrameCallback((now) {
        _frame = null;
        final visible = inView(context);
        if (visible) _seconds.value = now.inMicroseconds / 1e6;
        _wait = Timer(
            visible ? widget.gap : const Duration(milliseconds: 400), _next);
      });

  void _stop() {
    _wait?.cancel();
    if (_frame != null) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(_frame!);
      _frame = null;
    }
  }

  @override
  void dispose() {
    _stop();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
      child: RepaintBoundary(child: widget.builder(context, _seconds)));
}

/// Liegt etwas davon im sichtbaren Teil der Liste?
bool inView(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return false;
  final view = RenderAbstractViewport.maybeOf(box);
  if (view is! RenderBox) return true;
  final size = (view as RenderBox).size;
  final top = box.localToGlobal(Offset.zero, ancestor: view).dy;
  return top < size.height && top + box.size.height > 0;
}
