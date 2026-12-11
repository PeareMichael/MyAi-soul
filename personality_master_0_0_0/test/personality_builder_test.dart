import 'dart:convert';

import 'package:myai_master_personality/myai_master_personality.dart';
import 'package:test/test.dart';

MasterPersonalitySource completeSource() => MasterPersonalitySource(
      preliminaryReflection: const PersonalityAnswer(
        question: 'What should I know before we begin?',
        answer: 'I value honesty and curiosity.',
      ),
      orientation: List.generate(
        20,
        (i) => PersonalityAnswer(
          question: 'Orientation question ${i + 1}',
          answer: 'Orientation answer ${i + 1}',
        ),
      ),
      curiosity: List.generate(
        20,
        (i) => CuriosityExchange(
          orientationIndex: i,
          question: 'Curiosity question ${i + 1}',
          answer: 'Curiosity answer ${i + 1}',
        ),
      ),
    );

void main() {
  group('Master Personality 0.0.0', () {
    test('requires the complete unified set of 41 Q&A pairs', () {
      final source = completeSource();
      expect(source.isComplete, isTrue);
      expect(source.totalQuestionCount, 41);
      expect(source.allQuestionAnswers, hasLength(41));
    });

    test('rejects missing curiosity answers', () {
      expect(
        () => MasterPersonalitySource(
          preliminaryReflection: const PersonalityAnswer(
            question: 'Preliminary',
            answer: 'Answer',
          ),
          orientation: completeSource().orientation,
          curiosity: completeSource().curiosity.take(19).toList(),
        ),
        throwsArgumentError,
      );
    });

    test('rejects curiosity exchanges that are out of sequence', () {
      final source = completeSource();
      final reordered = List<CuriosityExchange>.of(source.curiosity);
      final first = reordered[0];
      reordered[0] = reordered[1];
      reordered[1] = first;
      expect(
        () => MasterPersonalitySource(
          preliminaryReflection: source.preliminaryReflection,
          orientation: source.orientation,
          curiosity: reordered,
        ),
        throwsArgumentError,
      );
    });

    test('rejects a missing preliminary reflection', () {
      expect(
        () => MasterPersonalitySource(
          preliminaryReflection: const PersonalityAnswer(
            question: ' ',
            answer: ' ',
          ),
          orientation: completeSource().orientation,
          curiosity: completeSource().curiosity,
        ),
        throwsArgumentError,
      );
    });

    test('round-trips the original source data without loss', () {
      final source = completeSource();
      final decoded = MasterPersonalitySource.fromJson(
        jsonDecode(jsonEncode(source.toJson())) as Map<String, Object?>,
      );
      expect(decoded.toJson(), source.toJson());
    });

    test('prompt includes all three stages and the complete source', () {
      final source = completeSource();
      final prompt =
          const MasterPersonalityBuilder().buildInitialCorePrompt(source);
      expect(prompt, contains('preliminary reflection'));
      expect(prompt, contains('all 20 original orientation'));
      expect(prompt, contains('all 20 MyAI-generated curiosity'));
      expect(prompt, contains('Orientation answer 20'));
      expect(prompt, contains('Curiosity answer 20'));
    });

    test('exposes stable integration storage keys', () {
      expect(
        const MasterPersonalityBuilder().storageKeys['source'],
        'personality_source_data_0_0_0',
      );
    });
  });
}
