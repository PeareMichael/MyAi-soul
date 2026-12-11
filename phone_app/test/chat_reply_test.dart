import 'package:flutter_test/flutter_test.dart';
import '../lib/chat_reply.dart';

void main() {
  group('greetingReply', () {
    test('answers a plain hello', () {
      expect(greetingReply('Hello'), isNotNull);
      expect(greetingReply('hello!'), contains('Hello'));
    });

    test('does not intercept normal questions', () {
      expect(greetingReply('What is kindness?'), isNull);
    });
  });

  group('isGenericRefusal', () {
    test('detects the refusal seen in testing', () {
      expect(isGenericRefusal("I can't provide an answer to this."), isTrue);
    });

    test('allows a normal answer', () {
      expect(isGenericRefusal('Hello! Nice to hear from you.'), isFalse);
    });
  });
}
