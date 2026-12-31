import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'liquid_glass.dart';
import 'motion.dart';

/// Eine Seite in der [GlassBar]. Mit [badge] bekommt sie einen Punkt, der
/// Text ist für die Sprachausgabe.
typedef GlassTab = ({
  IconData icon,
  IconData selected,
  String label,
  String? badge
});

/// Leiste aus Glas über dem Inhalt. Die Linse zeigt die gewählte Seite, sie
/// lässt sich mit dem Finger verschieben und fließt sonst weich dorthin.
class GlassBar extends StatefulWidget {
  const GlassBar(
      {super.key,
      required this.tabs,
      required this.index,
      required this.onSelected,
      this.drag,
      this.glass = true});

  /// Durchsichtig wie Glas, wo das Handy es kann. Sonst deckend.
  final bool glass;

  /// Damit sich die Seiten mit der Linse bewegen und umgekehrt.
  final TabDrag? drag;
  final List<GlassTab> tabs;
  final int index;
  final ValueChanged<int> onSelected;

  @override
  State<GlassBar> createState() => _GlassBarState();
}

const _height = 64.0;
const _inset = 4.0;

class _GlassBarState extends State<GlassBar>
    with SingleTickerProviderStateMixin {
  late final _lens = _Lens(widget.index.toDouble(), widget.tabs.length);
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  /// Breite einer Seite in Bildpunkten.
  double _width = 1;

  /// Abstand der Linse vom Finger beim Anfassen, verschwindet beim Ziehen.
  double _grab = 0;
  int _near = 0;

  int get _end => widget.tabs.length - 1;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    _listen(widget.drag);
    _lens.addListener(() {
      if (_lens.held) widget.drag?.move(_lens.center);
    });
  }

  void _listen(TabDrag? drag) {
    drag?.addListener(_onDrag);
    drag?.passing.addListener(_onPassing);
  }

  void _unlisten(TabDrag? drag) {
    drag?.removeListener(_onDrag);
    drag?.passing.removeListener(_onPassing);
  }

  /// Die Seiten ziehen vorbei, die Linse im selben Tempo.
  void _onPassing() {
    final drag = widget.drag!;
    if (_lens.held || drag.at != null) return;
    final at = drag.passing.value;
    _lens
      ..follows = at != null
      ..target = at ?? widget.index.toDouble();
    _move();
  }

  /// Der Finger verschiebt die Seite, die Linse geht mit.
  void _onDrag() {
    if (_lens.held) return;
    final drag = widget.drag!;
    _lens
      ..follows = drag.at != null
      ..target = drag.at ?? drag.to.toDouble();
    _move();
  }

  ModalRoute<Object?>? _route;

  /// Gleitet die Seite gerade weg oder herein, stimmt die Lage für das Glas
  /// nicht, dann ist es solange deckend.
  bool _moving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route == _route) return;
    _route?.animation?.removeStatusListener(_onRoute);
    _route?.secondaryAnimation?.removeStatusListener(_onRoute);
    _route = route;
    route?.animation?.addStatusListener(_onRoute);
    route?.secondaryAnimation?.addStatusListener(_onRoute);
    _moving = _routeMoving;
  }

  bool get _routeMoving {
    final route = _route;
    if (route == null) return false;
    return !(route.animation?.isCompleted ?? true) ||
        !(route.secondaryAnimation?.isDismissed ?? true);
  }

  void _onRoute(AnimationStatus _) {
    final moving = _routeMoving;
    if (moving != _moving) setState(() => _moving = moving);
  }

  @override
  void didUpdateWidget(GlassBar old) {
    super.didUpdateWidget(old);
    if (old.drag != widget.drag) {
      _unlisten(old.drag);
      _listen(widget.drag);
    }
    if (old.index != widget.index && !_lens.held) {
      final drag = widget.drag;
      final along = drag != null &&
          !motionOff(context) &&
          drag.passesOthers(widget.index);
      // Von Anfang an mit den Seiten: Allein losgeschickt sprang sie vor und
      // wurde ein Bild später zurückgeholt.
      _lens
        ..follows = along
        ..target = along ? drag.pages! : widget.index.toDouble();
      _move();
    }
  }

  @override
  void dispose() {
    _route?.animation?.removeStatusListener(_onRoute);
    _route?.secondaryAnimation?.removeStatusListener(_onRoute);
    _unlisten(widget.drag);
    _ticker.dispose();
    _lens.dispose();
    super.dispose();
  }

  void _move() {
    if (motionOff(context)) {
      _lens.jump();
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration now) {
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (_lens.advance(min(dt, .05))) _ticker.stop();
  }

  void _press(bool down) {
    _lens.pressed = down;
    _move();
  }

  void _select(int i) {
    if (i != widget.index) widget.onSelected(i);
  }

  double _under(Offset p) => (p.dx - _inset) / _width - .5;

  void _dragStart(DragStartDetails d) {
    _lens
      ..follows = false
      ..held = true;
    _grab = _lens.center - _under(d.localPosition);
    _near = _lens.center.round().clamp(0, _end);
  }

  void _dragUpdate(DragUpdateDetails d) {
    _grab *= .85;
    _lens.target =
        (_under(d.localPosition) + _grab).clamp(-.1, _end + .1).toDouble();
    final near = _lens.target.round().clamp(0, _end);
    if (near != _near) {
      _near = near;
      HapticFeedback.selectionClick();
    }
    _move();
  }

  void _dragEnd(double velocity) {
    _lens.held = false;
    final to = (_lens.target + velocity / _width * .08).round().clamp(0, _end);
    _lens.target = to.toDouble();
    widget.drag?.release(to);
    _press(false);
    _select(to);
  }

  void _dragCancel() {
    _lens
      ..held = false
      ..target = widget.index.toDouble();
    widget.drag?.release(widget.index);
    _press(false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final safe = MediaQuery.viewPaddingOf(context).bottom;
    final bottom =
        max(12.0, theme.platform == TargetPlatform.iOS ? safe - 12 : safe + 6);
    final page = theme.scaffoldBackgroundColor;
    return ValueListenableBuilder(
      valueListenable: GlassShader.program,
      builder: (context, program, _) {
        final glass = widget.glass &&
            program != null &&
            !_moving &&
            !MediaQuery.highContrastOf(context);
        return _bar(theme, scheme, dark, bottom, page, glass ? program : null);
      },
    );
  }

  Widget _bar(ThemeData theme, ColorScheme scheme, bool dark, double bottom,
      Color page, FragmentProgram? program) {
    return Stack(children: [
      // Der Inhalt läuft zum Rand hin aus.
      Positioned.fill(
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  page.withValues(alpha: 0),
                  page.withValues(alpha: program == null ? .9 : .5)
                ],
              ),
            ),
          ),
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(16, 10, 16, bottom),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SizedBox(
              height: _height,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: LayoutBuilder(builder: (context, box) {
                  _width = (box.maxWidth - 2 * _inset) / widget.tabs.length;
                  return Listener(
                    onPointerDown: (_) => _press(true),
                    onPointerUp: (_) => _press(false),
                    onPointerCancel: (_) => _press(false),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      excludeFromSemantics: true,
                      onTapUp: (d) {
                        final i = _under(d.localPosition).round();
                        if (i != widget.index) HapticFeedback.selectionClick();
                        _select(i.clamp(0, _end));
                      },
                      onHorizontalDragStart: _dragStart,
                      onHorizontalDragUpdate: _dragUpdate,
                      onHorizontalDragEnd: (d) =>
                          _dragEnd(d.velocity.pixelsPerSecond.dx),
                      onHorizontalDragCancel: _dragCancel,
                      child: RepaintBoundary(
                          child: _glass(scheme, dark,
                              program: program,
                              blurred: theme.platform == TargetPlatform.iOS)),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    ]);
  }

  BoxDecoration _tint(Color accent, bool dark, double inDark, double inLight) =>
      BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? [
                  Color.lerp(const Color(0xFF403C3E), accent, .05)!
                      .withValues(alpha: inDark),
                  Color.lerp(const Color(0xFF252223), accent, .03)!
                      .withValues(alpha: inDark),
                ]
              : [
                  Colors.white.withValues(alpha: inLight),
                  Color.lerp(Colors.white, accent, .07)!
                      .withValues(alpha: inLight),
                ],
        ),
      );

  /// Die echte Unschärfe dahinter berechnet das Handy bei jedem Bild neu, das
  /// macht viele Android-Handys langsam. Dort scheint nichts durch.
  Widget _glass(ColorScheme scheme, bool dark,
      {required bool blurred, FragmentProgram? program}) {
    const radius = BorderRadius.all(Radius.circular(_height / 2));
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? .5 : .16),
                blurRadius: 22,
                offset: const Offset(0, 6),
                blurStyle: BlurStyle.outer,
              ),
            ],
          ),
        ),
        if (program != null)
          GlassBackdrop(
            program: program,
            radius: _height / 2,
            repaint: _lens,
            lens: (size) => (shape: _lens.shape(size), lift: _lens.lift),
            tint: dark
                ? Color.lerp(const Color(0xFF221E20), scheme.primary, .05)!
                : Color.lerp(Colors.white, scheme.primary, .05)!,
            tintAmount: dark ? .5 : .42,
          )
        else if (blurred)
          ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: DecoratedBox(
                  decoration: _tint(scheme.primary, dark, .62, .7)),
            ),
          )
        else
          DecoratedBox(
              decoration: _tint(scheme.primary, dark, 1, 1)
                  .copyWith(borderRadius: radius)),
        CustomPaint(painter: _RimPainter(dark)),
        // Unter der Linse steht nichts, dort zeigt sie es selbst.
        ClipPath(
          clipper: _LensClip(_lens, outside: true),
          child: _row(
              program == null ? scheme.onSurfaceVariant : scheme.onSurface,
              inLens: false),
        ),
        IgnorePointer(
          child: ExcludeSemantics(
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                CustomPaint(
                    painter: _LensPainter(_lens, scheme.primary, dark,
                        clear: program != null)),
                ClipPath(
                  clipper: _LensClip(_lens),
                  child: AnimatedBuilder(
                    animation: _lens,
                    builder: (context, child) => Transform.scale(
                      scale: 1.05 + .1 * _lens.lift,
                      origin: Offset(
                          (_lens.center + .5 - widget.tabs.length / 2) * _width,
                          0),
                      child: child,
                    ),
                    child: _row(scheme.primary, inLens: true),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(Color color, {required bool inLens}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: _inset),
        child: Row(children: [
          for (final (i, tab) in widget.tabs.indexed)
            Expanded(
              child: inLens
                  ? _cell(tab, color, inLens: true)
                  : Semantics(
                      container: true,
                      button: true,
                      inMutuallyExclusiveGroup: true,
                      selected: i == widget.index,
                      label: [tab.label, if (tab.badge != null) tab.badge]
                          .join(', '),
                      excludeSemantics: true,
                      onTap: () => _select(i),
                      child: _cell(tab, color, inLens: false),
                    ),
            ),
        ]),
      );

  /// In der Linse stehen Symbol und Beschriftung ein zweites Mal, gleich
  /// angeordnet, aber gefüllt und in Farbe.
  Widget _cell(GlassTab tab, Color color, {required bool inLens}) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
        color: color, fontWeight: FontWeight.w600, letterSpacing: .1);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Badge(
          isLabelVisible: tab.badge != null,
          smallSize: 9,
          backgroundColor: Theme.of(context).colorScheme.primary,
          child: Icon(inLens ? tab.selected : tab.icon, size: 24, color: color),
        ),
        const SizedBox(height: 2),
        if (inLens)
          RichText(
              text: TextSpan(text: tab.label, style: style),
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 1,
              overflow: TextOverflow.ellipsis)
        else
          Text(tab.label,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
      ],
    );
  }
}

