import 'package:flutter_test/flutter_test.dart';
import 'package:myai_foundation/body/body_ports.dart';

void main() {
  test('BODY module status and display data are independent value types', () {
    expect(BodyModuleStatus.disconnected, isNot(BodyModuleStatus.ready));
    const message = BodyChatMessage(role: 'assistant', content: 'Hello');
    const question = BodyOrientationQuestion(index: 0, prompt: 'What matters to you?');
    const memory = BodyMemory(
      id: 1,
      topic: 'general',
      content: 'A saved note',
      createdAt: DateTime.utc(2026, 1, 1),
    );

    expect(message.role, 'assistant');
    expect(question.index, 0);
    expect(memory.content, 'A saved note');
  });
}
