import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Das Programm für [GlassBackdrop]. Bleibt null, wo das Handy es nicht kann
/// (ohne Impeller) oder bis es geladen ist.
class GlassShader {
  static final program = ValueNotifier<ui.FragmentProgram?>(null);

  /// Gibt es überhaupt flüssiges Glas auf diesem Gerät?
  static bool get supported => ui.ImageFilter.isShaderFilterSupported;

  static Future<void> load({void Function(Object error)? onError}) async {
    if (!supported || program.value != null) return;
    try {
      program.value = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
    } catch (e) {
      onError?.call(e);
    }
  }
}

/// Linse in der Leiste, relativ zu ihr.
typedef GlassLens = ({RRect shape, double lift});

/// Füllt seinen Platz mit dem, was dahinter liegt, durch Glas gesehen. Nur
/// ein Bild dahinter für die ganze Leiste, die Linse gehört dazu, das ist
/// der teure Teil.
class GlassBackdrop extends LeafRenderObjectWidget {
  const GlassBackdrop({
    super.key,
    required this.program,
    required this.radius,
    required this.lens,
    required this.repaint,
    required this.tint,
    required this.tintAmount,
    this.frost = 4,
  });

  final ui.FragmentProgram program;
  final double radius;
  final GlassLens Function(Size size) lens;
  final Listenable repaint;
  final Color tint;
  final double tintAmount;
  final double frost;

  @override
  RenderGlass createRenderObject(BuildContext context) =>
      RenderGlass(this, View.of(context).devicePixelRatio);

  @override
  void updateRenderObject(BuildContext context, RenderGlass renderObject) =>
      renderObject.update(this, View.of(context).devicePixelRatio);
}

class RenderGlass extends RenderBox {
  RenderGlass(this._config, this._dpr);

  GlassBackdrop _config;
  double _dpr;
  ui.FragmentShader? _shader;
  final _clip = LayerHandle<ClipRRectLayer>();
  final _backdrop = LayerHandle<BackdropFilterLayer>();

  void update(GlassBackdrop config, double dpr) {
    if (attached && config.repaint != _config.repaint) {
      _config.repaint.removeListener(markNeedsPaint);
      config.repaint.addListener(markNeedsPaint);
    }
    _config = config;
    _dpr = dpr;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _config.repaint.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _config.repaint.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _clip.layer = null;
    _backdrop.layer = null;
    _shader?.dispose();
    super.dispose();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    // Der Shader sieht den ganzen Bildschirm, also wo die Leiste dort liegt.
    final origin = localToGlobal(Offset.zero) * _dpr;
    final lens = _config.lens(size);
    final old = _shader;
    final s = _shader = _config.program.fragmentShader();
    var i = 2;
    void put(double v) => s.setFloat(i++, v);
    for (final v in [
      origin.dx,
      origin.dy,
      size.width * _dpr,
      size.height * _dpr,
      _config.radius * _dpr,
      origin.dx + lens.shape.left * _dpr,
      origin.dy + lens.shape.top * _dpr,
      lens.shape.width * _dpr,
      lens.shape.height * _dpr,
      lens.shape.tlRadiusX * _dpr,
      _dpr,
      lens.lift,
      _config.tint.r,
      _config.tint.g,
      _config.tint.b,
      _config.tintAmount,
      _config.frost,
    ]) {
      put(v);
    }
    _backdrop.layer ??= BackdropFilterLayer();
    _backdrop.layer!.filter = ui.ImageFilter.shader(s);
    final box = Offset.zero & size;
    _clip.layer = context.pushClipRRect(
      needsCompositing,
      offset,
      box,
      RRect.fromRectAndRadius(box, Radius.circular(_config.radius)),
      (context, offset) => context.pushLayer(
        _backdrop.layer!,
        // Fast unsichtbar, damit sicher etwas gemalt wird.
        (context, offset) => context.canvas
            .drawRect(offset & size, Paint()..color = const Color(0x01000000)),
        offset,
      ),
      oldLayer: _clip.layer,
    );
    // Das alte war schon im letzten Bild, das neue ersetzt es.
    old?.dispose();
  }
}