/// Die Linse als Tropfen: Linker und rechter Rand hängen an je einer Feder.
/// Der vordere zieht schneller, dadurch streckt sie sich unterwegs und läuft
/// am Ziel wieder zusammen. Es gibt nur diese eine Bewegung, auch beim
/// Ziehen mit dem Finger, daher nie einen Sprung.
class _Lens extends ChangeNotifier {
  _Lens(this.target, this.count)
      : left = target,
        right = target + 1;

  final int count;

  /// Ränder in Seiten, von links gezählt.
  double left;
  double right;
  double _vLeft = 0;
  double _vRight = 0;

  /// 0 liegt auf, 1 vom Finger angehoben.
  double lift = 0;
  double _vLift = 0;

  double target;
  bool held = false;
  bool pressed = false;

  /// Hängt an einer Seite unter dem Finger, daher straffer.
  bool follows = false;

  double get center => (left + right - 1) / 2;

  void jump() {
    left = target;
    right = target + 1;
    lift = _vLeft = _vRight = _vLift = 0;
    notifyListeners();
  }

  /// Gibt true zurück, wenn alles zur Ruhe gekommen ist.
  bool advance(double dt) {
    final steps = max(1, (dt * 240).ceil());
    final h = dt / steps;
    for (var i = 0; i < steps; i++) {
      final toRight = target >= center;
      final tight = held || follows;
      final lead = tight ? 900.0 : 300.0;
      final trail = tight ? 520.0 : 150.0;
      double pull(double x, double v, double to, double k, double damping) =>
          k * (to - x) - 2 * damping * sqrt(k) * v;
      _vLeft += h * pull(left, _vLeft, target, toRight ? trail : lead, .92);
      _vRight +=
          h * pull(right, _vRight, target + 1, toRight ? lead : trail, .92);
      _vLift += h * pull(lift, _vLift, pressed || held ? 1 : 0, 260, .9);
      left += h * _vLeft;
      right += h * _vRight;
      lift += h * _vLift;
    }
    final still = !held &&
        !pressed &&
        (left - target).abs() < .001 &&
        (right - target - 1).abs() < .001 &&
        lift.abs() < .002 &&
        _vLeft.abs() < .01 &&
        _vRight.abs() < .01 &&
        _vLift.abs() < .01;
    if (still) {
      jump();
    } else {
      notifyListeners();
    }
    return still;
  }

