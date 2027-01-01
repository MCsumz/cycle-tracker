import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Schließt die Tastatur, wenn neben das Textfeld getippt wird, auch auf einen
/// Knopf. Die Zifferntasten am iPhone haben keine Taste dafür, und Flutter macht
/// es von selbst nur mit einer Maus. Beim Scrollen bleibt sie offen.
///
/// Liegt im `builder` der `MaterialApp`, gilt also auch in Fenstern von unten.
class KeyboardDismisser extends StatefulWidget {
  const KeyboardDismisser({super.key, required this.child});
  final Widget child;

  @override
  State<KeyboardDismisser> createState() => _KeyboardDismisserState();
}

class _KeyboardDismisserState extends State<KeyboardDismisser> {
  final _down = _Down();
  late final _actions = <Type, Action<Intent>>{
    EditableTextTapOutsideIntent: _down,
    EditableTextTapUpOutsideIntent: _Up(_down),
  };

  @override
  Widget build(BuildContext context) =>
      Actions(actions: _actions, child: widget.child);
}

class _Down extends Action<EditableTextTapOutsideIntent> {
  Offset? at;

  @override
  Object? invoke(EditableTextTapOutsideIntent intent) {
    at = intent.pointerDownEvent.position;
    return callingAction?.invoke(intent);
  }
}

/// Erst wenn der Finger weg ist: Ohne Tastatur verschiebt sich die Seite, und ein
/// Knopf wäre nicht mehr dort, wo er gedrückt wurde.
class _Up extends Action<EditableTextTapUpOutsideIntent> {
  _Up(this.down);
  final _Down down;

  @override
  Object? invoke(EditableTextTapUpOutsideIntent intent) {
    final from = down.at;
    final to = intent.pointerUpEvent.position;
    if (from != null && (to - from).distance <= kTouchSlop) {
      intent.focusNode.unfocus();
    }
    return callingAction?.invoke(intent);
  }
}
