import 'package:flutter/widgets.dart';

import '../input/pointer_adapter.dart';
import 'label_fit.dart';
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
/// glow and the Key_Hint [releasedCaption] (`Press` + a `Space` keycap +
/// `or tap here` / `quick = dot · hold = dash`). Pressed: Ghost-light
/// fill, 5 px border, strong glow and the Key_Hint [pressedCaption]
/// (`Pressed` / `Release` + keycap + `to finish the symbol`) in
/// Text-on-ghost-light, so the state does not depend on colour alone. The
/// key's semantics (`Morse key`, `pressed` or `released`) do not change. No
/// ink, splash or animation. REQ-LOOK-37.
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

  /// The keycap text inside the Key_Hint: Space padded with a no-break
  /// space on each side, so the keycap outline clears the letters.
  /// REQ-LOOK-37.
  static const String keycap = '\u00A0Space\u00A0';

  /// Released Key_Hint before the keycap. REQ-LOOK-37.
  static const String releasedBefore = 'Press ';

  /// Released Key_Hint after the keycap; the line break stands for the
  /// first � separator of the requested text. REQ-LOOK-37.
  static const String releasedAfter =
      ' or tap here\nquick = dot \u00B7 hold = dash';

  /// Pressed Key_Hint before the keycap. REQ-LOOK-37.
  static const String pressedBefore = 'Pressed\nRelease ';

  /// Pressed Key_Hint after the keycap. REQ-LOOK-37.
  static const String pressedAfter = ' to finish\nthe symbol';

  /// The caption while the key is pressed, as plain text. REQ-A11Y-5,
  /// REQ-LOOKAMEND-4, REQ-LOOK-37.
  static const String pressedCaption = '$pressedBefore$keycap$pressedAfter';

  /// The caption while the key is released, as plain text. REQ-LOOK-10,
  /// REQ-LOOKAMEND-4, REQ-LOOK-37.
  static const String releasedCaption = '$releasedBefore$keycap$releasedAfter';

  /// Key_Hint font size before any scale-down. REQ-LOOK-37.
  static const double captionFontSize = 18;

  /// Width of the Key_Hint box as a share of the diameter; the hint scales
  /// down on its lines to fit it. REQ-LOOK-37.
  static const double captionWidthFactor = 0.72;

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

  /// The Key_Hint (V26): one `Text.rich` whose plain text is
  /// [OnScreenKey.releasedCaption] or [OnScreenKey.pressedCaption], with
  /// `Space` drawn as a keycap: bold, inside a 2 px rounded outline in the
  /// caption colour (a stroked `TextStyle.background`), so the key keeps
  /// exactly one `Text` and one `DecoratedBox` (V1). REQ-LOOK-10,
  /// REQ-LOOK-11, REQ-LOOK-27, REQ-LOOK-37.
  Widget _caption(BuildContext context, bool pressed) {
    final scaler = MediaQuery.textScalerOf(context);
    // Measured under the inherited DefaultTextStyle, as `Text` draws it.
    final inherited = DefaultTextStyle.of(context).style;
    final size = fittedSpanSize(
      spanAt: (s) =>
          TextSpan(style: inherited, children: [_captionSpan(pressed, s)]),
      size: OnScreenKey.captionFontSize,
      maxWidth: OnScreenKey.captionWidthFactor * widget.diameter,
      textScaler: scaler,
    );
    return Text.rich(_captionSpan(pressed, size), textAlign: TextAlign.center);
  }

  /// The Key_Hint span at font [size]: Inter 600 in the caption colour with
  /// line height 1.35, and the bold stroked keycap. REQ-LOOK-37.
  static TextSpan _captionSpan(bool pressed, double size) {
    final color = pressed ? SounderColors.onGhostLight : SounderColors.text;
    final keycapStyle = TextStyle(
      fontWeight: FontWeight.w700,
      background: Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
    return TextSpan(
      style: SounderType.body(
        size,
        FontWeight.w600,
        color,
      ).copyWith(height: 1.35),
      children: [
        TextSpan(
          text: pressed
              ? OnScreenKey.pressedBefore
              : OnScreenKey.releasedBefore,
        ),
        TextSpan(text: OnScreenKey.keycap, style: keycapStyle),
        TextSpan(
          text: pressed ? OnScreenKey.pressedAfter : OnScreenKey.releasedAfter,
        ),
      ],
    );
  }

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
              child: _caption(context, pressed),
            ),
          ),
        ),
      ),
    );
  }
}
