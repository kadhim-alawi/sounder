import 'package:flutter/widgets.dart';

import 'on_screen_key.dart';
import 'partial_display.dart';
import 'sounder_glow.dart';

/// The Morse_Key with its Partial_Sequence drawn inside it: a square box of
/// [diameter], centred in its column, with `SounderGlow.clearance` (32 px)
/// of clear space above and below so no text sits in the key's glow (V14).
///
/// The [PartialDisplay] is a sibling of the [OnScreenKey] in a `Stack`, not
/// a descendant, so the key keeps exactly one caption `Text` and its own
/// semantics. The display sits under an `IgnorePointer`, so every pointer
/// hit inside the square, centre included, reaches the key's `Listener`
/// (V4, REQ-A11Y-2). `IgnorePointer` keeps the display's semantics
/// (`Current letter`).
/// REQ-LOOK-4, REQ-LOOK-9, REQ-LOOK-27, REQ-A11Y-2.
class MorseKeyArea extends StatelessWidget {
  /// Creates the key area. REQ-LOOK-4, REQ-LOOK-9, REQ-LOOK-27.
  const MorseKeyArea({
    super.key,
    required this.diameter,
    required this.isPressed,
    required this.partialSequence,
    required this.onPress,
    required this.onRelease,
  });

  /// The Key_Diameter in logical pixels, from Screen_Metrics.
  /// REQ-LOOKAMEND-5.
  final double diameter;

  /// Whether the Live_Decoder reports the switch as pressed. Drives both the
  /// key look and the shape colour. REQ-KEY-8, REQ-LOOK-27.
  final bool isPressed;

  /// The Live_Decoder Partial_Sequence as `.` and `-`. REQ-KEY-10,
  /// REQ-LOOK-9.
  final String partialSequence;

  /// Called with the pointer-down timestamp. REQ-KEY-3.
  final ValueChanged<Duration> onPress;

  /// Called with the pointer-up or cancel timestamp. REQ-KEY-3.
  final ValueChanged<Duration> onRelease;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Glow clearance above and below the key. V14, REQ-LOOK-4.
      padding: const EdgeInsets.symmetric(vertical: SounderGlow.clearance),
      // Centred across the column; exactly the key's height, so the
      // clearance stays 32 px under any height constraint.
      child: Center(
        heightFactor: 1,
        child: SizedBox.square(
          dimension: diameter,
          child: Stack(
            children: [
              OnScreenKey(
                diameter: diameter,
                isPressed: isPressed,
                onPress: onPress,
                onRelease: onRelease,
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: PartialDisplay(
                    partialSequence: partialSequence,
                    isPressed: isPressed,
                    diameter: diameter,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
