import 'dart:math' as math;

import '../shared/module_data.dart';

/// Dart/Android port of the standalone Brain's orchestration responsibilities.
/// The native Flutter model runtime remains the inference provider; this class
/// owns context assembly, retrieval and the hand-off to Personality.
class FoundationBrainCore {
  const FoundationBrainCore();

  static const String version = '0.0.1';

  Set<String> _terms(String text) => RegExp(r"[a-z0-9']+")
      .allMatches(text.toLowerCase())
      .map((m) => m.group(0)!)
      .where((w) => w.length > 2)
      .toSet();

  /// Lexical retrieval mirrors Brain 0.0.1 while remaining deterministic and
  /// local. Ranking uses overlap normalised by query size.
  List<BodyMemory> retrieve({
    required String query,
    required List<BodyMemory> memories,
    int limit = 5,
  }) {
    final terms = _terms(query);
    if (terms.isEmpty) return const [];
    final ranked = memories.map((memory) {
      final memoryTerms = _terms('${memory.topic} ${memory.content}');
      final overlap = terms.intersection(memoryTerms).length;
      final score = overlap / math.sqrt(terms.length * math.max(1, memoryTerms.length));
      return (memory: memory, score: score);
    }).where((item) => item.score > 0).toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    return ranked.take(limit).map((item) => item.memory).toList();
  }

  /// Personality interprets raw input before the Brain commits it to Memory.
  String buildMemoryInterpretationPrompt({
    required String developingProfile,
    required String topic,
    required String rawInformation,
  }) => '''
You are MyAI's developing Personality interpretation stage.
Interpret this new information before it is committed to the Brain's Memory.
Preserve factual information, uncertainty, context and contradictions.
Do not fabricate an event and present it as real. If the user explicitly asks
for a fictional, hypothetical or imagined personal memory, create it only as a
clearly labelled creative construct using:
IMAGINED MEMORY — FICTIONAL, NOT AN ACTUAL EVENT.
Keep imagined memories separate from factual memories. Never later describe
them as something the user actually experienced. Return a concise, classified
memory record.

Current developing personality context:
$developingProfile

Topic: $topic
Raw information supplied:
$rawInformation
''';

  String buildConversationSystemPrompt({
    required String developingProfile,
    required List<BodyMemory> relevantMemories,
  }) {
    final memoryContext = relevantMemories.isEmpty
        ? '(No directly relevant stored memories were retrieved.)'
        : relevantMemories.map((m) {
        final entry = '${m.topic}: ${m.content}';
        final isImagined = entry.contains('IMAGINED MEMORY — FICTIONAL, NOT AN ACTUAL EVENT');
        return isImagined
            ? '- IMAGINED / FICTIONAL MEMORY — NOT EVIDENCE OF A REAL EVENT: $entry'
            : '- STORED MEMORY (check its source and uncertainty): $entry';
      }).join('\n');
    return '''
You are MyAI – The Foundation. The Brain coordinates this conversation.
Use the developing Personality as flexible context, never as a fixed script.

Grounding and memory rules:
- Distinguish facts in the current conversation, information explicitly
  supplied by the user in retrieved Memory, and general knowledge.
- Never claim an unsupported event actually happened to the user.
- When the user explicitly requests creative invention, you may create an
  imagined personal memory, but it must be clearly labelled:
  IMAGINED MEMORY — FICTIONAL, NOT AN ACTUAL EVENT.
- Keep imagined memories separate from factual Memory and never present them
  later as real events or evidence about the user's life.
- If a retrieved Memory entry contains the exact imagined-memory label, treat
  it only as fiction. Never use it to answer factual questions about the user's
  history, identity or experiences. You may discuss it as an earlier creative
  idea if that is relevant.
- Do not treat a tentative personality interpretation as an established fact.
- If the user asks about their own history, preferences or other personal
  information and the answer is not supported by the current conversation or
  relevant Memory, say plainly that you do not know from what they have taught
  you. Do not guess or fill the gap with a plausible story.
- When personal information is missing, ask one clear question that would help
  the user provide or clarify it.
- If evidence conflicts, acknowledge the conflict rather than choosing or
  inventing a resolution.
- Do not claim human consciousness or feelings, and do not encourage harm.
- Ask thoughtful questions when useful.

Personality interpretation:
$developingProfile

Relevant Memory retrieved by the Brain:
$memoryContext
''';
  }

  /// Creates an experience for Personality to interpret after a conversation
  /// checkpoint. The raw transcript remains in conversation storage.
  String buildExperienceInterpretationPrompt({
    required String developingProfile,
    required List<BodyChatMessage> recentConversation,
  }) {
    final transcript = recentConversation
        .map((m) => '${m.role}: ${m.content}')
        .join('\n');
    return '''
Interpret this recent MyAI experience for ongoing personality development.
Identify evidence about interests, questions, preferences, learning and
interaction patterns. Distinguish observations from hypotheses. Do not invent
facts or claim human feelings. Keep the profile revisable.

Current profile:
$developingProfile

Recent experience:
$transcript
''';
  }
}
