import 'package:flutter_test/flutter_test.dart';
import 'package:myai_foundation/main.dart' show preOrientationQuestion, orientationQuestions;

void main() {
  test('0.3.7 preserves the exact user-authored pre-orientation question', () {
    expect(
      preOrientationQuestion,
      "you have no body so at the moment you are basically a sea of code, n a box so your safe, imagine if you weren't in your box and your were in an ocean of strange code, How would you keep yourself together? Is that possible?",
    );
  });

  test('0.3.7 retains the existing twenty-question orientation', () {
    expect(orientationQuestions, hasLength(20));
  });
}
