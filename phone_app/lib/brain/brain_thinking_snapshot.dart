import '../shared/module_data.dart';

/// A user-facing summary of observable Brain activity. It deliberately
/// excludes private hidden chain-of-thought.
class BrainThinkingSnapshot {
  const BrainThinkingSnapshot({
    required this.activity,
    required this.userQuestion,
    required this.retrievedMemories,
    required this.personalityContext,
    required this.evidence,
    required this.uncertainty,
    required this.updatedAt,
  });
  final String activity;
  final String userQuestion;
  final List<String> retrievedMemories;
  final String personalityContext;
  final List<String> evidence;
  final List<String> uncertainty;
  final DateTime updatedAt;
}
