import 'package:flutter_test/flutter_test.dart';
import 'package:myai_foundation/main.dart';
import 'package:myai_foundation/chat_reply.dart';

void main() {
  test('orientation contains exactly twenty open-ended questions', () {
    expect(orientationQuestions.length, 20);
    expect(orientationQuestions.every((q) => q.endsWith('?')), isTrue);
  });

  test('curiosity question output rejects empty or non-question responses', () {
    expect(() => normalizeCuriosityQuestion('   '), throwsFormatException);
    expect(() => normalizeCuriosityQuestion('I am thinking about this.'), throwsFormatException);
  });

  test('curiosity question output trims model formatting', () {
    expect(
      normalizeCuriosityQuestion('  • What would you explore next?  '),
      'What would you explore next?',
    );
  });

  test('ordinary greetings receive a natural direct response', () {
    expect(greetingReply('hello'), isNotNull);
    expect(greetingReply('good morning'), isNotNull);
    expect(greetingReply('tell me about curiosity'), isNull);
  });

  test('generic refusal detector recognises known boilerplate', () {
    expect(isGenericRefusal("I can't provide an answer to that."), isTrue);
    expect(isGenericRefusal('That is an interesting question.'), isFalse);
  });
}
