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

/// Verbindet Seiten und Leiste, solange der Finger eine davon verschiebt: Die
/// andere bewegt sich mit.
class TabDrag extends ChangeNotifier {
  TabDrag(this.count);
  final int count;

  /// Wo der Finger gerade ist, in Seiten. null = kein Finger.
  double? get at => _at;
  double? _at;

  /// Dorthin geht es nach dem Loslassen.
  int get to => _to;
  int _to = 0;

  void move(double at) {
    _at = at.clamp(0.0, count - 1.0);
    notifyListeners();
  }

  void release(int to) {
    if (_at == null) return;
    _at = null;
    _to = to;
    notifyListeners();
  }
}

/// Die Seiten der Leiste unten: Beim Wechsel schiebt die neue die alte zur
/// Seite, von rechts, wenn sie weiter rechts liegt. Mit [drag] folgen sie dem
/// Finger, auf der Seite selbst oder auf der Leiste.
class SlidingTabs extends StatefulWidget {
  const SlidingTabs(
      {super.key,
      required this.index,
      required this.builder,
      this.drag,
      this.onSelected});
  final int index;
  final Widget Function(int index) builder;
  final TabDrag? drag;
  final ValueChanged<int>? onSelected;

  @override
  State<SlidingTabs> createState() => _SlidingTabsState();
}

class _SlidingTabsState extends State<SlidingTabs>
    with SingleTickerProviderStateMixin {
  /// Zu sehen sind [_left] und [_right], 0 zeigt ganz die linke, 1 ganz die
  /// rechte. In Ruhe sind beide dieselbe Seite.
  late final _part = AnimationController(vsync: this);
  late int _left = widget.index;
  late int _right = widget.index;
  late int _target = widget.index;

  /// Beim Ziehen über mehrere Seiten bleiben alle bis zum Ende bestehen, sonst
  /// finge eine Seite beim Zurückziehen von vorne an.
  late final _kept = <int>{widget.index};

  /// Wo der Finger auf der Seite angefangen hat.
  int _from = 0;

  double get _at => _left + (_right - _left) * _part.value;

  @override
  void initState() {
    super.initState();
    widget.drag?.addListener(_onDrag);
  }

  @override
  void didUpdateWidget(SlidingTabs old) {
    super.didUpdateWidget(old);
    if (old.drag != widget.drag) {
      old.drag?.removeListener(_onDrag);
      widget.drag?.addListener(_onDrag);
    }
    if (widget.index == _target || widget.drag?.at != null) return;
    // Direkt hin, ohne die Seiten dazwischen.
    final from = _part.value < .5 ? _left : _right;
    _target = widget.index;
    if (_target != _left && _target != _right) {
      _left = min(from, _target);
      _right = max(from, _target);
      _kept.addAll([_left, _right]);
      _part.value = from == _left ? 0 : 1;
    }
    _settle(const Duration(milliseconds: 340), Curves.easeInOutCubic);
  }

  @override
  void dispose() {
    widget.drag?.removeListener(_onDrag);
    _part.dispose();
    super.dispose();
  }

  void _onDrag() {
    final at = widget.drag!.at;
    if (at == null) {
      final to = widget.drag!.to;
      setState(() {
        // Mit Schwung über die Nachbarseite hinaus: Sie macht Platz für das
        // Ziel, die andere bleibt, wo sie gerade ist.
        if (to > _right) _right = to;
        if (to < _left) _left = to;
        _kept.add(to);
        _target = to;
        _settle(const Duration(milliseconds: 300), Curves.easeOutCubic);
      });
      return;
    }
    if (_left == _right && at == _left) return;
    // Genau auf einer Seite bleibt das Paar, wie es ist.
    final left = _left < _right && _right - _left == 1 && at == _right
        ? _left
        : min(at.floor(), widget.drag!.count - 2);
    if (left != _left || left + 1 != _right) {
      setState(() {
        _left = left;
        _right = left + 1;
        _kept.addAll([_left, _right]);
      });
    }
    _part.value = at - _left;
  }

  /// Nur aus [setState] oder vor dem Bauen aufrufen.
  void _settle(Duration duration, Curve curve) {
    void rest() {
      _left = _right = _target;
      _kept
        ..clear()
        ..add(_target);
    }

    final end = _target == _left ? 0.0 : 1.0;
    if (motionOff(context) || _left == _right || _part.value == end) {
      _part.stop();
      rest();
      return;
    }
    _part.animateTo(end, duration: duration, curve: curve).then((_) {
      if (mounted) setState(rest);
    });
  }

  void _dragStart(DragStartDetails d) {
    // Noch unterwegs über mehrere Seiten: vom Ziel aus weiter.
    final at = _right - _left > 1 ? _target.toDouble() : _at;
    _from = at.round();
    widget.drag!.move(at);
  }

  void _dragUpdate(DragUpdateDetails d) {
    final at = widget.drag!.at;
    if (at == null) return;
    widget.drag!.move((at - d.primaryDelta! / context.size!.width)
        .clamp(_from - 1.0, _from + 1.0));
  }

  void _dragEnd(double velocity) {
    final drag = widget.drag!;
    final at = drag.at;
    if (at == null) return;
    // Ein Wisch reicht, sonst zählt, was mehr zu sehen ist.
    final to = velocity.abs() > 300
        ? (velocity < 0 ? at.ceil() : at.floor())
        : at.round();
    drag.release(to);
    if (to != widget.index) widget.onSelected?.call(to);
  }

  Widget _page(int i) {
    final shown = i == _left || i == _right;
    return KeyedSubtree(
      key: ValueKey(i),
      child: Offstage(
        offstage: !shown,
        child: TickerMode(
          enabled: shown,
          child: IgnorePointer(
            ignoring: i != _target,
            child: ExcludeSemantics(
              excluding: i != _target,
              child: AnimatedBuilder(
                animation: _part,
                builder: (context, child) => FractionalTranslation(
                    translation: Offset(
                        _left == _right
                            ? 0
                            : i == _left
                                ? -_part.value
                                : 1 - _part.value,
                        0),
                    child: child),
                child: RepaintBoundary(child: widget.builder(i)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [for (final i in _kept) _page(i)],
      ),
    );
    if (widget.drag == null) return pages;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      onHorizontalDragStart: _dragStart,
      onHorizontalDragUpdate: _dragUpdate,
      onHorizontalDragEnd: (d) => _dragEnd(d.velocity.pixelsPerSecond.dx),
      onHorizontalDragCancel: () => _dragEnd(0),
      child: pages,
    );
  }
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
