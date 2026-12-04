import 'package:flutter/widgets.dart';

import '../input/pointer_adapter.dart';
import 'sounder_colors.dart';
import 'sounder_glow.dart';
import 'sounder_type.dart';

/// The large on-screen switch, drawn as a round key. A pointer going down
/// calls [onPress]; the same pointer going up or being cancelled calls
/// [onRelease], wherever the pointer is by then. Both receive the event's
/// `PointerEvent.timeStamp`. The hit area is the whole bounding square of
/// the circle (visual-identity V4).
///
/// Released: radial Raised-to-Panel fill, 3 px Ghost-light border, soft
/// glow and the caption [releasedCaption]. Pressed: Ghost-light fill, 5 px
/// border, strong glow and the caption [pressedCaption] in Text-on-ghost-
/// light, so the state does not depend on colour alone. No ink, splash or
/// animation.
/// REQ-KEY-3, REQ-KEY-8, REQ-A11Y-1, REQ-A11Y-2, REQ-A11Y-5, REQ-KEY-12,
/// REQ-LOOK-10, REQ-LOOK-11, REQ-LOOK-27, REQ-LOOKAMEND-3, REQ-LOOKAMEND-4.
class OnScreenKey extends StatefulWidget {
  /// Creates the On_Screen_Key. REQ-KEY-3, REQ-KEY-8, REQ-LOOK-10.
  const OnScreenKey({
    super.key,
    required this.isPressed,
    required this.onPress,
    required this.onRelease,
    this.diameter = 340,
  });

  /// The minimum height of the key in logical pixels. REQ-A11Y-2.
  static const double minHeight = 160;

  /// The caption while the key is pressed. REQ-A11Y-5, REQ-LOOKAMEND-4.
  static const String pressedCaption = 'Pressed';

  /// The caption while the key is released. REQ-LOOK-10, REQ-LOOKAMEND-4.
  static const String releasedCaption = 'Tap for a dot\nHold for a dash';

  /// Whether the Live_Decoder reports the switch as pressed. REQ-KEY-8.
  final bool isPressed;

  /// Called with the pointer-down timestamp. REQ-KEY-3, REQ-KEY-4.
  final ValueChanged<Duration> onPress;

  /// Called with the pointer-up or cancel timestamp of the pressing
  /// pointer. REQ-KEY-3, REQ-KEY-4.
  final ValueChanged<Duration> onRelease;

  /// The diameter of the circle and the side of the square hit area, in
  /// logical pixels. REQ-LOOK-10, REQ-LOOKAMEND-5.
  final double diameter;

  @override
  State<OnScreenKey> createState() => _OnScreenKeyState();
}

class _OnScreenKeyState extends State<OnScreenKey> {
  final PointerAdapter _pointers = PointerAdapter();

  void _down(PointerDownEvent event) {
    if (_pointers.down(event.pointer)) widget.onPress(event.timeStamp);
  }

  void _end(PointerEvent event) {
    if (_pointers.end(event.pointer)) widget.onRelease(event.timeStamp);
  }

  /// Released and pressed looks. REQ-LOOK-10, REQ-LOOK-11, REQ-A11Y-5.
  static const BoxDecoration _released = BoxDecoration(
    shape: BoxShape.circle,
    gradient: RadialGradient(
      colors: [SounderColors.raised, SounderColors.panel],
    ),
    border: Border.fromBorderSide(
      BorderSide(color: SounderColors.ghostLight, width: 3),
    ),
  );

  static const BoxDecoration _pressed = BoxDecoration(
    shape: BoxShape.circle,
    color: SounderColors.ghostLight,
    border: Border.fromBorderSide(
      BorderSide(color: SounderColors.ghostLight, width: 5),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final pressed = widget.isPressed;
    final decoration = (pressed ? _pressed : _released).copyWith(
      boxShadow: [
        (pressed ? SounderGlow.keyPressed : SounderGlow.keyReleased).shadow,
      ],
    );
    return Semantics(
      container: true,
      button: true,
      label: 'Morse key',
      value: pressed ? 'pressed' : 'released',
      excludeSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerUp: _end,
        onPointerCancel: _end,
        child: SizedBox.square(
          dimension: widget.diameter,
          child: DecoratedBox(
            decoration: decoration,
            child: Align(
              alignment: const Alignment(0, 0.55),
              child: Text(
                pressed
                    ? OnScreenKey.pressedCaption
                    : OnScreenKey.releasedCaption,
                textAlign: TextAlign.center,
                style: SounderType.body(
                  22,
                  FontWeight.w600,
                  pressed ? SounderColors.onGhostLight : SounderColors.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
