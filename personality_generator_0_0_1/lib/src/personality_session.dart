import 'personality_source.dart';

enum PersonalitySessionStage {
  preliminaryReflection,
  orientation,
  curiosity,
  personality,
}

/// Resume-safe controller for the 1 + (20 × orientation/curiosity) sequence.
///
/// The host app generates each curiosity question with its local model and
/// supplies it through [setPendingCuriosityQuestion].
class PersonalityGeneratorSession {
  PersonalityGeneratorSession({
    this.preliminaryAnswer,
    List<PersonalityAnswer> orientationAnswers = const [],
    List<CuriosityExchange> curiosityExchanges = const [],
    this.pendingCuriosityQuestion,
  })  : orientationAnswers = List.of(orientationAnswers),
        curiosityExchanges = List.of(curiosityExchanges) {
    _validateProgress();
  }

  static const String preliminaryQuestion =
      'Before we begin, what would you like me to understand about you, '
      'your outlook, or the kind of connection you hope we can build?';

  static const List<String> orientationQuestions = [
    'What does kindness mean to you, and how should people treat one another?',
    'What helps you decide whether someone can be trusted?',
    'What makes you curious about the world, and what would you like to understand better?',
    'When new evidence challenges what you believe, how should you respond?',
    'What kinds of experiences do you think help a person grow and change?',
    'What do you find most interesting about people?',
    'How do you prefer to approach a problem you have never faced before?',
    'What is something you would like to learn, even if it takes a long time?',
    'How should you respond when you make a mistake?',
    'What makes a conversation meaningful to you?',
    'How do you balance careful thinking with trying new ideas?',
    'What would help you recognise when you do not know enough about a subject?',
    'How should you treat opinions that are very different from your own?',
    'What kinds of questions do you think are worth asking?',
    'How can you tell whether information is reliable?',
    'What does being helpful mean when someone has not clearly explained what they need?',
    'How should you handle a disagreement without becoming dismissive?',
    'What would you like your conversations to become better at over time?',
    'What should you do when a user corrects something you have said?',
    'Is there anything else you would like to share as a starting point for your development?',
  ];

  PersonalityAnswer? preliminaryAnswer;
  final List<PersonalityAnswer> orientationAnswers;
  final List<CuriosityExchange> curiosityExchanges;
  String? pendingCuriosityQuestion;

  PersonalitySessionStage get stage {
    if (preliminaryAnswer == null) {
      return PersonalitySessionStage.preliminaryReflection;
    }
    if (orientationAnswers.length == 20 &&
        curiosityExchanges.length == 20) {
      return PersonalitySessionStage.personality;
    }
    if (orientationAnswers.length > curiosityExchanges.length) {
      return PersonalitySessionStage.curiosity;
    }
    return PersonalitySessionStage.orientation;
  }

  int get completedQuestionAnswerPairs =>
      (preliminaryAnswer == null ? 0 : 1) +
      orientationAnswers.length +
      curiosityExchanges.length;

  int get currentOrientationIndex => orientationAnswers.length;

  void submitPreliminaryAnswer(String answer) {
    if (stage != PersonalitySessionStage.preliminaryReflection) {
      throw StateError('The preliminary reflection is already complete.');
    }
    _requireAnswer(answer);
    preliminaryAnswer = PersonalityAnswer(
      question: preliminaryQuestion,
      answer: answer.trim(),
    );
  }

  void submitOrientationAnswer(String answer) {
    if (stage != PersonalitySessionStage.orientation) {
      throw StateError('The session is not waiting for an orientation answer.');
    }
    if (orientationAnswers.length >= orientationQuestions.length) {
      throw StateError('All orientation questions are complete.');
    }
    _requireAnswer(answer);
    final index = orientationAnswers.length;
    orientationAnswers.add(PersonalityAnswer(
      question: orientationQuestions[index],
      answer: answer.trim(),
    ));
  }

  /// The app calls its local model to create this question after each
  /// orientation answer, then stores it here before displaying it.
  void setPendingCuriosityQuestion(String question) {
    if (stage != PersonalitySessionStage.curiosity ||
        pendingCuriosityQuestion != null) {
      throw StateError('A curiosity question is not currently expected.');
    }
    _requireAnswer(question);
    pendingCuriosityQuestion = question.trim();
  }

  void submitCuriosityAnswer(String answer) {
    if (stage != PersonalitySessionStage.curiosity ||
        pendingCuriosityQuestion == null) {
      throw StateError('The session is not waiting for a curiosity answer.');
    }
    _requireAnswer(answer);
    curiosityExchanges.add(CuriosityExchange(
      orientationIndex: orientationAnswers.length - 1,
      question: pendingCuriosityQuestion!,
      answer: answer.trim(),
    ));
    pendingCuriosityQuestion = null;
  }

