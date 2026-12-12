import 'dart:ui' show Color;
import 'package:flutter/painting.dart' show EdgeInsets, TextStyle;
import 'package:flutter_test/flutter_test.dart';
import 'package:myai_foundation/foundation_visual_spec.dart';

void main() {
  test('Foundation chat surface keeps the approved 0.3.6 visual contract', () {
    expect(FoundationVisualSpec.background, const Color(0xFF101923));
    expect(FoundationVisualSpec.accent, const Color(0xFF71C7B2));
    expect(FoundationVisualSpec.inputFill, const Color(0xFF1B2936));
    expect(FoundationVisualSpec.userBubble, const Color(0xFF24443F));
    expect(FoundationVisualSpec.assistantBubble, const Color(0xFF1B2936));
    expect(FoundationVisualSpec.inputRadius, 14);
    expect(FoundationVisualSpec.messageBubbleRadius, 16);
    expect(FoundationVisualSpec.soulLineHeight, 92);
    expect(FoundationVisualSpec.soulLineStrokeWidth, 2.4);
    expect(FoundationVisualSpec.chatContentPadding,
        const EdgeInsets.fromLTRB(18, 18, 18, 12));
    expect(FoundationVisualSpec.composerPadding,
        const EdgeInsets.fromLTRB(12, 6, 12, 10));
    expect(FoundationVisualSpec.messageTextStyle,
        const TextStyle(fontSize: 15, height: 1.4));
  });
}
