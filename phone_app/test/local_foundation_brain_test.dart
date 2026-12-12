import 'package:flutter_test/flutter_test.dart';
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
}
