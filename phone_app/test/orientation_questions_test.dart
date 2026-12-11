import 'package:flutter_test/flutter_test.dart';
import 'package:myai_foundation/main.dart';

void main() {
  test('Foundation orientation contains all twenty questions', () {
    expect(orientationQuestions, hasLength(20));
  });
}
