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


/// Records both the original user-supplied source and Personality's
/// interpretation. Legacy records explicitly indicate when source is absent.
class BodyMemoryProvenance {
  const BodyMemoryProvenance({
    required this.memoryType,
    required this.memoryId,
    required this.rawSource,
    required this.interpretedContent,
    required this.sourceStatus,
    required this.createdAt,
  });

  final String memoryType;
  final int memoryId;
  final String rawSource;
  final String interpretedContent;
  final String sourceStatus;
  final DateTime createdAt;

  bool get hasOriginalSource =>
      sourceStatus == 'available' && rawSource.trim().isNotEmpty;
}
