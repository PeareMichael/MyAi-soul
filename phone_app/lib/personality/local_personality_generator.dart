import '../body/body_ports.dart';
import 'package:myai_personality_generator/myai_personality_generator.dart';

typedef SaveReflection = Future<void> Function(String answer);
typedef SaveOrientationAnswer = Future<void> Function(int index, String answer);
typedef LoadProfile = Future<String?> Function();
typedef CreateProfile = Future<String> Function();
typedef RefreshProfile = Future<String> Function({
  required List<BodyChatMessage> recentConversation,
  required List<BodyMemory> memories,
});

/// Adapter that lets the BODY inject the Personality module without owning
/// its lifecycle or calling its implementation directly.
class LocalPersonalityGenerator implements PersonalityGeneratorPort {
  LocalPersonalityGenerator({
    required List<String> orientationQuestions,
    required SaveReflection saveReflection,
    required SaveOrientationAnswer saveOrientationAnswer,
    required LoadProfile loadProfile,
    required CreateProfile createProfile,
    required RefreshProfile refreshProfile,
  })  : _orientationQuestions = List.unmodifiable(orientationQuestions),
        _saveReflection = saveReflection,
        _saveOrientationAnswer = saveOrientationAnswer,
        _loadProfile = loadProfile,
        _createProfile = createProfile,
        _refreshProfile = refreshProfile;

  final List<String> _orientationQuestions;
  final SaveReflection _saveReflection;
  final SaveOrientationAnswer _saveOrientationAnswer;
  final LoadProfile _loadProfile;
  final CreateProfile _createProfile;
  final RefreshProfile _refreshProfile;

  @override
  Future<List<BodyOrientationQuestion>> loadOrientation() async =>
      List.generate(
        _orientationQuestions.length,
        (index) => BodyOrientationQuestion(
          index: index,
          prompt: _orientationQuestions[index],
        ),
      );

  @override
  Future<void> savePreOrientationReflection(String answer) =>
      _saveReflection(answer);

  @override
  Future<void> saveOrientationAnswer(int index, String answer) =>
      _saveOrientationAnswer(index, answer);

  @override
  Future<String?> loadDevelopingProfile() => _loadProfile();

  @override
  String buildInitialCorePrompt(PersonalityGeneratorSource source) =>
      const PersonalityGeneratorBuilder().buildInitialCorePrompt(source);

  @override
  String buildEvolutionPrompt({
    required String currentProfile,
    required String experienceInterpretation,
    required String relevantMemories,
    required String immutableSourceJson,
  }) =>
      const PersonalityGeneratorBuilder().buildEvolutionPrompt(
        currentProfile: currentProfile,
        experienceInterpretation: experienceInterpretation,
        relevantMemories: relevantMemories,
        immutableSourceJson: immutableSourceJson,
      );

  @override
  String buildMemoryInterpretationPrompt({
    required String currentProfile,
    required String topic,
    required String rawInformation,
  }) =>
      const PersonalityGeneratorBuilder().buildMemoryInterpretationPrompt(
        currentProfile: currentProfile,
        topic: topic,
        rawInformation: rawInformation,
      );

  @override
  Future<String> createStartingProfile() => _createProfile();

  @override
  Future<String> refreshDevelopingProfile({
    required List<BodyChatMessage> recentConversation,
    required List<BodyMemory> memories,
  }) =>
      _refreshProfile(
        recentConversation: recentConversation,
        memories: memories,
      );
}
