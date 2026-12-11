import '../shared/module_data.dart';

/// Independent Personality Generator boundary. Implementations own reflection,
/// orientation interpretation, and ongoing personality development.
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
