import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';

import 'motion.dart';

/// Ein Symbol auf seiner eigenen kräftigen Farbe, damit man die Gruppen schnell
/// unterscheidet. Rot und Grün gehören den Tagen und kommen hier nicht vor.
class IconChip extends StatelessWidget {
  const IconChip(this.icon, this.color, {super.key});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 21, color: Colors.white),
      );
}

/// Eine Gruppe von Einstellungen in einer eigenen Karte, geschlossen, bis man
/// sie öffnet. So bleibt die Seite überschaubar.
///
/// Der Inhalt entsteht, sobald die Seite ruht, eine Gruppe je Bild, spätestens
/// wenn der Finger aufliegt. Beim Öffnen muss er sich also nur noch bewegen, und
/// er bleibt danach erhalten. Auf dem Weg lässt sich jederzeit umkehren.
class SettingsGroup extends StatefulWidget {
  const SettingsGroup({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
    this.badge = false,
    required this.children,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;

  /// Ein Punkt am Symbol: Darin gibt es etwas Neues.
  final bool badge;
  final List<Widget> children;

  @override
  State<SettingsGroup> createState() => _SettingsGroupState();
}

class _SettingsGroupState extends State<SettingsGroup>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  /// Kommt zur Ruhe, ohne zu schwingen.
  static final _spring = SpringDescription.withDurationAndBounce(
      duration: const Duration(milliseconds: 440));

  /// Den letzten Rest sieht niemand, er würde das Handy nur beschäftigen.
  static const _near = Tolerance(distance: 0.002, velocity: 0.02);

  bool _open = false;
  bool _built = false;
  late final _size = AnimationController(vsync: this)
    ..addStatusListener((_) => setState(() {}));

  /// Sonst vergäße die Liste, dass sie offen ist, sobald man weiterscrollt, und
  /// baute beim Zurückscrollen alles neu.
  @override
  bool get wantKeepAlive => _built;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _prepare();
  }

  void _prepare() {
    if (_built) return;
    final frames = SchedulerBinding.instance;
    frames.addPostFrameCallback((_) {
      if (!mounted || _built) return;
      // Es bewegt sich etwas, oder eine andere Gruppe ist dran: danach.
      if (frames.hasScheduledFrame) return _prepare();
      setState(() => _built = true);
      updateKeepAlive();
    });
  }

  @override
  void dispose() {
    _size.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      _open = !_open;
      _built = true;
    });
    updateKeepAlive();
    final to = _open ? 1.0 : 0.0;
    if (motionOff(context)) {
      _size.value = to;
      return;
    }
    final way = SpringSimulation(_spring, _size.value, to, _size.velocity,
        snapToEnd: true, tolerance: _near);
    _open ? _size.animateWith(way) : _size.animateBackWith(way);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final closed = _size.isDismissed;
    final shape = theme.cardTheme.shape!;
    // Für sich gezeichnet: Öffnet sich eine, rücken die anderen nur weiter.
    return RepaintBoundary(
      child: Material(
        color: theme.cardTheme.color,
        shape: shape,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              expanded: _open,
              child: Listener(
                onPointerDown:
                    _built ? null : (_) => setState(() => _built = true),
                child: ListTile(
                  // Statt die ganze Karte zu beschneiden. Ohne Rand, den hat
                  // schon die Karte.
                  shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(20))),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  leading: Badge(
                    isLabelVisible: widget.badge,
                    child: IconChip(widget.icon, widget.color),
                  ),
                  title: Text(widget.title, style: theme.textTheme.titleMedium),
                  subtitle: switch (widget.subtitle) {
                    final text? => Text(text),
                    null => null,
                  },
                  trailing: RotationTransition(
                    turns: _size.drive(Tween(begin: 0, end: 0.5)),
                    child: const Icon(Icons.expand_more),
                  ),
                  onTap: _toggle,
                ),
              ),
            ),
            if (_built)
              Offstage(
                offstage: closed,
                child: TickerMode(
                  enabled: !closed,
                  child: AnimatedBuilder(
                    animation: _size,
                    builder: (context, child) => ClipRect(
                      clipBehavior:
                          _size.isCompleted ? Clip.none : Clip.hardEdge,
                      child: Align(
                        alignment: Alignment.topCenter,
                        heightFactor: _size.value,
                        child: child,
                      ),
                    ),
                    // Einmal gezeichnet, dann nur noch bewegt.
                    child: RepaintBoundary(
                      child: Material(
                        type: MaterialType.transparency,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: widget.children,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
