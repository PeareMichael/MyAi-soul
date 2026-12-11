import 'package:flutter_test/flutter_test.dart';
import 'package:myai_personality_generator/myai_personality_generator.dart';

void main() {
  test('Foundation uses Personality Generator 0.0.1 with all 41 answers', () {
    final session = PersonalityGeneratorSession();
    session.submitPreliminaryAnswer('I value learning and curiosity.');
    for (var i = 0; i < 20; i++) {
      session.submitOrientationAnswer('Orientation answer $i');
      session.setPendingCuriosityQuestion('What led you to answer $i this way?');
      session.submitCuriosityAnswer('Curiosity answer $i');
    }

    final source = session.buildSource();
    expect(source.version, '0.0.1');
    expect(source.totalQuestionCount, 41);
    expect(source.allQuestionAnswers, hasLength(41));
    expect(source.curiosity.map((item) => item.orientationIndex),
        orderedEquals(List<int>.generate(20, (index) => index)));
  });

  test('41-answer source remains immutable after creation', () {
    final session = PersonalityGeneratorSession();
    session.submitPreliminaryAnswer('Reflection');
    for (var i = 0; i < 20; i++) {
      session.submitOrientationAnswer('O$i');
      session.setPendingCuriosityQuestion('Q$i');
      session.submitCuriosityAnswer('C$i');
    }
    final source = session.buildSource();
    expect(() => source.orientation.add(const PersonalityAnswer(
      question: 'new',
      answer: 'new',
    )), throwsUnsupportedError);
  });

  test('memory interpretation and evolution are explicit 0.0.1 stages', () {
    const generator = PersonalityGeneratorBuilder();
    final memoryPrompt = generator.buildMemoryInterpretationPrompt(
      currentProfile: 'Starting profile',
      topic: 'Learning',
      rawInformation: 'I want to learn astronomy.',
    );
    final evolutionPrompt = generator.buildEvolutionPrompt(
      currentProfile: 'Starting profile',
      experienceInterpretation: 'The user expressed interest in astronomy.',
      relevantMemories: 'Learning: User enjoys learning.',
      immutableSourceJson: 'Original 41-answer source',
    );
    expect(memoryPrompt, contains('before it is committed'));
    expect(evolutionPrompt, contains('Do not overwrite'));
    expect(evolutionPrompt, contains('Original 41-answer source'));
  });
}
