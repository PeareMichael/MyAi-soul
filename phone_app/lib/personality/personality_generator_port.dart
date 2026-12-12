import '../shared/module_data.dart';
import 'package:myai_personality_generator/myai_personality_generator.dart';

/// Independent Personality Generator boundary. Implementations own reflection,
/// orientation interpretation, and ongoing personality development.
abstract interface class PersonalityGeneratorPort {
  Future<List<BodyOrientationQuestion>> loadOrientation();
  Future<void> savePreOrientationReflection(String answer);
  Future<void> saveOrientationAnswer(int index, String answer);
  Future<String?> loadDevelopingProfile();
  String buildInitialCorePrompt(PersonalityGeneratorSource source);
  String buildEvolutionPrompt({
    required String currentProfile,
    required String experienceInterpretation,
    required String relevantMemories,
    required String immutableSourceJson,
  });
  String buildMemoryInterpretationPrompt({
    required String currentProfile,
    required String topic,
    required String rawInformation,
  });
  Future<String> createStartingProfile();
  Future<String> refreshDevelopingProfile({
    required List<BodyChatMessage> recentConversation,
    required List<BodyMemory> memories,
  });
}
