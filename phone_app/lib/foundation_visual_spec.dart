import 'dart:ui' show Color;
import 'package:flutter/painting.dart' show EdgeInsets, TextStyle;

/// Locked visual contract copied from the approved Foundation 0.3.6 UI.
/// New versions should use these values for the existing chat surface.
abstract final class FoundationVisualSpec {
  static const Color background = Color(0xFF101923);
  static const Color accent = Color(0xFF71C7B2);
  static const Color inputFill = Color(0xFF1B2936);
  static const Color userBubble = Color(0xFF24443F);
  static const Color assistantBubble = Color(0xFF1B2936);

  static const double inputRadius = 14;
  static const double messageBubbleRadius = 16;
  static const double soulLineHeight = 92;
  static const double soulLineStrokeWidth = 2.4;

  static const EdgeInsets chatContentPadding =
      EdgeInsets.fromLTRB(18, 18, 18, 12);
  static const EdgeInsets composerPadding =
      EdgeInsets.fromLTRB(12, 6, 12, 10);

  static const TextStyle messageTextStyle =
      TextStyle(fontSize: 15, height: 1.4);
}
