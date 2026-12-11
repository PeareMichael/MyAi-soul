import 'dart:collection';

/// The immutable, original 41-answer source record for Master Personality 0.0.0.
class PersonalityAnswer {
  const PersonalityAnswer({
    required this.question,
    required this.answer,
  });

  final String question;
  final String answer;

  Map<String, Object?> toJson() => {
        'question': question,
        'answer': answer,
      };

  factory PersonalityAnswer.fromJson(Map<String, Object?> json) =>
      PersonalityAnswer(
        question: json['question'] as String,
        answer: json['answer'] as String,
      );
}

/// One original orientation answer and the curiosity follow-up it inspired.
class CuriosityExchange {
  const CuriosityExchange({
    required this.orientationIndex,
    required this.question,
    required this.answer,
  });

  /// Zero-based index into the 20 original orientation answers.
  final int orientationIndex;
  final String question;
  final String answer;

  Map<String, Object?> toJson() => {
        'orientationIndex': orientationIndex,
        'question': question,
        'answer': answer,
      };

  factory CuriosityExchange.fromJson(Map<String, Object?> json) =>
      CuriosityExchange(
        orientationIndex: json['orientationIndex'] as int,
        question: json['question'] as String,
        answer: json['answer'] as String,
      );
}

/// A complete, immutable snapshot used to create the initial personality core.
///
/// It deliberately stores raw Q&A rather than only a generated summary, so
/// later versions can revisit the original evidence without rewriting it.
class MasterPersonalitySource {
  MasterPersonalitySource({
    required this.preliminaryReflection,
    required List<PersonalityAnswer> orientation,
    required List<CuriosityExchange> curiosity,
    this.version = '0.0.0',
    this.createdAt,
  })  : orientation = UnmodifiableListView(List.of(orientation)),
        curiosity = UnmodifiableListView(List.of(curiosity)) {
    _validate();
  }

  static const int expectedOrientationCount = 20;
  static const int expectedCuriosityCount = 20;
  static const int expectedTotalQuestionCount = 41;

  final PersonalityAnswer preliminaryReflection;
  final List<PersonalityAnswer> orientation;
  final List<CuriosityExchange> curiosity;
  final String version;
  final DateTime? createdAt;

  int get totalQuestionCount => 1 + orientation.length + curiosity.length;
  bool get isComplete =>
      preliminaryReflection.question.trim().isNotEmpty &&
      preliminaryReflection.answer.trim().isNotEmpty &&
      orientation.length == expectedOrientationCount &&
      curiosity.length == expectedCuriosityCount &&
      orientation.every((item) =>
          item.question.trim().isNotEmpty && item.answer.trim().isNotEmpty) &&
      curiosity.every((item) =>
          item.orientationIndex >= 0 &&
          item.orientationIndex < expectedOrientationCount &&
          item.question.trim().isNotEmpty &&
          item.answer.trim().isNotEmpty);

  void _validate() {
    if (version != '0.0.0') {
      throw ArgumentError.value(version, 'version', 'Must be 0.0.0.');
    }
    if (!isComplete || totalQuestionCount != expectedTotalQuestionCount) {
      throw ArgumentError(
        'Master Personality 0.0.0 requires 1 preliminary reflection, '
        '20 answered orientation questions and 20 answered curiosity '
        'follow-ups (41 answered Q&A pairs in total).',
      );
    }
    final indices = curiosity.map((item) => item.orientationIndex).toList()
      ..sort();
    for (var i = 0; i < expectedCuriosityCount; i++) {
      if (indices[i] != i) {
        throw ArgumentError(
          'Each orientation answer must have exactly one curiosity follow-up.',
        );
      }
    }
  }

  List<PersonalityAnswer> get allQuestionAnswers => [
        preliminaryReflection,
        ...orientation,
        ...curiosity.map((item) => PersonalityAnswer(
              question: item.question,
              answer: item.answer,
            )),
      ];

  Map<String, Object?> toJson() => {
        'schemaVersion': 1,
        'masterPersonalityVersion': version,
        'createdAt': createdAt?.toUtc().toIso8601String(),
        'expectedQuestionAnswerPairs': expectedTotalQuestionCount,
        'preliminaryReflection': preliminaryReflection.toJson(),
        'orientation': orientation.map((item) => item.toJson()).toList(),
        'curiosity': curiosity.map((item) => item.toJson()).toList(),
      };

  factory MasterPersonalitySource.fromJson(Map<String, Object?> json) {
    if (json['schemaVersion'] != 1) {
      throw FormatException('Unsupported personality source schema.');
    }
    final reflection = Map<String, Object?>.from(
      json['preliminaryReflection'] as Map,
    );
    final orientation = (json['orientation'] as List)
        .map((item) => PersonalityAnswer.fromJson(
              Map<String, Object?>.from(item as Map),
            ))
        .toList();
    final curiosity = (json['curiosity'] as List)
        .map((item) => CuriosityExchange.fromJson(
              Map<String, Object?>.from(item as Map),
            ))
        .toList();
    return MasterPersonalitySource(
      preliminaryReflection: PersonalityAnswer.fromJson(reflection),
      orientation: orientation,
      curiosity: curiosity,
      version: json['masterPersonalityVersion'] as String? ?? '0.0.0',
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
    );
  }
}
