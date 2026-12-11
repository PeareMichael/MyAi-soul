import 'package:test/test.dart';
import 'package:myai_personality_generator/myai_personality_generator.dart';

void main() {
  test('session preserves the complete 1 + 20 + 20 orientation', () {
    final session = PersonalityGeneratorSession();
    session.submitPreliminaryAnswer('I value curiosity.');
    for (var i = 0; i < 20; i++) {
      session.submitOrientationAnswer('Orientation answer $i');
      session.setPendingCuriosityQuestion('What makes answer $i important?');
      session.submitCuriosityAnswer('Curiosity answer $i');
    }
    expect(session.stage, PersonalitySessionStage.personality);
    final source = session.buildSource();
    expect(source.totalQuestionCount, 41);
    expect(source.isComplete, isTrue);
    expect(source.curiosity.first.orientationIndex, 0);
    expect(source.curiosity.last.orientationIndex, 19);
  });

  test('session can be saved and resumed between orientation steps', () {
    final session = PersonalityGeneratorSession();
    session.submitPreliminaryAnswer('Reflection');
    session.submitOrientationAnswer('First answer');
    session.setPendingCuriosityQuestion('Why?');
    final restored = PersonalityGeneratorSession.fromJson(session.toJson());
    expect(restored.stage, PersonalitySessionStage.curiosity);
    restored.submitCuriosityAnswer('Because');
    expect(restored.curiosityExchanges.single.orientationIndex, 0);
    expect(restored.stage, PersonalitySessionStage.orientation);
  });


  test('legacy orientation answers resume by collecting missing curiosity pairs in order', () {
    final legacyAnswers = List<PersonalityAnswer>.generate(
      20,
      (index) => PersonalityAnswer(
        question: PersonalityGeneratorSession.orientationQuestions[index],
        answer: 'Legacy answer $index',
      ),
    );
    final session = PersonalityGeneratorSession(
      preliminaryAnswer: const PersonalityAnswer(
        question: 'Reflection',
        answer: 'Original reflection',
      ),
      orientationAnswers: legacyAnswers,
    );

    expect(session.stage, PersonalitySessionStage.curiosity);
    expect(session.curiosityExchanges, isEmpty);
    expect(session.buildCuriosityQuestionPrompt(), contains('Legacy answer 0'));

    for (var i = 0; i < 20; i++) {
      session.setPendingCuriosityQuestion('Why does answer $i matter?');
      session.submitCuriosityAnswer('Follow-up answer $i');
      if (i < 19) {
        expect(session.buildCuriosityQuestionPrompt(), contains('Legacy answer ${i + 1}'));
      }
    }

    expect(session.stage, PersonalitySessionStage.personality);
    expect(session.buildSource().totalQuestionCount, 41);
    expect(session.curiosityExchanges.first.orientationIndex, 0);
    expect(session.curiosityExchanges.last.orientationIndex, 19);
  });

  test('source JSON round trips as version 0.0.1', () {
    final session = PersonalityGeneratorSession();
    session.submitPreliminaryAnswer('Reflection');
    for (var i = 0; i < 20; i++) {
      session.submitOrientationAnswer('O$i');
      session.setPendingCuriosityQuestion('Q$i');
      session.submitCuriosityAnswer('C$i');
    }
    final source = session.buildSource();
    final restored = PersonalityGeneratorSource.fromJson(source.toJson());
    expect(restored.version, '0.0.1');
    expect(restored.totalQuestionCount, 41);
    expect(restored.allQuestionAnswers.length, 41);
  });

  test('initial prompt includes all 41 answers and is not a fixed personality', () {
    final session = PersonalityGeneratorSession();
    session.submitPreliminaryAnswer('Reflection');
    for (var i = 0; i < 20; i++) {
      session.submitOrientationAnswer('Orientation $i');
      session.setPendingCuriosityQuestion('Follow-up $i');
      session.submitCuriosityAnswer('Curiosity $i');
    }
    final prompt = const PersonalityGeneratorBuilder()
        .buildInitialCorePrompt(session.buildSource());
    expect(prompt, contains('Personality Generator 0.0.1'));
    expect(prompt, contains('Curiosity 19'));
    expect(prompt, contains('not a finished or fixed personality'));
  });

  test('evolution and memory prompts preserve source and uncertainty', () {
    const builder = PersonalityGeneratorBuilder();
    final evolution = builder.buildEvolutionPrompt(
      currentProfile: 'Profile',
      experienceInterpretation: 'Experience',
      relevantMemories: 'Memory',
      immutableSourceJson: 'Original source',
    );
    final memory = builder.buildMemoryInterpretationPrompt(
      currentProfile: 'Profile',
      topic: 'Topic',
      rawInformation: 'Raw information',
    );
    expect(evolution, contains('Do not overwrite'));
    expect(evolution, contains('Original source'));
    expect(memory, contains('before it is committed'));
  });
}
