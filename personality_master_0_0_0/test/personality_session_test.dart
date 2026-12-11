import 'dart:convert';

import 'package:myai_master_personality/myai_master_personality.dart';
import 'package:test/test.dart';

void main() {
  group('Master Personality orientation session', () {
    test('requires the preliminary reflection before orientation', () {
      final session = MasterPersonalitySession();
      expect(session.stage, PersonalitySessionStage.preliminaryReflection);
      expect(
        () => session.submitOrientationAnswer('Not yet'),
        throwsStateError,
      );
    });

    test('alternates orientation and one answer-specific curiosity exchange', () {
      final session = MasterPersonalitySession();
      session.submitPreliminaryAnswer('I value honest discussion.');
      for (var i = 0; i < 20; i++) {
        expect(session.stage, PersonalitySessionStage.orientation);
        session.submitOrientationAnswer('My answer ${i + 1}');
        expect(session.stage, PersonalitySessionStage.curiosity);
        expect(
          session.buildCuriosityQuestionPrompt(),
          contains('My answer ${i + 1}'),
        );
        session.setPendingCuriosityQuestion('Why does detail ${i + 1} matter?');
        session.submitCuriosityAnswer('My follow-up answer ${i + 1}');
      }
      expect(session.stage, PersonalitySessionStage.personality);
      expect(session.completedQuestionAnswerPairs, 41);
      expect(session.buildSource().totalQuestionCount, 41);
    });

    test('cannot create the master source early', () {
      final session = MasterPersonalitySession();
      session.submitPreliminaryAnswer('Reflection');
      expect(session.buildSource, throwsStateError);
    });

    test('restores a pending generated curiosity question after restart', () {
      final session = MasterPersonalitySession();
      session.submitPreliminaryAnswer('I like exploring ideas.');
      session.submitOrientationAnswer('I enjoy understanding how things work.');
      session.setPendingCuriosityQuestion('What part interests you most?');

      final restored = MasterPersonalitySession.fromJson(
        jsonDecode(jsonEncode(session.toJson())) as Map<String, Object?>,
      );
      expect(restored.stage, PersonalitySessionStage.curiosity);
      expect(
        restored.pendingCuriosityQuestion,
        'What part interests you most?',
      );
      restored.submitCuriosityAnswer('The unexpected connections.');
      expect(restored.curiosityExchanges, hasLength(1));
    });
  });
}
