import 'package:flutter_test/flutter_test.dart';
import 'package:myai_foundation/brain/foundation_brain_core.dart';
import 'package:myai_foundation/shared/module_data.dart';
import 'package:myai_personality_generator/myai_personality_generator.dart';

void main() {
  group('Personality Generator 0.0.1 integration', () {
    test('requires and preserves the full 41-answer source', () {
      final session = PersonalityGeneratorSession();
      session.submitPreliminaryAnswer('I hope we can explore ideas together.');
      for (var i = 0; i < 20; i++) {
        session.submitOrientationAnswer('Orientation answer $i');
        expect(session.stage, PersonalitySessionStage.curiosity);
        session.setPendingCuriosityQuestion('What made that interesting, $i?');
        session.submitCuriosityAnswer('Curiosity answer $i');
      }
      expect(session.stage, PersonalitySessionStage.personality);
      expect(session.completedQuestionAnswerPairs, 41);
      final source = session.buildSource();
      expect(source.isComplete, isTrue);
      expect(source.allQuestionAnswers, hasLength(41));
      expect(source.curiosity.first.orientationIndex, 0);
      expect(source.curiosity.last.orientationIndex, 19);
      expect(const PersonalityGeneratorBuilder().buildInitialCorePrompt(source), contains('complete source record below'));
    });

    test('session can resume with a pending curiosity question', () {
      final session = PersonalityGeneratorSession();
      session.submitPreliminaryAnswer('Starting reflection');
      session.submitOrientationAnswer('An orientation answer');
      session.setPendingCuriosityQuestion('What would you like to explore?');
      final restored = PersonalityGeneratorSession.fromJson(session.toJson());
      expect(restored.stage, PersonalitySessionStage.curiosity);
      expect(restored.pendingCuriosityQuestion, 'What would you like to explore?');
    });
  });

  test('Brain 0.0.1 retrieves relevant memories and prepares Personality-first memory prompts', () {
    const brain = FoundationBrainCore();
    expect(FoundationBrainCore.version, '0.0.1');
    final memories = [
      BodyMemory(id: 1, topic: 'Astronomy', content: 'I enjoy learning about distant galaxies.', createdAt: DateTime.utc(2026)),
      BodyMemory(id: 2, topic: 'Cooking', content: 'I like baking bread.', createdAt: DateTime.utc(2026)),
    ];
    final result = brain.retrieve(query: 'galaxies and astronomy', memories: memories);
    expect(result, hasLength(1));
    expect(result.single.id, 1);
    expect(brain.buildMemoryInterpretationPrompt(
      developingProfile: 'Curious and reflective',
      topic: 'Astronomy',
      rawInformation: 'I watched a documentary about galaxies.',
    ), contains('before it is committed'));
  });
}
