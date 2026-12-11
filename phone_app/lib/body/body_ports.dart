/// Stable connection points between the Foundation BODY and its independent modules.
///
/// The BODY owns presentation, navigation, user input controls, and rendering.
/// It does not own language-model inference or personality formation.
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

/// Brain module: language understanding, response generation, and memory retrieval.
abstract interface class BrainPort {
  Future<BodyModuleStatus> get status;
  Future<void> initialize();
  Stream<String> respond({
    required List<BodyChatMessage> conversation,
    required String userMessage,
    required String developingProfile,
    required List<BodyMemory> memories,
  });
  Future<void> dispose();
}

/// Personality Generator module: orientation and evolving personality profile.
///
/// It receives the user's reflection/orientation answers and produces a profile.
/// The BODY only displays questions, collects answers, and displays the result.
abstract interface class PersonalityGeneratorPort {
  Future<List<BodyOrientationQuestion>> loadOrientation();
  Future<void> savePreOrientationReflection(String answer);
  Future<void> saveOrientationAnswer(int index, String answer);
  Future<String?> loadDevelopingProfile();
  Future<String> createStartingProfile();
  Future<String> refreshDevelopingProfile({
    required List<BodyChatMessage> recentConversation,
    required List<BodyMemory> memories,
  });
}

/// Persistence is a port so the BODY can be connected to the Brain's chosen
/// storage implementation without taking ownership of its data model.
abstract interface class BodyPersistencePort {
  Future<List<BodyChatMessage>> loadConversation({int limit = 80});
  Future<void> saveMessage(BodyChatMessage message);
  Future<List<BodyMemory>> loadMemories();
  Future<void> saveMemory(String topic, String content);
  Future<void> deleteMemory(int id);
}

/// Voice remains an interaction capability of the BODY, independent of the
/// language and personality modules.
abstract interface class BodySpeechPort {
  Future<bool> get isAvailable;
  Future<void> startListening(Future<void> Function(String transcript) onFinalResult);
  Future<void> stopListening();
  Future<void> speak(String text);
  Future<void> stopSpeaking();
}

/// Dependencies supplied when the independent modules are assembled into the app.
class FoundationBodyModules {
  const FoundationBodyModules({
    required this.brain,
    required this.personality,
    required this.persistence,
    required this.speech,
  });

  final BrainPort brain;
  final PersonalityGeneratorPort personality;
  final BodyPersistencePort persistence;
  final BodySpeechPort speech;
}