  RRect shape(Size size) {
    final w = (size.width - 2 * _inset) / count;
    final up = lift.clamp(0.0, 1.2);
    final squash = ((right - left - 1).abs() * 5).clamp(0.0, 7.0);
    final box = Rect.fromLTRB(
      _inset + left * w - 3 * up,
      _inset - 5 * up + squash,
      _inset + right * w + 3 * up,
      size.height - _inset + 5 * up - squash,
    );
    return RRect.fromRectAndRadius(box, Radius.circular(box.height / 2));
  }
}

class _LensClip extends CustomClipper<Path> {
  _LensClip(this.lens, {this.outside = false}) : super(reclip: lens);
  final _Lens lens;
  final bool outside;

  @override
  Path getClip(Size size) {
    final path = Path()..addRRect(lens.shape(size));
    return outside
        ? (path
          ..addRect((Offset.zero & size).inflate(20))
          ..fillType = PathFillType.evenOdd)
        : path;
  }

  @override
  bool shouldReclip(_LensClip old) => old.lens != lens;
}

Paint _rim(Rect box, bool dark, double strength) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = 1.2
  ..shader = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      for (final a in dark ? const [.5, .1, .06, .3] : const [1.0, .5, .3, .9])
        Colors.white.withValues(alpha: min(1, a * strength)),
    ],
    stops: const [0, .35, .65, 1],
  ).createShader(box);

