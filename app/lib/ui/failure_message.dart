import 'package:flutter/material.dart';

import 'sounder_colors.dart';
import 'sounder_type.dart';

/// The Failure_Message text. REQ-FAIL-1.
const String failureMessageText =
    'No suggestions. Add letters or speak what you typed.';

/// The Failure_Message: static text in Inter 400 at 24 px, Text on Night,
/// in a live region, so screen readers announce it once when it appears.
/// It has no timer; the Key_Screen removes it only when the Sentence
/// changes or on the next Expand_Action (E22). REQ-FAIL-1, REQ-FAIL-2,
/// REQ-KEY-12, REQ-LOOK-24.
class FailureMessage extends StatelessWidget {
  /// Creates the Failure_Message. REQ-FAIL-1.
  const FailureMessage({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Text(
        failureMessageText,
        softWrap: true,
        style: SounderType.body(24, FontWeight.w400, SounderColors.text),
      ),
    );
  }
}
