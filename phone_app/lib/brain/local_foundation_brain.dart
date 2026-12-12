import '../chat_reply.dart';
import '../shared/module_data.dart';
import 'brain_port.dart';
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
    FoundationBrainCore core = const FoundationBrainCore(),
  }) : _core = core;

  final BrainTextGenerator generate;
  final FoundationBrainCore _core;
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
    try {
      final relevant = _core.retrieve(
        query: userMessage,
        memories: memories,
        limit: 8,
      );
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
