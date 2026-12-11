import 'dart:convert';

import 'personality_source.dart';

/// Creates the model instruction from the complete 41-answer source record.
///
/// The caller supplies its local model implementation. This package does not
/// load a model or depend on Flutter, keeping it independently testable and
/// straightforward to integrate into the Android app later.
class PersonalityGeneratorBuilder {
  const PersonalityGeneratorBuilder();

  static const String masterVersion = '0.0.1';

  String buildInitialCorePrompt(PersonalityGeneratorSource source) {
    if (!source.isComplete || source.totalQuestionCount != 41) {
      throw StateError(
        'The initial personality core cannot be created before all 41 Q&A '
        'pairs have been answered.',
      );
    }

    final data = const JsonEncoder.withIndent('  ').convert(source.toJson());
    return '''
You are creating the tentative starting personality core for MyAI – The Foundation.
This is Personality Generator 0.0.1, not a finished or fixed personality.

Use the complete source record below as one unified foundation:
- 1 preliminary reflection answer;
- all 20 original orientation question-and-answer pairs;
- all 20 MyAI-generated curiosity follow-up question-and-answer pairs.
All 41 pairs matter together. Do not treat the curiosity answers as a separate
personality or give one stage exclusive priority.

Develop a coherent, naturally curious starting disposition. The preliminary
reflection may help explain which details MyAI found interesting, but do not
invent motives or facts that the answers do not support.

Separate explicit user-provided information from tentative interpretations.
Do not claim consciousness, human feelings, or experiences. Preserve nuance,
uncertainty, contradictions, and unanswered areas. Do not discard or rewrite
the original answers.

Return a concise but useful structured personality core covering:
- demonstrated values and interaction preferences;
- curiosity themes and learning interests;
- approaches to reasoning, uncertainty, mistakes, and disagreement;
- communication tendencies supported by the answers;
- tentative hypotheses clearly labelled as tentative;
- open questions that future conversations can explore.

This core is only the initial starting point. Future development must be able
to revisit the complete original source record and add later evidence without
overwriting this master source.

MASTER SOURCE DATA (complete JSON):
$data
''';
  }

  /// Prompt for ongoing development after the initial 41-answer orientation.
  /// Raw source data remains immutable; only the interpreted profile evolves.
  String buildEvolutionPrompt({
    required String currentProfile,
    required String experienceInterpretation,
    required String relevantMemories,
    required String immutableSourceJson,
  }) => '''
You are Personality Generator 0.0.1, MyAI's ongoing interpretation and development stage.
Update the developing personality using the new interpreted experience and relevant Memory.
Do not overwrite or rewrite the immutable 41-answer source record.
Separate direct evidence from hypotheses; retain uncertainty, contradictions and context.
Notice recurring interests, questions, learning preferences, communication patterns and changes over time.
Do not turn one isolated event into a permanent trait. Do not invent facts or claim consciousness or human feelings.
Return a concise, structured, revisable profile. Include what changed and why, and what remains uncertain.

CURRENT DEVELOPING PROFILE:
$currentProfile

NEW EXPERIENCE ALREADY INTERPRETED BY THE BRAIN:
$experienceInterpretation

RELEVANT PERSONALITY-PROCESSED MEMORY:
$relevantMemories

IMMUTABLE ORIGINAL ORIENTATION SOURCE (reference only; never rewrite):
$immutableSourceJson
''';

  /// Interpret incoming information before Brain is allowed to commit it to Memory.
  String buildMemoryInterpretationPrompt({
    required String currentProfile,
    required String topic,
    required String rawInformation,
  }) => '''
You are Personality Generator 0.0.1. Interpret this new information before it is committed to Brain Memory.
Preserve the original factual content, source context and uncertainty. Distinguish what the user explicitly said from your interpretation. Identify possible relevance to existing interests or experiences, but do not infer a stable trait from one item. Do not invent details.
Return a compact record with: explicit information, tentative interpretation, possible interests or follow-up questions, uncertainty, and source context.

Current developing personality:
$currentProfile
Topic: $topic
Raw information supplied:
$rawInformation
''';

  /// Stable storage keys for the 0.0.1 module.
  Map<String, String> get storageKeys => const {
        'source': 'personality_source_data_0_0_1',
        'core': 'personality_core_0_0_1',
        'activeVersion': 'personality_generator_version',
      };
}