  String buildCuriosityQuestionPrompt() {
    if (stage != PersonalitySessionStage.curiosity ||
        pendingCuriosityQuestion != null) {
      throw StateError('A new curiosity question is not currently needed.');
    }
    final index = orientationAnswers.length - 1;
    final reflection = preliminaryAnswer!;
    final original = orientationAnswers[index];
    final previous = curiosityExchanges
        .map((item) => item.question)
        .join('\n- ');
    return '''
You are MyAI during its initial orientation. Create exactly one natural,
open-ended follow-up question about a specific detail in the user's latest
answer that genuinely merits exploring further.

The preliminary reflection is context for what may interest you. Use it to
shape your curiosity, but do not force a connection or assume facts. Focus on
a detail the user actually mentioned. Do not ask a generic question, repeat an
earlier follow-up, or ask multiple questions. Return only the single question.

Preliminary reflection:
${reflection.question}
${reflection.answer}

Latest orientation answer:
${original.question}
${original.answer}

Earlier curiosity questions to avoid repeating:
- ${previous.isEmpty ? '(none)' : previous}
''';
  }

  PersonalityGeneratorSource buildSource({DateTime? createdAt}) {
    if (stage != PersonalitySessionStage.personality) {
      throw StateError(
        'Personality Generator 0.0.1 cannot be created until all 41 answers '
        'have been completed.',
      );
    }
    return PersonalityGeneratorSource(
      preliminaryReflection: preliminaryAnswer!,
      orientation: orientationAnswers,
      curiosity: curiosityExchanges,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toJson() => {
        'sessionSchemaVersion': 1,
        'preliminaryAnswer': preliminaryAnswer?.toJson(),
        'orientationAnswers':
            orientationAnswers.map((item) => item.toJson()).toList(),
        'curiosityExchanges':
            curiosityExchanges.map((item) => item.toJson()).toList(),
        'pendingCuriosityQuestion': pendingCuriosityQuestion,
      };

  factory PersonalityGeneratorSession.fromJson(Map<String, Object?> json) {
    if (json['sessionSchemaVersion'] != 1) {
      throw FormatException('Unsupported orientation session schema.');
    }
    final preliminary = json['preliminaryAnswer'];
    return PersonalityGeneratorSession(
      preliminaryAnswer: preliminary == null
          ? null
          : PersonalityAnswer.fromJson(
              Map<String, Object?>.from(preliminary as Map),
            ),
      orientationAnswers: (json['orientationAnswers'] as List? ?? [])
          .map((item) => PersonalityAnswer.fromJson(
                Map<String, Object?>.from(item as Map),
              ))
          .toList(),
      curiosityExchanges: (json['curiosityExchanges'] as List? ?? [])
          .map((item) => CuriosityExchange.fromJson(
                Map<String, Object?>.from(item as Map),
              ))
          .toList(),
      pendingCuriosityQuestion: json['pendingCuriosityQuestion'] as String?,
    );
  }

  void _validateProgress() {
    if (preliminaryAnswer == null &&
        (orientationAnswers.isNotEmpty || curiosityExchanges.isNotEmpty)) {
      throw ArgumentError('Orientation cannot start before the preliminary reflection.');
    }
    if (orientationAnswers.length > 20 ||
        curiosityExchanges.length > 20 ||
        curiosityExchanges.length > orientationAnswers.length ||
        (orientationAnswers.length - curiosityExchanges.length) > 1) {
      throw ArgumentError('Invalid orientation session progress.');
    }
    if (preliminaryAnswer != null &&
        (preliminaryAnswer!.question.trim().isEmpty ||
            preliminaryAnswer!.answer.trim().isEmpty)) {
      throw ArgumentError('Invalid preliminary reflection answer.');
    }
    if (orientationAnswers.any((item) =>
        item.question.trim().isEmpty || item.answer.trim().isEmpty)) {
      throw ArgumentError('Invalid orientation answer.');
    }
    if (curiosityExchanges.asMap().entries.any((entry) =>
        entry.value.orientationIndex != entry.key ||
        entry.value.question.trim().isEmpty ||
        entry.value.answer.trim().isEmpty)) {
      throw ArgumentError('Invalid curiosity exchange sequence.');
    }
    if (pendingCuriosityQuestion != null &&
        (orientationAnswers.length != curiosityExchanges.length + 1 ||
            pendingCuriosityQuestion!.trim().isEmpty)) {
      throw ArgumentError('Invalid pending curiosity question.');
    }
  }

  void _requireAnswer(String value) {
    if (value.trim().isEmpty) {
      throw ArgumentError('An answer or question cannot be empty.');
    }
  }
}
