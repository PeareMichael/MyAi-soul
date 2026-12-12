import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:myai_foundation/brain/foundation_brain_core.dart';
import 'package:myai_foundation/brain/local_foundation_brain.dart';
import 'package:myai_foundation/shared/module_data.dart';

void main() {
  test('BrainPort initializes and returns a reply with retrieved memory context', () async {
    List<dynamic>? received;
    final brain = LocalFoundationBrain(
      generate: (messages, {maxTokens = 220}) async {
        received = messages;
        return 'A grounded local reply.';
      },
    );

    expect(await brain.status, BodyModuleStatus.disconnected);
    await brain.initialize();
    expect(await brain.status, BodyModuleStatus.ready);

    final replies = await brain.respond(
      conversation: const [
        BodyChatMessage(role: 'user', content: 'Tell me about my roofing work.'),
      ],
      userMessage: 'Tell me about my roofing work.',
      developingProfile: 'The user works in roofing.',
      memories: [
        BodyMemory(
          id: 1,
          topic: 'Work',
          content: 'The user works as a roofer.',
          createdAt: DateTime.utc(2026),
        ),
      ],
    ).toList();

    expect(replies, ['A grounded local reply.']);
    expect(received, isNotNull);
    expect(received!.first.content, contains('The user works as a roofer.'));
    expect(await brain.status, BodyModuleStatus.ready);

    await brain.dispose();
    expect(await brain.status, BodyModuleStatus.disconnected);
  });


  test('follow-up messages use recent user context for memory retrieval', () async {
    List<dynamic>? received;
    final brain = LocalFoundationBrain(
      generate: (messages, {maxTokens = 220}) async {
        received = messages;
        return 'Here is the context-aware reply.';
      },
    );
    await brain.initialize();

    await brain.respond(
      conversation: const [
        BodyChatMessage(role: 'user', content: 'I work as a roofer.'),
        BodyChatMessage(role: 'assistant', content: 'What sort of roofing do you do?'),
        BodyChatMessage(role: 'user', content: 'What about that?'),
      ],
      userMessage: 'What about that?',
      developingProfile: '',
      memories: [
        BodyMemory(
          id: 2,
          topic: 'Work',
          content: 'The user works as a roofer.',
          createdAt: DateTime.utc(2026),
        ),
      ],
    ).toList();

    expect(received, isNotNull);
    expect(received!.first.content, contains('The user works as a roofer.'));
    await brain.dispose();
  });

  test('an in-flight response cannot restore ready status after disposal', () async {
    final generation = Completer<String>();
    final brain = LocalFoundationBrain(
      generate: (messages, {maxTokens = 220}) => generation.future,
    );
    await brain.initialize();

    final response = brain.respond(
      conversation: const [],
      userMessage: 'What do you remember?',
      developingProfile: '',
      memories: const [],
    ).toList();

    // Allow the async generator to enter the injected model call.
    await Future<void>.delayed(Duration.zero);
    expect(await brain.status, BodyModuleStatus.busy);

    await brain.dispose();
    expect(await brain.status, BodyModuleStatus.disconnected);

    generation.complete('Late response');
    expect(await response, isEmpty);
    expect(await brain.status, BodyModuleStatus.disconnected);
  });

  test('a disposed Brain cannot be reinitialized or used for another response', () async {
    final brain = LocalFoundationBrain(
      generate: (messages, {maxTokens = 220}) async => 'reply',
    );
    await brain.initialize();
    await brain.dispose();

    await expectLater(brain.initialize(), throwsStateError);
    await expectLater(
      brain.respond(
        conversation: const [],
        userMessage: 'Hello',
        developingProfile: '',
        memories: const [],
      ).toList(),
      throwsStateError,
    );
    expect(await brain.status, BodyModuleStatus.disconnected);
  });


  test('a failing thinking listener cannot interrupt a Brain response', () async {
    final brain = LocalFoundationBrain(
      generate: (messages, {maxTokens = 220}) async => 'The reply still works.',
      onThinkingUpdate: (_) => throw StateError('UI listener failed'),
    );
    await brain.initialize();

    final replies = await brain.respond(
      conversation: const [],
      userMessage: 'Hello',
      developingProfile: '',
      memories: const [],
    ).toList();

    expect(replies, ['The reply still works.']);
    expect(await brain.status, BodyModuleStatus.ready);
    expect(brain.lastThinking?.activity, 'Response ready');
    await brain.dispose();
  });


  test('retrieved imagined memories are explicitly marked as fiction in the prompt', () {
    const core = FoundationBrainCore();
    final prompt = core.buildConversationSystemPrompt(
      developingProfile: '',
      relevantMemories: [
        BodyMemory(
          id: 9,
          topic: 'Story idea',
          content: 'IMAGINED MEMORY — FICTIONAL, NOT AN ACTUAL EVENT. A made-up adventure.',
          createdAt: DateTime.utc(2026),
        ),
      ],
    );
    expect(prompt, contains('IMAGINED / FICTIONAL MEMORY — NOT EVIDENCE OF A REAL EVENT'));
    expect(prompt, contains('treat it only as fiction'));
  });

  test('conversation prompt preserves unknown-answer and memory grounding rules', () {
    const core = FoundationBrainCore();
    final prompt = core.buildConversationSystemPrompt(
      developingProfile: '',
      relevantMemories: const [],
    );
    expect(prompt, contains('do not know from what they have taught'));
    expect(prompt, contains('ask one clear question'));
    expect(prompt, contains('Never claim an unsupported event actually happened'));
    expect(prompt, contains('IMAGINED MEMORY — FICTIONAL, NOT AN ACTUAL EVENT'));
  });
}
