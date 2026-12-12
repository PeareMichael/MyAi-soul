import '../shared/module_data.dart';

/// Independent Brain module boundary. Implementations own language inference,
/// context assembly, and response generation; the BODY only renders output.
abstract interface class BrainPort {
  Future<BodyModuleStatus> get status;
  Future<void> initialize();
  List<BodyMemory> retrieve({
    required String query,
    required List<BodyMemory> memories,
    int limit = 5,
  });
  String buildExperienceInterpretationPrompt({
    required String developingProfile,
    required List<BodyChatMessage> recentConversation,
  });
  Stream<String> respond({
    required List<BodyChatMessage> conversation,
    required String userMessage,
    required String developingProfile,
    required List<BodyMemory> memories,
  });
  Future<void> dispose();
}
