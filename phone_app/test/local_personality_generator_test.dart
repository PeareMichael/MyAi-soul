import 'package:flutter_test/flutter_test.dart';
import 'package:myai_foundation/personality/local_personality_generator.dart';
import 'package:myai_foundation/body/body_ports.dart';

void main() {
  test('Personality adapter exposes orientation through the injected port', () async {
    final generator = LocalPersonalityGenerator(
      orientationQuestions: const ['Question one?', 'Question two?'],
      saveReflection: (_) async {},
      saveOrientationAnswer: (_, __) async {},
      loadProfile: () async => 'A developing profile',
      createProfile: () async => 'A starting profile',
      refreshProfile: ({required recentConversation, required memories}) async =>
          'A refreshed profile',
    );

    final questions = await generator.loadOrientation();
    expect(questions.map((item) => item.index), [0, 1]);
    expect(questions.map((item) => item.prompt), ['Question one?', 'Question two?']);
    expect(await generator.loadDevelopingProfile(), 'A developing profile');
    expect(await generator.createStartingProfile(), 'A starting profile');
  });

  test('Personality adapter delegates saves and profile refresh', () async {
    String? reflection;
    (int, String)? answer;
    List<BodyChatMessage>? receivedConversation;
    List<BodyMemory>? receivedMemories;

    final generator = LocalPersonalityGenerator(
      orientationQuestions: const ['Question one?'],
      saveReflection: (value) async => reflection = value,
      saveOrientationAnswer: (index, value) async => answer = (index, value),
      loadProfile: () async => null,
      createProfile: () async => 'Created',
      refreshProfile: ({required recentConversation, required memories}) async {
        receivedConversation = recentConversation;
        receivedMemories = memories;
        return 'Refreshed';
      },
    );

    await generator.savePreOrientationReflection('My reflection');
    await generator.saveOrientationAnswer(0, 'My answer');
    final conversation = [const BodyChatMessage(role: 'user', content: 'Hello')];
    final memories = [
      BodyMemory(
        id: 7,
        topic: 'interest',
        content: 'Likes learning',
        createdAt: DateTime.utc(2026),
      ),
    ];
    final result = await generator.refreshDevelopingProfile(
      recentConversation: conversation,
      memories: memories,
    );

    expect(reflection, 'My reflection');
    expect(answer, (0, 'My answer'));
    expect(receivedConversation, conversation);
    expect(receivedMemories, memories);
    expect(result, 'Refreshed');
  });
}
