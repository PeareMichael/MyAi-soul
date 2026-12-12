import '../shared/module_data.dart';
import 'brain_thinking_snapshot.dart';
import 'brain_port.dart';
import 'package:llama_flutter_android/llama_flutter_android.dart';
import 'foundation_brain_core.dart';

/// The BODY supplies its already-loaded local model through this callback.
/// The Brain owns prompt assembly and retrieval, not the model runtime.
typedef BrainTextGenerator = Future<String> Function(
  List<ChatMessage> messages, {
  required int maxTokens,
});

class LocalFoundationBrain implements BrainPort {
  LocalFoundationBrain({
    required this.generate,
    this.onThinkingUpdate,
    FoundationBrainCore core = const FoundationBrainCore(),
  }) : _core = core;

  final BrainTextGenerator generate;
  final void Function(BrainThinkingSnapshot snapshot)? onThinkingUpdate;
  final FoundationBrainCore _core;
  BrainThinkingSnapshot? _lastThinking;

  BrainThinkingSnapshot? get lastThinking => _lastThinking;

  void _publishThinking(BrainThinkingSnapshot snapshot) {
    _lastThinking = snapshot;
    // Observability must never break the actual Brain response lifecycle.
    // A UI listener failure is isolated from inference and module status.
    try {
      onThinkingUpdate?.call(snapshot);
    } catch (_) {
      // The latest snapshot remains available through lastThinking.
    }
  }
  BodyModuleStatus _status = BodyModuleStatus.disconnected;
  bool _disposed = false;

  @override
  Future<BodyModuleStatus> get status async => _status;

  @override
  Future<void> initialize() async {
    if (_disposed) {
      throw StateError('A disposed Brain cannot be initialized again.');
    }
    if (_status == BodyModuleStatus.busy) {
      throw StateError('Brain cannot be initialized while responding.');
    }
    _status = BodyModuleStatus.ready;
  }

  @override
  List<BodyMemory> retrieve({
    required String query,
    required List<BodyMemory> memories,
    int limit = 5,
  }) =>
      _core.retrieve(query: query, memories: memories, limit: limit);

  @override
  String buildExperienceInterpretationPrompt({
    required String developingProfile,
    required List<BodyChatMessage> recentConversation,
  }) =>
      _core.buildExperienceInterpretationPrompt(
        developingProfile: developingProfile,
        recentConversation: recentConversation,
      );

  @override
  Stream<String> respond({
    required List<BodyChatMessage> conversation,
    required String userMessage,
    required String developingProfile,
    required List<BodyMemory> memories,
  }) async* {
    if (_disposed || _status != BodyModuleStatus.ready) {
      throw StateError('Brain must be initialized and active before responding.');
    }
    _status = BodyModuleStatus.busy;
    _publishThinking(BrainThinkingSnapshot(
      activity: 'Reviewing your message', userQuestion: userMessage,
      retrievedMemories: const [], personalityContext: developingProfile,
      evidence: const ['Current message', 'Recent conversation'],
      uncertainty: const ['Unsupported personal details must remain uncertain.'], updatedAt: DateTime.now(),
    ));
    try {
      // Use a small window of the user's recent messages so follow-ups such
      // as 'what about that?' can still retrieve the subject discussed above.
      final recentUserContext = conversation
          .where((message) => message.role == 'user')
          .map((message) => message.content)
          .toList();
      if (recentUserContext.isEmpty || recentUserContext.last != userMessage) {
        recentUserContext.add(userMessage);
      }
      final retrievalQuery = recentUserContext.length > 4
          ? recentUserContext.sublist(recentUserContext.length - 4).join(' ')
          : recentUserContext.join(' ');
      final relevant = _core.retrieve(
        query: retrievalQuery,
        memories: memories,
        limit: 8,
      );
      final memoryNotes = relevant.map((m) => '${m.topic}: ${m.content}').toList();
      _publishThinking(BrainThinkingSnapshot(
        activity: 'Checking relevant memories and Personality context', userQuestion: userMessage,
        retrievedMemories: memoryNotes, personalityContext: developingProfile,
        evidence: [if (memoryNotes.isNotEmpty) 'Retrieved saved memories', if (memoryNotes.isEmpty) 'No relevant saved memories found', 'Current conversation'],
        uncertainty: const ['An imagined memory is not an actual event.', 'Missing information must not be guessed.'], updatedAt: DateTime.now(),
      ));
      final systemPrompt = _core.buildConversationSystemPrompt(
        developingProfile: developingProfile,
        relevantMemories: relevant,
      );
      final history = conversation.map((message) => ChatMessage(
        role: message.role,
        content: message.content,
      )).toList();
      if (history.isEmpty || history.last.role != 'user' ||
          history.last.content != userMessage) {
        history.add(ChatMessage(role: 'user', content: userMessage));
      }
      final reply = await generate([
        ChatMessage(role: 'system', content: systemPrompt),
        ...history,
      ], maxTokens: 220);

      // Disposal may happen while the injected model is generating. Do not
      // publish a late reply from a Brain whose owner has already disposed it.
      if (_disposed) return;
      _publishThinking(BrainThinkingSnapshot(
        activity: 'Response ready', userQuestion: userMessage,
        retrievedMemories: memoryNotes, personalityContext: developingProfile,
        evidence: const ['Response based on the conversation and context shown above.'],
        uncertainty: const ['The local model can make mistakes; verify important claims.', 'Fictional memories are never evidence of real events.'], updatedAt: DateTime.now(),
      ));
      yield reply;
    } finally {
      // Never let an in-flight response resurrect a disposed Brain as ready.
      if (!_disposed) {
        _status = BodyModuleStatus.ready;
      }
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _status = BodyModuleStatus.disconnected;
  }
}
