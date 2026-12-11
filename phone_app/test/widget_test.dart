import 'package:flutter_test/flutter_test.dart';
import 'package:myai_foundation/main.dart';

void main() {
  test('orientation contains ten open-ended questions', () {
    expect(orientationQuestions.length, 10);
    expect(orientationQuestions.every((q) => q.endsWith('?')), isTrue);
  });
}
