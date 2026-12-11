import 'package:flutter_test/flutter_test.dart';
import 'package:myai_foundation/main.dart';

void main() {
  test('orientation contains five open-ended questions', () {
    expect(orientationQuestions.length, 5);
    expect(orientationQuestions.every((q) => q.endsWith('?')), isTrue);
  });
}