/// Lichtkante der Leiste.
class _RimPainter extends CustomPainter {
  _RimPainter(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(.6);
    canvas.drawRRect(
        RRect.fromRectAndRadius(box, Radius.circular(box.height / 2)),
        _rim(box, dark, .8));
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.dark != dark;
}

class _LensPainter extends CustomPainter {
  _LensPainter(this.lens, this.color, this.dark, {this.clear = false})
      : super(repaint: lens);
  final _Lens lens;
  final Color color;
  final bool dark;

  /// Auf Glas: selbst durchsichtiger, das Glas darunter vergrößert schon.
  final bool clear;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = lens.shape(size);
    final box = shape.outerRect;
    final up = lens.lift.clamp(0.0, 1.0);
    canvas
      ..drawRRect(
          shape,
          Paint()
            ..color = color.withValues(alpha: .22 + .28 * up)
            ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 9))
      ..drawRRect(
          shape,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: dark
                  ? [
                      Colors.white.withValues(alpha: clear ? .12 : .2),
                      color.withValues(alpha: clear ? .16 : .14),
                    ]
                  : [
                      Colors.white.withValues(alpha: clear ? .5 : .9),
                      color.withValues(alpha: clear ? .12 : .16),
                    ],
            ).createShader(box))
      ..drawRRect(shape.deflate(.6), _rim(box, dark, 1.2));
  }

  @override
  bool shouldRepaint(_LensPainter old) =>
      old.lens != lens ||
      old.color != color ||
      old.dark != dark ||
      old.clear != clear;
}
