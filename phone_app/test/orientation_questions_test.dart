import 'package:flutter_test/flutter_test.dart';
import 'package:myai_foundation/main.dart';

void main() {
  test('Foundation orientation contains all twenty questions', () {
    expect(orientationQuestions, hasLength(20));
  });

  test('curiosity question normalisation rejects empty or non-question output', () {
    expect(() => normalizeCuriosityQuestion('   '), throwsFormatException);
    expect(() => normalizeCuriosityQuestion('I am curious about that.'), throwsFormatException);
  });

  test('curiosity question normalisation trims model formatting', () {
    expect(normalizeCuriosityQuestion('  • What made that important?  '), 'What made that important?');
  });
}
