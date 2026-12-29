import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'motion.dart';

/// Von oben nach unten ziehen startet [onSync] beim Loslassen. Anders als
/// beim RefreshIndicator zählt nicht, wie weit man darüber hinaus gezogen
/// hat: Ein Stück zurückschieben bricht immer gleich ab.
class PullToSync extends StatefulWidget {
  const PullToSync(
      {super.key,
      required this.onSync,
      required this.label,
      required this.builder});
  final Future<void> Function() onSync;

  /// Für die Sprachausgabe, während es läuft.
  final String label;

  /// Die Liste muss die übergebene [ScrollPhysics] verwenden.
  final Widget Function(BuildContext context, ScrollPhysics physics) builder;

  @override
  State<PullToSync> createState() => _PullToSyncState();
}

class _PullToSyncState extends State<PullToSync>
    with SingleTickerProviderStateMixin {
  // In Bildpunkten: so weit geht es, ab hier gilt es, darunter nicht mehr.
  static const _max = 130.0;
  static const _arm = 110.0;
  static const _disarm = 95.0;

  late final _pull = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 260));
  late final _physics = _PullPhysics(this);
  bool _fromTop = false;
  bool _armed = false;
  bool _running = false;

  /// Nimmt [delta] auf und gibt zurück, was für die Liste übrig bleibt.
  double _drag(double delta) {
    final before = _pull.value * _max;
    final after = (before + delta).clamp(0.0, _max);
    _pull.value = after / _max;
    if (!_armed && after >= _arm) {
      setState(() => _armed = true);
      HapticFeedback.mediumImpact();
    } else if (_armed && after < _disarm) {
      setState(() => _armed = false);
      HapticFeedback.selectionClick();
    }
    return delta > 0 ? 0 : delta - (after - before);
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (n is ScrollStartNotification) {
      _fromTop = n.dragDetails != null &&
          !_running &&
          n.metrics.pixels <= n.metrics.minScrollExtent;
    } else if (n is ScrollEndNotification && _fromTop) {
      _fromTop = false;
      if (_armed) {
        _sync();
      } else {
        _slideTo(0);
      }
    }
    return false;
  }

  void _slideTo(double v) {
    if (motionOff(context)) {
      _pull.value = v;
    } else if (_pull.value != v) {
      _pull.animateTo(v, curve: Curves.easeOutCubic);
    }
  }

  Future<void> _sync() async {
    setState(() {
      _armed = false;
      _running = true;
    });
    _slideTo(.7);
    try {
      await widget.onSync();
    } finally {
      if (mounted) {
        setState(() => _running = false);
        _slideTo(0);
      }
    }
  }

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRect(
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: widget.builder(context, _physics),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _pull,
                  builder: (context, _) => _pull.value == 0 && !_running
                      ? const SizedBox()
                      : Center(child: _badge(context)),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _badge(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final v = _pull.value;
    final fill = _armed ? scheme.primary : scheme.surfaceContainerHigh;
    final ink = _armed ? scheme.onPrimary : scheme.primary;
    return Transform.translate(
      offset: Offset(0, -50 + 80 * v),
      child: AnimatedScale(
        scale: _armed ? 1.12 : 1,
        duration: Duration(milliseconds: motionOff(context) ? 0 : 200),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: Duration(milliseconds: motionOff(context) ? 0 : 160),
          width: 44,
          height: 44,
          margin: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fill,
            boxShadow: [
              BoxShadow(
                color: _armed
                    ? scheme.primary.withValues(alpha: .55)
                    : Colors.black.withValues(alpha: .25),
                blurRadius: _armed ? 16 : 6,
              ),
            ],
          ),
          child: _running
              ? Padding(
                  padding: const EdgeInsets.all(11),
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, semanticsLabel: widget.label),
                )
              : Transform.rotate(
                  angle: v * 4.5,
                  child: Icon(Icons.sync,
                      color: ink.withValues(alpha: (v * 1.4).clamp(.2, 1.0))),
                ),
        ),
      ),
    );
  }
}

/// Oben am Rand geht das Ziehen in den Abgleich statt in die Liste, und beim
/// Zurückschieben zuerst wieder heraus.
class _PullPhysics extends AlwaysScrollableScrollPhysics {
  const _PullPhysics(this.pull, {super.parent});
  final _PullToSyncState pull;

  @override
  _PullPhysics applyTo(ScrollPhysics? ancestor) =>
      _PullPhysics(pull, parent: buildParent(ancestor));

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    final pulling = pull._pull.value > 0;
    if (pull._fromTop &&
        position.pixels <= position.minScrollExtent &&
        (offset > 0 || pulling)) {
      offset = pull._drag(offset);
      if (offset == 0) return 0;
    }
    return super.applyPhysicsToUserOffset(position, offset);
  }

  /// Beim Loslassen soll die Liste nicht auch noch weiterlaufen.
  @override
  Simulation? createBallisticSimulation(
          ScrollMetrics position, double velocity) =>
      pull._fromTop && pull._pull.value > 0 && !position.outOfRange
          ? null
          : super.createBallisticSimulation(position, velocity);
}
