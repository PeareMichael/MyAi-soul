import 'dart:convert';

import 'personality_source.dart';

/// Creates the model instruction from the complete 41-answer source record.
///
/// The caller supplies its local model implementation. This package does not
/// load a model or depend on Flutter, keeping it independently testable and
/// straightforward to integrate into the Android app later.
class MasterPersonalityBuilder {
  const MasterPersonalityBuilder();

  static const String masterVersion = '0.0.0';

  String buildInitialCorePrompt(MasterPersonalitySource source) {
    if (!source.isComplete || source.totalQuestionCount != 41) {
      throw StateError(
        'The initial personality core cannot be created before all 41 Q&A '
        'pairs have been answered.',
      );
    }

    final data = const JsonEncoder.withIndent('  ').convert(source.toJson());
    return '''
You are creating the tentative starting personality core for MyAI – The Foundation.
This is Master Personality 0.0.0, not a finished or fixed personality.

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

  /// Stable storage keys for a host app to adopt during integration.
  Map<String, String> get storageKeys => const {
        'source': 'personality_source_data_0_0_0',
        'core': 'personality_core_0_0_0',
        'activeVersion': 'master_personality_version',
      };
}
