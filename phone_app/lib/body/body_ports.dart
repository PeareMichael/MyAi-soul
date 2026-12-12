import '../brain/brain_port.dart';
import '../personality/personality_generator_port.dart';
import '../shared/module_data.dart';

export '../brain/brain_port.dart';
export '../personality/personality_generator_port.dart';
export '../shared/module_data.dart';

/// Storage is injected so the BODY does not own the Brain's data model.
abstract interface class BodyPersistencePort {
  Future<List<BodyChatMessage>> loadConversation({int limit = 80});
  Future<void> saveMessage(BodyChatMessage message);
  Future<List<BodyMemory>> loadMemories();
  Future<void> saveMemory(String topic, String content);
  Future<void> saveMemoryWithProvenance({required String topic, required String rawSource, required String interpretedContent});
  Future<BodyMemoryProvenance?> loadMemoryProvenance({required String memoryType, required int memoryId});
  Future<void> deleteMemory(int id);
  Future<List<BodyMemory>> loadImaginedMemories();
  Future<void> saveImaginedMemory(String topic, String content);
  Future<void> saveImaginedMemoryWithProvenance({required String topic, required String rawSource, required String interpretedContent});
  Future<void> deleteImaginedMemory(int id);
}

/// Voice is an interaction capability of the BODY, independent of language
/// inference and personality generation.
abstract interface class BodySpeechPort {
  Future<bool> get isAvailable;
  Future<void> startListening(Future<void> Function(String transcript) onFinalResult);
  Future<void> stopListening();
  Future<void> speak(String text);
  Future<void> stopSpeaking();
}

/// Dependencies supplied when the independent modules are assembled.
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
