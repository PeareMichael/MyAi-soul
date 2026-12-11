enum BodyModuleStatus { disconnected, initializing, ready, busy, failed }

class BodyChatMessage {
  const BodyChatMessage({required this.role, required this.content});
  final String role;
  final String content;
}

class BodyOrientationQuestion {
  const BodyOrientationQuestion({required this.index, required this.prompt});
  final int index;
  final String prompt;
}

class BodyMemory {
  const BodyMemory({
    required this.id,
    required this.topic,
    required this.content,
    required this.createdAt,
  });
  final int id;
  final String topic;
  final String content;
  final DateTime createdAt;
}
