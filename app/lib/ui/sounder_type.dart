import 'package:flutter/painting.dart';

/// The Sounder type scale: Fraunces for display text, Inter for everything
/// else. Every style names its family, so widgets never rely on the theme
/// for fonts (REQ-FONT-2). Weight is set only through `fontWeight`, never a
/// `wght` variation, and `opsz` follows the font size (REQ-FONT-4,
/// visual-identity V15).
abstract final class SounderType {
  /// The display family, bundled as `Fraunces`. REQ-FONT-2.
  static const String serif = 'Fraunces';

  /// The body family, bundled as `Inter`. REQ-FONT-2.
  static const String sans = 'Inter';

  /// Fraunces at [size] and [weight] (500, 600 or 700) in [color], with
  /// Inter as the fallback for glyphs Fraunces lacks (□, ✓) and `opsz` set
  /// to [size] clamped to 9..144. REQ-FONT-2, REQ-FONT-3, REQ-FONT-4
  /// (visual-identity V11, V15).
  static TextStyle display(double size, FontWeight weight, Color color) {
    return TextStyle(
      fontFamily: serif,
      fontFamilyFallback: const [sans],
      fontSize: size,
      fontWeight: weight,
      color: color,
      fontVariations: [FontVariation('opsz', size.clamp(9, 144).toDouble())],
    );
  }

  /// Inter at [size] and [weight] (400 to 700) in [color], with `opsz` set
  /// to [size] clamped to 14..32. REQ-FONT-2, REQ-FONT-4 (visual-identity
  /// V15).
  static TextStyle body(double size, FontWeight weight, Color color) {
    return TextStyle(
      fontFamily: sans,
      fontSize: size,
      fontWeight: weight,
      color: color,
      fontVariations: [FontVariation('opsz', size.clamp(14, 32).toDouble())],
    );
  }
}
