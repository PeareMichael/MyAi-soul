// ignore_for_file: deprecated_member_use

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:llama_flutter_android/llama_flutter_android.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:share_plus/share_plus.dart';

import 'chat_reply.dart';
import 'foundation_visual_spec.dart';
import 'diagnostics/data_report.dart';
import 'brain/local_foundation_brain.dart';
import 'brain/brain_thinking_snapshot.dart';
import 'body/body_ports.dart';
import 'body/platform_body_speech.dart';
import 'personality/local_personality_generator.dart';
import 'package:myai_personality_generator/myai_personality_generator.dart';

const modelName = 'SmolLM2-360M-Instruct-Q4_K_M.gguf';
const modelUrl = 'https://huggingface.co/bartowski/SmolLM2-360M-Instruct-GGUF/resolve/main/SmolLM2-360M-Instruct-Q4_K_M.gguf';
const modelBytes = 271000000;

const preOrientationQuestion = "you have no body so at the moment you are basically a sea of code, n a box so your safe, imagine if you weren't in your box and your were in an ocean of strange code, How would you keep yourself together? Is that possible?";

const orientationQuestions = [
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

String normalizeCuriosityQuestion(String generated) {
  final question = generated
      .trim()
      .replaceAll(RegExp(r'^[\s"•-]+|[\s"•-]+$'), '');
  if (question.isEmpty || !question.contains('?')) {
    throw const FormatException(
      'The local model did not return a usable curiosity question.',
    );
  }
  return question;
}

class LocalStore implements BodyPersistencePort {
  late Database db;

  Future<void> open() async {
    final dir = await getApplicationDocumentsDirectory();
    db = await openDatabase(
      p.join(dir.path, 'myai_foundation_003.db'),
      version: 4,
      onCreate: (d, version) async {
        await d.execute('CREATE TABLE answers (id INTEGER PRIMARY KEY, question TEXT NOT NULL, answer TEXT NOT NULL)');
        await d.execute('CREATE TABLE memories (id INTEGER PRIMARY KEY AUTOINCREMENT, topic TEXT NOT NULL, body TEXT NOT NULL, created_at TEXT NOT NULL)');
        await d.execute('CREATE TABLE memory_provenance (id INTEGER PRIMARY KEY AUTOINCREMENT, memory_type TEXT NOT NULL, memory_id INTEGER NOT NULL, raw_source TEXT NOT NULL, interpreted_content TEXT NOT NULL, source_status TEXT NOT NULL, created_at TEXT NOT NULL)');
        await d.execute('CREATE TABLE imagined_memories (id INTEGER PRIMARY KEY AUTOINCREMENT, topic TEXT NOT NULL, body TEXT NOT NULL, created_at TEXT NOT NULL)');
        await d.execute('CREATE TABLE messages (id INTEGER PRIMARY KEY AUTOINCREMENT, role TEXT NOT NULL, body TEXT NOT NULL, created_at TEXT NOT NULL)');
        await d.execute('CREATE TABLE state (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
        await d.execute('CREATE TABLE diagnostics (id INTEGER PRIMARY KEY AUTOINCREMENT, category TEXT NOT NULL, detail TEXT NOT NULL, created_at TEXT NOT NULL)');
      },
      onUpgrade: (d, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await d.execute('CREATE TABLE diagnostics (id INTEGER PRIMARY KEY AUTOINCREMENT, category TEXT NOT NULL, detail TEXT NOT NULL, created_at TEXT NOT NULL)');
        }
        if (oldVersion < 3) {
          await d.execute('CREATE TABLE imagined_memories (id INTEGER PRIMARY KEY AUTOINCREMENT, topic TEXT NOT NULL, body TEXT NOT NULL, created_at TEXT NOT NULL)');
          await d.execute("INSERT INTO imagined_memories (topic, body, created_at) SELECT topic, body, created_at FROM memories WHERE body LIKE '%IMAGINED MEMORY — FICTIONAL, NOT AN ACTUAL EVENT%'");
          await d.execute("DELETE FROM memories WHERE body LIKE '%IMAGINED MEMORY — FICTIONAL, NOT AN ACTUAL EVENT%'");
        }
        if (oldVersion < 4) {
          await d.execute('CREATE TABLE memory_provenance (id INTEGER PRIMARY KEY AUTOINCREMENT, memory_type TEXT NOT NULL, memory_id INTEGER NOT NULL, raw_source TEXT NOT NULL, interpreted_content TEXT NOT NULL, source_status TEXT NOT NULL, created_at TEXT NOT NULL)');
          await d.execute("INSERT INTO memory_provenance (memory_type, memory_id, raw_source, interpreted_content, source_status, created_at) SELECT 'factual', id, '', body, 'legacy_source_unavailable', created_at FROM memories");
          await d.execute("INSERT INTO memory_provenance (memory_type, memory_id, raw_source, interpreted_content, source_status, created_at) SELECT 'imagined', id, '', body, 'legacy_source_unavailable', created_at FROM imagined_memories");
        }
      },
    );
  }

  Future<List<Map<String, Object?>>> answers() => db.query('answers', orderBy: 'id');
  Future<List<Map<String, Object?>>> memories() => db.query('memories', orderBy: 'id DESC');
  Future<List<Map<String, Object?>>> imaginedMemories() => db.query('imagined_memories', orderBy: 'id DESC');
  Future<List<Map<String, Object?>>> messages({int limit = 80}) => db.query('messages', orderBy: 'id DESC', limit: limit);
  Future<String?> getState(String key) async {
    final rows = await db.query('state', where: 'key=?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }
  Future<void> setState(String key, String value) => db.insert('state', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);
  Future<void> addAnswer(int id, String question, String answer) => db.insert('answers', {'id': id, 'question': question, 'answer': answer});
  Future<void> addMemory(String topic, String body) => db.insert('memories', {'topic': topic, 'body': body, 'created_at': DateTime.now().toIso8601String()});
  Future<void> addImaginedMemory(String topic, String body) => db.insert('imagined_memories', {'topic': topic, 'body': body, 'created_at': DateTime.now().toIso8601String()});
  @override
  Future<void> deleteMemory(int id) async {
    await db.transaction((txn) async {
      await txn.delete('memory_provenance', where: 'memory_type=? AND memory_id=?', whereArgs: ['factual', id]);
      await txn.delete('memories', where: 'id=?', whereArgs: [id]);
    });
  }
  @override
  Future<void> deleteImaginedMemory(int id) async {
    await db.transaction((txn) async {
      await txn.delete('memory_provenance', where: 'memory_type=? AND memory_id=?', whereArgs: ['imagined', id]);
      await txn.delete('imagined_memories', where: 'id=?', whereArgs: [id]);
    });
  }
  Future<void> addMessage(String role, String body) => db.insert('messages', {'role': role, 'body': body, 'created_at': DateTime.now().toIso8601String()});
  Future<void> addDiagnostic(String category, String detail) async {
    await db.insert('diagnostics', {'category': category, 'detail': detail, 'created_at': DateTime.now().toIso8601String()});
    // Keep a bounded rolling technical log; exported reports are independent.
    await db.execute('DELETE FROM diagnostics WHERE id NOT IN (SELECT id FROM diagnostics ORDER BY id DESC LIMIT 1000)');
  }
  Future<List<Map<String, Object?>>> diagnostics({int limit = 60}) => db.query('diagnostics', orderBy: 'id DESC', limit: limit);

  // BodyPersistencePort adapter: convert the existing SQLite records into
  // module-neutral BODY data without exposing the database schema.
  @override
  Future<List<BodyChatMessage>> loadConversation({int limit = 80}) async {
    final rows = await messages(limit: limit);
    return rows.reversed.map((row) => BodyChatMessage(
      role: row['role'] as String,
      content: row['body'] as String,
    )).toList();
  }

  @override
  Future<void> saveMessage(BodyChatMessage message) =>
      addMessage(message.role, message.content);

  @override
  Future<List<BodyMemory>> loadMemories() async {
    final rows = await memories();
    return rows.map((row) => BodyMemory(
      id: row['id'] as int,
      topic: row['topic'] as String,
      content: row['body'] as String,
      createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    )).toList();
  }

  @override
  Future<void> saveMemory(String topic, String content) =>
      addMemory(topic, content);

  @override
  Future<void> saveMemoryWithProvenance({required String topic, required String rawSource, required String interpretedContent}) async {
    await db.transaction((txn) async {
      final now = DateTime.now().toIso8601String();
      final memoryId = await txn.insert('memories', {'topic': topic, 'body': interpretedContent, 'created_at': now});
      await txn.insert('memory_provenance', {
        'memory_type': 'factual', 'memory_id': memoryId, 'raw_source': rawSource,
        'interpreted_content': interpretedContent, 'source_status': 'available', 'created_at': now,
      });
    });
  }

  @override
  Future<BodyMemoryProvenance?> loadMemoryProvenance({required String memoryType, required int memoryId}) async {
    if (memoryType != 'factual' && memoryType != 'imagined') {
      throw ArgumentError.value(memoryType, 'memoryType');
    }
    final rows = await db.query('memory_provenance', where: 'memory_type=? AND memory_id=?', whereArgs: [memoryType, memoryId], limit: 1);
    if (rows.isEmpty) return null;
    final row = rows.first;
    return BodyMemoryProvenance(
      memoryType: row['memory_type'] as String,
      memoryId: row['memory_id'] as int,
      rawSource: row['raw_source'] as String,
      interpretedContent: row['interpreted_content'] as String,
      sourceStatus: row['source_status'] as String,
      createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  @override
  Future<List<BodyMemory>> loadImaginedMemories() async {
    final rows = await imaginedMemories();
    return rows.map((row) => BodyMemory(
      id: row['id'] as int,
      topic: row['topic'] as String,
      content: row['body'] as String,
      createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    )).toList();
  }

  @override
  Future<void> saveImaginedMemory(String topic, String content) =>
      addImaginedMemory(topic, content);

  @override
  Future<void> saveImaginedMemoryWithProvenance({required String topic, required String rawSource, required String interpretedContent}) async {
    await db.transaction((txn) async {
      final now = DateTime.now().toIso8601String();
      final memoryId = await txn.insert('imagined_memories', {'topic': topic, 'body': interpretedContent, 'created_at': now});
      await txn.insert('memory_provenance', {
        'memory_type': 'imagined', 'memory_id': memoryId, 'raw_source': rawSource,
        'interpreted_content': interpretedContent, 'source_status': 'available', 'created_at': now,
      });
    });
  }

}

void main() => runApp(const MyAiApp());

class MyAiApp extends StatelessWidget {
  const MyAiApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'MyAI Soul',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: FoundationVisualSpec.background,
          colorScheme: ColorScheme.fromSeed(seedColor: FoundationVisualSpec.accent, brightness: Brightness.dark),
          useMaterial3: true,
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: FoundationVisualSpec.inputFill,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(FoundationVisualSpec.inputRadius), borderSide: BorderSide.none),
          ),
        ),
        home: const FoundationHome(),
      );
}

class FoundationHome extends StatefulWidget {
  const FoundationHome({super.key});

  @override
  State<FoundationHome> createState() => _FoundationHomeState();
}

class _FoundationHomeState extends State<FoundationHome> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final store = LocalStore();
  late final BodyPersistencePort persistence = store;
  BrainThinkingSnapshot? thinkingSnapshot;
  bool simpleThinking = true;
  static const int _imaginedMemoryOfferInterval = 5;
  bool automaticImaginedMemoryOffers = true;
  bool pendingImaginedMemoryOffer = false;
  late final BrainPort brainPort = LocalFoundationBrain(
    generate: (messages, {maxTokens = 220}) =>
        _generateChatReply(messages, maxTokens: maxTokens),
    onThinkingUpdate: (snapshot) {
      thinkingSnapshot = snapshot;
      if (mounted) setState(() {});
    },
  );
  PersonalityGeneratorSession personalitySession = PersonalityGeneratorSession();
  final controller = LlamaController();
  late final PlatformBodySpeech platformSpeech = PlatformBodySpeech(
    onStatus: (status) {
      if ((status == 'notListening' || status == 'done') && mounted) {
        setState(() => listening = false);
      }
    },
    onError: (message) {
      _recordDiagnostic('speech_error', 'Speech recognition error: $message.');
      if (mounted) setState(() {
        listening = false;
        voiceMode = false;
        error = 'Voice input error: $message';
      });
    },
  );
  late final BodySpeechPort speech = platformSpeech;
  late final PersonalityGeneratorPort personalityPort = LocalPersonalityGenerator(
    orientationQuestions: orientationQuestions,
    saveReflection: (answer) => store.setState('pre_orientation_reflection', answer),
    saveOrientationAnswer: (index, answer) => store.addAnswer(index, orientationQuestions[index], answer),
    loadProfile: () => store.getState('personality'),
    createProfile: _createStartingProfileImplementation,
    refreshProfile: ({required recentConversation, required memories}) =>
        _refreshPersonalityImplementation(
          recentConversation: recentConversation,
          memories: memories,
        ),
  );
  late final FoundationBodyModules bodyModules = FoundationBodyModules(
    brain: brainPort,
    personality: personalityPort,
    persistence: persistence,
    speech: speech,
  );
  final answerController = TextEditingController();
  final chatController = TextEditingController();
  final memoryController = TextEditingController();
  final topicController = TextEditingController();
  final scrollController = ScrollController();
  late final AnimationController lineController;
  bool speaking = false;

  bool ready = false;
  bool downloading = false;
  bool loadingModel = false;
  bool generating = false;
  bool modelLoaded = false;
  bool settingsOpen = false;
  bool voiceMode = false;
  bool listening = false;
  bool speechAvailable = false;
  double downloadProgress = 0;
  int page = 0;
  int answered = 0;
  int userTurnCount = 0;
  List<Map<String, Object?>> diagnosticEvents = [];
  DateTime sessionStartedAt = DateTime.now();
  String? latestDataReportPath;
  String? latestDataReportZipPath;
  String? dataReportSaveStatus;
  static const MethodChannel _dataReportChannel = MethodChannel('com.myaifoundation.myai_foundation/data_report');
  bool finalisingReport = false;
  String? error;
  String profile = 'Your personality will begin developing after orientation.';
  List<Map<String, Object?>> chatMessages = [];
  List<Map<String, Object?>> savedMemories = [];
  List<Map<String, Object?>> savedImaginedMemories = [];
  String? modelPath;
  String? preOrientationAnswer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    lineController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1250))..repeat();
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    lineController.dispose();
    answerController.dispose();
    chatController.dispose();
    memoryController.dispose();
    topicController.dispose();
    scrollController.dispose();
    platformSpeech.dispose();
    bodyModules.brain.dispose();
    controller.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      await store.open();
      final savedSessionStart = await store.getState('diagnostics_session_started_at');
      sessionStartedAt = DateTime.tryParse(savedSessionStart ?? '') ?? DateTime.now();
      await store.setState('diagnostics_session_started_at', sessionStartedAt.toUtc().toIso8601String());
      final a = await store.answers();
      final savedProfile = await store.getState('personality');
      simpleThinking = (await store.getState('thinking_detail_level')) != 'detailed';
      automaticImaginedMemoryOffers =
          (await store.getState('imagined_memory_offers_enabled')) != 'false';
      await _restorePersonalitySession(a);
      preOrientationAnswer = await store.getState('pre_orientation_reflection');
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, modelName));
      modelPath = await file.exists() ? file.path : null;
      chatMessages = (await store.messages()).reversed.toList();
      savedMemories = await store.memories();
      savedImaginedMemories = await store.imaginedMemories();
      diagnosticEvents = await store.diagnostics();
      latestDataReportPath = await store.getState('diagnostics_last_report_path');
      latestDataReportZipPath = await store.getState('diagnostics_last_report_zip_path');
      await _recordDiagnostic('app', 'App opened; local database ready.');
      answered = personalitySession.orientationAnswers.length;
      userTurnCount = chatMessages.where((m) => m['role'] == 'user').length;
      await platformSpeech.configureUkVoice(
        loadSavedVoice: () => store.getState('tts_voice'),
        saveVoice: (encodedVoice) => store.setState('tts_voice', encodedVoice),
      );
      if (savedProfile != null) profile = savedProfile;
      if (modelPath != null) {
        await _loadModel();
      }
      // Rebuild a missing profile from the answers already saved on this phone.
      // Never restart or repeat orientation just because the profile is absent.
      if (modelLoaded && personalitySession.stage == PersonalitySessionStage.curiosity && personalitySession.pendingCuriosityQuestion == null) {
        await _prepareCuriosityQuestion();
      }
      if (mounted) setState(() => ready = true);
    } catch (e) {
      await _recordDiagnostic('startup_error', 'Startup failed (${e.runtimeType}).');
      if (mounted) setState(() { error = 'Could not start local storage: $e'; ready = true; });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      _finaliseDataReport(closeApp: false);
    } else if (state == AppLifecycleState.resumed && store.db.isOpen) {
      sessionStartedAt = DateTime.now();
      store.setState('diagnostics_session_started_at', sessionStartedAt.toUtc().toIso8601String());
      _recordDiagnostic('session_resumed', 'App session resumed.');
    }
  }

  Future<void> _finaliseDataReport({required bool closeApp}) async {
    if (finalisingReport || !store.db.isOpen) {
      if (closeApp && savedToUserFolder) SystemNavigator.pop();
      return;
    }
    finalisingReport = true;
    var savedToUserFolder = false;
    if (mounted) setState(() {});
    try {
      final now = DateTime.now();
      final events = await store.diagnostics(limit: 250);
      final allEvents = await store.diagnostics(limit: 10000);
      final builder = const DataReportBuilder();
      final report = builder.build(
        generatedAt: now,
        sessionStartedAt: sessionStartedAt,
        appVersion: '0.4.0+3',
        platform: Platform.operatingSystem,
        operatingSystemVersion: Platform.operatingSystemVersion,
        modelLoaded: modelLoaded,
        speechAvailable: speechAvailable,
        databaseSchemaVersion: 4,
        eventCount: allEvents.length,
        events: events,
        processRssBytes: ProcessInfo.currentRss,
      );
      final dir = await getApplicationDocumentsDirectory();
      final reportsDir = Directory(p.join(dir.path, 'Diagnostics'));
      final stamp = now.toUtc().toIso8601String().replaceAll(':', '').replaceAll('-', '').replaceAll('.', '');
      final reportJson = builder.encode(report);
      final reportSummary = builder.summary(report);
      final file = await writeDataReport(
        directory: reportsDir,
        fileName: 'myai-data-report-$stamp.json',
        json: reportJson,
        summary: reportSummary,
      );
      final zip = await createDataReportZip(
        directory: reportsDir,
        baseName: 'myai-data-report-$stamp',
        json: reportJson,
        summary: reportSummary,
      );
      latestDataReportPath = file.path;
      latestDataReportZipPath = zip.path;
      if (closeApp) {
        final savedLocation = await _dataReportChannel.invokeMethod<String>(
          'saveReportToChosenFolder',
          {'fileName': p.basename(zip.path), 'bytes': await zip.readAsBytes()},
        );
        if (savedLocation == null || savedLocation.isEmpty) {
          dataReportSaveStatus = 'Folder selection cancelled. Your report remains safely inside MyAI; the app has not closed.';
          if (mounted) setState(() {});
          return;
        }
        dataReportSaveStatus = 'Saved successfully to your chosen folder.';
        savedToUserFolder = true;
      }
      await store.setState('diagnostics_last_report_path', file.path);
      await store.setState('diagnostics_last_report_zip_path', zip.path);
      await store.setState('diagnostics_session_started_at', now.toUtc().toIso8601String());
      sessionStartedAt = now;
      await store.addDiagnostic('report_generated', 'Privacy-safe technical data report generated.');
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Data report saved: ${p.basename(file.path)}')),
        );
      }
    } catch (e) {
      dataReportSaveStatus = 'Could not save the report (${e.runtimeType}). MyAI will remain open.';
      await _recordDiagnostic('report_error', 'Data report generation failed (${e.runtimeType}).');
      if (mounted) setState(() {});
    } finally {
      finalisingReport = false;
      if (mounted) setState(() {});
      if (closeApp) SystemNavigator.pop();
    }
  }

  Future<void> _recordDiagnostic(String category, String detail) async {
    try {
      await store.addDiagnostic(category, detail);
      diagnosticEvents = await store.diagnostics();
      if (mounted) setState(() {});
    } catch (_) {
      // Diagnostics must never prevent the main app from working.
    }
  }

  Future<String> _diagnosticReport() async {
    final events = await store.diagnostics(limit: 40);
    final answerRows = await store.answers();
    final memoryRows = await store.memories();
    final messageRows = await store.messages();
    final lines = <String>[
      'MyAI – The Foundation diagnostic report',
      'App version: 0.4.0',
      'Platform: Android ${Platform.operatingSystemVersion}',
      'Model: SmolLM2 360M (local llama.cpp)',
      'Model loaded: $modelLoaded',
      'Orientation answers saved: ${answerRows.length}/${orientationQuestions.length}',
      'Memories saved: ${memoryRows.length}',
      'Recent chat messages stored: ${messageRows.length}',
      'Generated: ${DateTime.now().toIso8601String()}',
      '',
      'Recent diagnostic events (newest first):',
      ...events.map((e) => '${e['created_at']} [${e['category']}] ${e['detail']}'),
      '',
      'Privacy: this report excludes chat text, orientation answers and memory contents.',
    ];
    return lines.join('\n');
  }

  Future<void> _copyDiagnosticReport() async {
    final report = await _diagnosticReport();
    await Clipboard.setData(ClipboardData(text: report));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Diagnostic report copied. Paste it into your chat with ChatGPT.')));
  }

  Future<void> _toggleVoice() async {
    if (voiceMode && !listening) {
      await speech.stopSpeaking();
      if (mounted) setState(() => voiceMode = false);
      await _recordDiagnostic('voice', 'Voice conversation mode turned off.');
      return;
    }
    if (listening) {
      await speech.stopListening();
      if (mounted) setState(() { listening = false; voiceMode = false; });
      await _recordDiagnostic('voice', 'Voice input stopped by user.');
      return;
    }
    try {
      if (mounted) setState(() { voiceMode = true; listening = true; error = null; });
      await speech.startListening((transcript) async {
        chatController.text = transcript;
        if (mounted) setState(() => listening = false);
        await speech.stopListening();
        await _sendMessage();
      });
      speechAvailable = await speech.isAvailable;
      await _recordDiagnostic('voice', 'Voice input started.');
    } catch (e) {
      await _recordDiagnostic('speech_error', 'Could not start voice input (${e.runtimeType}).');
      if (mounted) setState(() {
        listening = false;
        voiceMode = false;
        error = 'Could not start the microphone: $e';
      });
    }
  }

  Future<void> _speakReply(String reply) async {
    try {
      await speech.stopSpeaking();
      if (mounted) setState(() => speaking = true);
      await speech.speak(reply);
      if (mounted) setState(() => speaking = false);
      await _recordDiagnostic('voice_reply', 'Text-to-speech reply completed.');
    } catch (e) {
      if (mounted) setState(() => speaking = false);
      await _recordDiagnostic('tts_error', 'Text-to-speech failed (${e.runtimeType}).');
    }
  }

  Future<void> _downloadModel() async {
    if (downloading || loadingModel) return;
    setState(() { downloading = true; error = null; downloadProgress = 0; });
    final dir = await getApplicationDocumentsDirectory();
    final destination = File(p.join(dir.path, modelName));
    final partial = File(destination.path + '.part');
    final client = http.Client();
    try {
      final response = await client.send(http.Request('GET', Uri.parse(modelUrl)));
      if (response.statusCode != 200) throw Exception('Model download returned HTTP ' + response.statusCode.toString());
      final total = response.contentLength ?? modelBytes;
      var received = 0;
      final sink = partial.openWrite();
      try {
        await for (final chunk in response.stream) {
          sink.add(chunk);
          received += chunk.length;
          if (mounted) setState(() => downloadProgress = (received / total).clamp(0, 1).toDouble());
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      if (response.contentLength != null && received != response.contentLength) {
        throw Exception('The model download was interrupted ($received of ${response.contentLength} bytes). Please try again.');
      }
      if (received < 200000000) throw Exception('The model download looks incomplete. Please try again.');
      if (await destination.exists()) await destination.delete();
      await partial.rename(destination.path);
      modelPath = destination.path;
      await _loadModel();
      await _recordDiagnostic('model_download', 'Model downloaded successfully (${received} bytes).');
    } catch (e) {
      await _recordDiagnostic('model_download_error', 'Model download failed (${e.runtimeType}).');
      if (await partial.exists()) await partial.delete();
      if (mounted) setState(() => error = 'Model setup failed: $e');
    } finally {
      client.close();
      if (mounted) setState(() => downloading = false);
    }
  }

  Future<void> _loadModel() async {
    if (modelPath == null || loadingModel) return;
    setState(() { loadingModel = true; error = null; });
    try {
      await controller.loadModel(modelPath: modelPath!, threads: 2, contextSize: 1024, gpuLayers: 0);
      await bodyModules.brain.initialize();
      if (mounted) setState(() { loadingModel = false; modelLoaded = true; });
      await _recordDiagnostic('model', 'Local model loaded successfully.');
      final activePersonalityVersion = await store.getState('personality_generator_version');
      if (personalitySession.stage == PersonalitySessionStage.personality &&
          activePersonalityVersion != '0.0.1') {
        await bodyModules.personality.createStartingProfile();
        await _recordDiagnostic('personality_migration', 'Rebuilt the developing profile with Personality Generator 0.0.1 from the preserved 41-answer source.');
      }
    } catch (e) {
      await _recordDiagnostic('model_load_error', 'Model load failed (${e.runtimeType}).');
      if (mounted) setState(() { loadingModel = false; modelLoaded = false; error = 'The model could not load on this phone: $e'; });
    }
  }

  Future<String> _generate(List<ChatMessage> messages, {int maxTokens = 220}) async {
    final output = StringBuffer();
    await for (final token in controller.generateChat(
      messages: messages,
      template: 'chatml',
      maxTokens: maxTokens,
      temperature: 0.7,
      topP: 0.9,
      repeatPenalty: 1.12,
    )) {
      output.write(token);
      if (mounted) setState(() {});
    }
    final result = output.toString().trim();
    if (result.isEmpty) {
      await _recordDiagnostic('empty_model_reply', 'The local model returned an empty response.');
      throw Exception('The local model returned an empty response.');
    }
    return result;
  }

  Future<void> _submitPreOrientationAnswer() async {
    final text = answerController.text.trim();
    if (text.isEmpty || generating || preOrientationAnswer != null) return;
    setState(() { generating = true; error = null; });
    try {
      await bodyModules.personality.savePreOrientationReflection(text);
      personalitySession.preliminaryAnswer = PersonalityAnswer(question: preOrientationQuestion, answer: text);
      await _savePersonalitySession();
      preOrientationAnswer = text;
      answerController.clear();
      await _recordDiagnostic('pre_orientation', 'Pre-orientation reflection saved.');
      if (answered >= orientationQuestions.length && modelLoaded) {
        try {
          await _refreshPersonality();
        } catch (e) {
          await _recordDiagnostic('profile_refresh_error', 'Could not refresh the existing profile after pre-orientation (${e.runtimeType}).');
        }
      }
    } catch (e) {
      await _recordDiagnostic('pre_orientation_error', 'Could not save pre-orientation reflection (${e.runtimeType}).');
      if (mounted) setState(() => error = 'Could not save your answer: $e');
    } finally {
      if (mounted) setState(() => generating = false);
    }
  }

  Future<void> _restorePersonalitySession(List<Map<String, Object?>> legacyAnswers) async {
    // Prefer the current session, but recover from an invalid/corrupt snapshot
    // rather than allowing one bad local record to prevent the app starting.
    final candidates = [
      ('0.0.1', await store.getState('personality_session_0_0_1')),
      ('0.0.0', await store.getState('personality_session_0_0_0')),
    ];
    for (final candidate in candidates) {
      final saved = candidate.$2;
      if (saved == null) continue;
      try {
        personalitySession = PersonalityGeneratorSession.fromJson(
          Map<String, Object?>.from(jsonDecode(saved) as Map),
        );
        if (candidate.$1 != '0.0.1') {
          await _savePersonalitySession();
          await _recordDiagnostic('personality_session_migration', 'Recovered the compatible 0.0.0 session into the 0.0.1 session slot.');
        }
        return;
      } catch (e) {
        // Keep the original serialized snapshot available for recovery.
        await store.setState('personality_session_recovery_${candidate.$1}', saved);
        await _recordDiagnostic('personality_session_recovery', 'Could not load the ${candidate.$1} session snapshot (${e.runtimeType}); preserved it for recovery.');
      }
    }

    personalitySession = PersonalityGeneratorSession();
    final reflection = await store.getState('pre_orientation_reflection');
    if (reflection != null && reflection.trim().isNotEmpty) {
      personalitySession.preliminaryAnswer = PersonalityAnswer(question: preOrientationQuestion, answer: reflection);
    }

    // Older builds stored orientation answers without paired curiosity
    // exchanges. Migrate the original answers in order and let the new session
    // collect only the missing follow-ups. Never invent answers or discard
    // legacy rows; the original database rows and backup remain untouched.
    if (legacyAnswers.isNotEmpty) {
      await store.setState('legacy_orientation_answers_preserved_0_0_1', jsonEncode(legacyAnswers));
      if (personalitySession.preliminaryAnswer != null) {
        final validLegacyRows = legacyAnswers.asMap().entries
            .where((entry) =>
                (entry.value['answer'] as String?)?.trim().isNotEmpty ?? false)
            .take(20)
            .toList();
        final migrated = validLegacyRows.asMap().entries.map((migratedEntry) {
          final index = migratedEntry.key;
          final row = migratedEntry.value.value;
          final question = (row['question'] as String?)?.trim();
          final answer = (row['answer'] as String).trim();
          return PersonalityAnswer(
            question: question == null || question.isEmpty
                ? orientationQuestions[index]
                : question,
            answer: answer,
          );
        }).toList();
        personalitySession = PersonalityGeneratorSession(
          preliminaryAnswer: personalitySession.preliminaryAnswer,
          orientationAnswers: migrated,
        );
        await _recordDiagnostic(
          'orientation_migration',
          'Migrated ${migrated.length} valid legacy orientation answers. MyAI will now ask the missing curiosity follow-ups in their original order.',
        );
        if (migrated.length != legacyAnswers.length && legacyAnswers.length <= 20) {
          await _recordDiagnostic(
            'orientation_migration_warning',
            'Some legacy rows had empty answers and were not added to the active session; every original row remains preserved in the backup.',
          );
        }
        if (legacyAnswers.length > 20) {
          await _recordDiagnostic(
            'orientation_migration_warning',
            'The legacy database contains more than 20 orientation rows; all original rows remain preserved in the backup.',
          );
        }
      } else {
        await _recordDiagnostic(
          'orientation_migration_waiting',
          'Legacy orientation answers were preserved. They cannot be placed into the active session until the preliminary reflection is available.',
        );
      }
    }
    await _savePersonalitySession();
  }

  Future<void> _savePersonalitySession() async {
    await store.setState('personality_session_0_0_1', jsonEncode(personalitySession.toJson()));
  }

  Future<void> _prepareCuriosityQuestion() async {
    if (personalitySession.stage != PersonalitySessionStage.curiosity || personalitySession.pendingCuriosityQuestion != null) return;
    final prompt = personalitySession.buildCuriosityQuestionPrompt();
    final question = await _generate([
      ChatMessage(role: 'system', content: 'You are MyAI during its curious orientation. Return exactly one specific, open-ended follow-up question and nothing else.'),
      ChatMessage(role: 'user', content: prompt),
    ], maxTokens: 90);
    personalitySession.setPendingCuriosityQuestion(normalizeCuriosityQuestion(question));
    await _savePersonalitySession();
  }

  Future<void> _retryCuriosityQuestion() async {
    if (generating ||
        personalitySession.stage != PersonalitySessionStage.curiosity ||
        personalitySession.pendingCuriosityQuestion != null) {
      return;
    }
    setState(() { generating = true; error = null; });
    try {
      await _prepareCuriosityQuestion();
      await _recordDiagnostic('curiosity_retry', 'A missing curiosity follow-up was generated successfully.');
    } catch (e) {
      await _recordDiagnostic('curiosity_retry_error', 'Could not regenerate the curiosity follow-up (${e.runtimeType}).');
      if (mounted) setState(() => error = 'Could not prepare the follow-up. Please try again: $e');
    } finally {
      if (mounted) setState(() => generating = false);
    }
  }

  Future<void> _submitAnswer() async {
    final text = answerController.text.trim();
    if (text.isEmpty || generating) return;
    setState(() { generating = true; error = null; });
    try {
      if (personalitySession.stage == PersonalitySessionStage.orientation) {
        personalitySession.submitOrientationAnswer(text);
        await bodyModules.personality.saveOrientationAnswer(personalitySession.orientationAnswers.length - 1, text);
        answered = personalitySession.orientationAnswers.length;
        await _savePersonalitySession();
        await _prepareCuriosityQuestion();
        await _recordDiagnostic('orientation', 'Orientation answer $answered/20 saved; curiosity follow-up prepared.');
      } else if (personalitySession.stage == PersonalitySessionStage.curiosity) {
        personalitySession.submitCuriosityAnswer(text);
        await _savePersonalitySession();
        await _recordDiagnostic('curiosity', 'Curiosity follow-up ' + personalitySession.curiosityExchanges.length.toString() + '/20 saved.');
        if (personalitySession.stage == PersonalitySessionStage.personality) {
          await bodyModules.personality.createStartingProfile();
          if (mounted) setState(() => page = 1);
        } else {
          await _prepareCuriosityQuestion();
        }
      } else {
        throw StateError('The personality orientation is not waiting for an answer.');
      }
      answerController.clear();
    } catch (e) {
      await _recordDiagnostic('orientation_error', 'Could not save orientation step (' + e.runtimeType.toString() + ').');
      if (mounted) setState(() => error = 'Could not save this answer: $e');
    } finally {
      if (mounted) setState(() => generating = false);
    }
  }

  Future<String> _createStartingProfileImplementation() async {
    final source = personalitySession.buildSource(createdAt: DateTime.now());
    await store.setState('personality_source_data_0_0_1', jsonEncode(source.toJson()));
    await store.setState('personality_generator_version', '0.0.1');
    final prompt = bodyModules.personality.buildInitialCorePrompt(source);
    final result = await _generate([
      ChatMessage(role: 'system', content: 'Create the tentative, revisable starting personality core from the complete immutable master source. Respect every instruction in the source-building prompt.'),
      ChatMessage(role: 'user', content: prompt),
    ], maxTokens: 420);
    profile = result;
    await store.setState('personality_core_0_0_1', profile);
    await store.setState('personality', profile);
    await _recordDiagnostic('personality', 'Personality Generator 0.0.1 core created from all 41 source Q&A pairs.');
    return profile;
  }

  Future<String> _generateChatReply(List<ChatMessage> messages, {int maxTokens = 220}) async {
    final first = messages.isNotEmpty ? messages.first : null;
    final reply = await _generate(messages, maxTokens: maxTokens);
    if (!isGenericRefusal(reply)) return reply;

    // Some small local models over-refuse ordinary conversation. Retry once
    // with the same context and an explicit instruction to answer benign input.
    final retryMessages = List<ChatMessage>.from(messages);
    if (first != null && first.role == 'system') {
      retryMessages[0] = ChatMessage(
        role: 'system',
        content: first.content +
            '\nThe user is making an ordinary, harmless conversational request. '
            'Answer it directly and naturally. Do not give a generic refusal. '
            'If it is a greeting, greet the user.',
      );
    }
    final retry = await _generate(retryMessages, maxTokens: maxTokens);
    if (!isGenericRefusal(retry)) return retry;
    return "I'm here. I couldn't form a useful reply just then. Could you try saying that another way?";
  }

  Future<String> _collectBrainReply({
    required List<BodyChatMessage> conversation,
    required String userMessage,
    required List<BodyMemory> memories,
  }) async {
    final output = StringBuffer();
    await for (final chunk in bodyModules.brain.respond(
      conversation: conversation,
      userMessage: userMessage,
      developingProfile: profile,
      memories: memories,
    )) {
      output.write(chunk);
    }
    final reply = output.toString().trim();
    if (reply.isEmpty) throw StateError('Brain returned an empty response.');
    return reply;
  }

  Future<void> _sendMessage() async {
    final text = chatController.text.trim();
    if (text.isEmpty || generating) return;
    chatController.clear();
    await persistence.saveMessage(BodyChatMessage(role: 'user', content: text));
    setState(() {
      chatMessages.add({'role': 'user', 'body': text});
      generating = true;
      error = null;
    });
    try {
      final recent = chatMessages.length > 8 ? chatMessages.sublist(chatMessages.length - 8) : chatMessages;
      final brainMemories = savedMemories.map((m) => BodyMemory(
        id: m['id'] as int,
        topic: m['topic'] as String,
        content: m['body'] as String,
        createdAt: DateTime.tryParse(m['created_at'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0),
      )).toList();
      final conversation = recent.map((m) => BodyChatMessage(
        role: m['role'] as String,
        content: m['body'] as String,
      )).toList();
      final reply = greetingReply(text) ?? await _collectBrainReply(
        conversation: conversation,
        userMessage: text,
        memories: brainMemories,
      );
      await _recordDiagnostic('chat_success', 'Text chat reply generated successfully.');
      await persistence.saveMessage(BodyChatMessage(role: 'assistant', content: reply));
      if (mounted) setState(() => chatMessages.add({'role': 'assistant', 'body': reply}));
      if (voiceMode) await _speakReply(reply);
      userTurnCount++;
      if (automaticImaginedMemoryOffers &&
          userTurnCount % _imaginedMemoryOfferInterval == 0 &&
          savedImaginedMemories.isNotEmpty && mounted) {
        setState(() => pendingImaginedMemoryOffer = true);
      }
      if (userTurnCount > 0 && userTurnCount % 5 == 0) {
        await _refreshPersonality();
      }
    } catch (e) {
      await _recordDiagnostic('chat_error', 'Text chat failed (${e.runtimeType}).');
      if (mounted) setState(() => error = 'Local AI error: $e');
    } finally {
      if (mounted) setState(() => generating = false);
    }
  }

  Future<void> _refreshPersonality() async {
    final recentRows = await store.messages(limit: 10);
    final recentConversation = recentRows.reversed.map((message) => BodyChatMessage(
      role: message['role'] as String,
      content: message['body'] as String,
    )).toList();
    await bodyModules.personality.refreshDevelopingProfile(
      recentConversation: recentConversation,
      memories: await persistence.loadMemories(),
    );
  }

  Future<String> _refreshPersonalityImplementation({
    required List<BodyChatMessage> recentConversation,
    required List<BodyMemory> memories,
  }) async {
    final immutableSource = await store.getState('personality_source_data_0_0_1') ??
        await store.getState('personality_source_data_0_0_0');
    // Stage 1: Brain prepares the raw recent experience for Personality.
    // Stage 2: the local model performs the interpretation explicitly.
    // Stage 3: Personality evolves from that interpreted record and relevant
    // processed Memory. Keep the immutable 41-answer source untouched.
    final experiencePrompt = bodyModules.brain.buildExperienceInterpretationPrompt(
      developingProfile: profile,
      recentConversation: recentConversation,
    );
    final interpretedExperience = await _generate([
      ChatMessage(
        role: 'system',
        content: 'You are the Brain experience-preparation stage for MyAI – The Foundation. Examine the recent conversation as evidence only. Identify concrete information, recurring themes, possible interests, questions, preferences and learning signals. Separate direct observations from hypotheses. Do not create or save memories, infer stable traits from one event, or claim human feelings. Return a concise, structured experience record for Personality to interpret.',
      ),
      ChatMessage(role: 'user', content: experiencePrompt),
    ], maxTokens: 240);
    final brainMemories = memories;
    final retrievalQuery = recentConversation
        .map((message) => message.content)
        .join(' ');
    final relevantMemories = bodyModules.brain.retrieve(
      query: retrievalQuery,
      memories: brainMemories,
      limit: 8,
    ).map((memory) => '${memory.topic}: ${memory.content}').join('\n');
    final evolutionPrompt = bodyModules.personality.buildEvolutionPrompt(
      currentProfile: profile,
      experienceInterpretation: interpretedExperience,
      relevantMemories: relevantMemories,
      immutableSourceJson: immutableSource ?? 'Not yet completed.',
    );
    final updated = await _generate([
      ChatMessage(role: 'system', content: 'You are Personality Generator 0.0.1. Update the evolving personality from Brain-interpreted experiences and retrieved Memory. Keep the original 41-answer source immutable. Separate evidence from hypotheses, retain uncertainty and contradictions, and do not claim human feelings or consciousness.'),
      ChatMessage(role: 'user', content: evolutionPrompt),
    ], maxTokens: 300);
    profile = updated;
    await store.setState('personality_core_0_0_1', profile);
    await store.setState('personality', profile);
    if (mounted) setState(() {});
    return profile;
  }

  Future<void> _deleteMemory(int id) async {
    await persistence.deleteMemory(id);
    savedMemories = await store.memories();
    if (mounted) setState(() {});
  }

  Future<void> _shareRandomImaginedMemory() async {
    final fictionalRecords = await store.imaginedMemories();
    if (fictionalRecords.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('There are no imagined memories to share yet. Create one first.')),
      );
      return;
    }
    final selected = fictionalRecords[math.Random().nextInt(fictionalRecords.length)];
    final topic = (selected['topic'] as String?)?.trim();
    final storedContent = (selected['body'] as String?)?.trim() ?? '';
    final content = storedContent.replaceFirst(
      RegExp(r'^IMAGINED MEMORY — FICTIONAL, NOT AN ACTUAL EVENT\.?\s*', caseSensitive: false),
      '',
    ).trim();
    final message = '✨ A little fictional memory${topic == null || topic.isEmpty ? '' : ' about $topic'} for you:\n\n$content\n\n(Fictional — this did not happen in real life.)';
    await persistence.saveMessage(BodyChatMessage(role: 'assistant', content: message));
    if (mounted) {
      setState(() {
        pendingImaginedMemoryOffer = false;
        chatMessages.add({'role': 'assistant', 'body': message});
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('MyAI shared a fictional memory in your chat.')),
      );
    }
  }

  Future<void> _deleteImaginedMemory(int id) async {
    await persistence.deleteImaginedMemory(id);
    savedImaginedMemories = await store.imaginedMemories();
    if (mounted) setState(() {});
  }

  Future<void> _showMemoryProvenance({
    required String memoryType,
    required int memoryId,
  }) async {
    final record = await bodyModules.persistence.loadMemoryProvenance(
      memoryType: memoryType,
      memoryId: memoryId,
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(memoryType == 'imagined'
            ? 'Fiction source and interpretation'
            : 'Original source and interpretation'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('ORIGINAL SOURCE',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(record == null
                  ? 'No provenance record is available.'
                  : record.hasOriginalSource
                      ? record.rawSource
                      : 'The original source was not retained by the older version of MyAI.'),
              const SizedBox(height: 16),
              const Text('PERSONALITY INTERPRETATION',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(record?.interpretedContent ??
                  'No interpretation record is available.'),
              if (record != null && !record.hasOriginalSource) ...[
                const SizedBox(height: 12),
                const Text(
                  'Legacy record: original source unavailable. MyAI has not reconstructed or guessed it.',
                  style: TextStyle(color: Colors.orangeAccent),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveMemory({bool imagined = false}) async {
    final raw = memoryController.text.trim();
    if (raw.isEmpty || generating) return;
    setState(() { generating = true; error = null; });
    try {
      final topic = topicController.text.trim().isEmpty ? 'general' : topicController.text.trim();
      final interpreted = await _generate([
        ChatMessage(role: 'system', content: imagined
          ? 'Create a fictional memory only because the user explicitly chose the imagined-memory action. Label it exactly IMAGINED MEMORY — FICTIONAL, NOT AN ACTUAL EVENT. Never present it as an actual event or factual personal history.'
          : 'Interpret new information as MyAI Personality before it is committed to factual Brain Memory. Preserve factual content and uncertainty. Never invent an event as fact. If the information is fictional or imagined, do not store it as factual memory; use the imagined-memory action instead.'),
        ChatMessage(role: 'user', content: bodyModules.personality.buildMemoryInterpretationPrompt(currentProfile: profile, topic: topic, rawInformation: raw)),
      ], maxTokens: 220);
      // Memory receives only the Personality-processed record.
      // Raw input is evidence for interpretation, not copied into Memory.
      final processedRecord = 'Personality-processed memory record: $interpreted';
      if (imagined) {
        final labelled = processedRecord.contains('IMAGINED MEMORY — FICTIONAL, NOT AN ACTUAL EVENT')
            ? processedRecord
            : 'IMAGINED MEMORY — FICTIONAL, NOT AN ACTUAL EVENT. $processedRecord';
        await persistence.saveImaginedMemoryWithProvenance(
          topic: topic,
          rawSource: raw,
          interpretedContent: labelled,
        );
      } else {
        await persistence.saveMemoryWithProvenance(
          topic: topic,
          rawSource: raw,
          interpretedContent: processedRecord,
        );
      }
      memoryController.clear();
      topicController.clear();
      savedMemories = await store.memories();
      savedImaginedMemories = await store.imaginedMemories();
      await _recordDiagnostic('memory', imagined
          ? 'Fictional information and its original source committed to the separate imagined-memory/provenance stores.'
          : 'Original source and Personality interpretation committed separately with factual Brain Memory.');
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => error = 'Could not interpret and save this memory: $e');
    } finally {
      if (mounted) setState(() => generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ready) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('MyAI', style: TextStyle(fontWeight: FontWeight.bold)),
          Text('SOUL', style: TextStyle(fontSize: 10, letterSpacing: 1.4)),
        ]),
        actions: [
          IconButton(
            tooltip: settingsOpen ? 'Close settings' : 'Settings',
            onPressed: () => setState(() => settingsOpen = !settingsOpen),
            icon: Icon(settingsOpen ? Icons.close : Icons.settings_outlined),
          ),
        ],
      ),
      body: _body(),
    );
  }

  Widget _body() {
    if (!modelLoaded || loadingModel || downloading) return _setupPage();
    if (preOrientationAnswer == null) return _preOrientationPage();
    if (personalitySession.stage != PersonalitySessionStage.personality) return _orientationPage();
    if (settingsOpen) return _settingsPage();
    return _chatPage();
  }

  Future<void> _setAutomaticImaginedMemoryOffers(bool enabled) async {
    setState(() {
      automaticImaginedMemoryOffers = enabled;
      if (!enabled) pendingImaginedMemoryOffer = false;
    });
    await store.setState('imagined_memory_offers_enabled', enabled ? 'true' : 'false');
  }

  Widget _settingsPage() {
    if (page == 2) return _memoryPage();
    if (page == 3) return _profilePage();
    if (page == 4) return _diagnosticsPage();
    if (page == 5) return _thinkingPage();
    if (page == 6) return _dataReportPage();
    return ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Settings', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text('Everything else, kept out of your way while you talk to MyAI.'),
      const SizedBox(height: 14),
      Card(child: Column(children: [
        ListTile(leading: const Icon(Icons.bookmark_outline), title: const Text('Memories'), subtitle: const Text('Information you have chosen to save'), trailing: const Icon(Icons.chevron_right), onTap: () => setState(() => page = 2)),
        const Divider(height: 1),
        ListTile(leading: const Icon(Icons.psychology_outlined), title: const Text('Developing mind'), subtitle: const Text('MyAI’s evolving personality foundation'), trailing: const Icon(Icons.chevron_right), onTap: () => setState(() => page = 3)),
        const Divider(height: 1),
        ListTile(leading: const Icon(Icons.psychology_alt_outlined), title: const Text('Thinking interface'), subtitle: const Text('See what MyAI is using and how it reached a response'), trailing: const Icon(Icons.chevron_right), onTap: () => setState(() => page = 5)),
        const Divider(height: 1),
        SwitchListTile(
          secondary: const Icon(Icons.auto_awesome_outlined),
          title: const Text('Fictional memory offers'),
          subtitle: const Text('Let MyAI occasionally offer to share a saved fictional memory.'),
          value: automaticImaginedMemoryOffers,
          onChanged: _setAutomaticImaginedMemoryOffers,
        ),
        const Divider(height: 1),
        ListTile(leading: const Icon(Icons.assessment_outlined), title: const Text('Data Report'), subtitle: const Text('Generate a technical report and close MyAI'), trailing: const Icon(Icons.chevron_right), onTap: () => setState(() => page = 6)),
        const Divider(height: 1),
        ListTile(leading: const Icon(Icons.build_circle_outlined), title: const Text('Diagnostics'), subtitle: const Text('Technical events and diagnostic history'), trailing: const Icon(Icons.chevron_right), onTap: () => setState(() => page = 4)),
        const Divider(height: 1),
        const ListTile(leading: Icon(Icons.info_outline), title: Text('About'), subtitle: Text('MyAI – The Foundation · 0.4.0')),
      ])),
      const SizedBox(height: 12),
      const Text('Voice conversation uses your phone’s speech recognition and built-in text-to-speech services. Microphone permission is requested when you first tap Speak.', style: TextStyle(color: Colors.white70)),
    ]);
  }

  Widget _setupPage() => ListView(padding: const EdgeInsets.all(22), children: [
        const SizedBox(height: 24),
        const Text('A mind that develops', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        const Text('MyAI runs its language model directly on this phone. Once the model is installed, chatting works offline. No AI subscription, API key or daily provider allowance.'),
        const SizedBox(height: 24),
        Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('PHONE MODEL', style: TextStyle(letterSpacing: 1.4, fontSize: 11)),
          const SizedBox(height: 6),
          const Text('SmolLM2 · 360 million parameters · 4-bit', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('About 271 MB to download. This small model is chosen to give the Xperia L3 a better chance of running locally. Response quality is more limited than a large cloud model.'),
          const SizedBox(height: 12),
          if (downloading) LinearProgressIndicator(value: downloadProgress),
          if (downloading) Text('Downloading ' + (downloadProgress * 100).toStringAsFixed(0) + '%'),
          if (loadingModel) const Text('Loading the model into phone memory…'),
          if (!downloading && !loadingModel) FilledButton.icon(onPressed: _downloadModel, icon: const Icon(Icons.download), label: const Text('Download free model')),
        ]))),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 16), child: Text(error!, style: const TextStyle(color: Colors.orangeAccent))),
        const SizedBox(height: 12),
        const Text('The model is downloaded once from Hugging Face. Use Wi-Fi if you want to avoid mobile data usage. Model and personal data stay in this app on your phone.', style: TextStyle(color: Colors.white70)),
      ]);

  Widget _preOrientationPage() => ListView(padding: const EdgeInsets.all(22), children: [
        const Text('BEFORE WE BEGIN', style: TextStyle(letterSpacing: 1.5, fontSize: 12, color: Colors.tealAccent)),
        const SizedBox(height: 30),
        const Text(preOrientationQuestion, style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        const Text('Take your time. Your answer will become part of the foundation MyAI uses when reflecting on the answers in its orientation.'),
        const SizedBox(height: 22),
        TextField(controller: answerController, minLines: 5, maxLines: 9, decoration: const InputDecoration(hintText: 'Take your time…')),
        const SizedBox(height: 16),
        FilledButton(onPressed: generating ? null : _submitPreOrientationAnswer, child: Text(generating ? 'Saving…' : 'Begin orientation')),
        if (error != null) Text(error!, style: const TextStyle(color: Colors.orangeAccent)),
      ]);

  Widget _orientationPage() {
    final isCuriosity = personalitySession.stage == PersonalitySessionStage.curiosity;
    final questionText = isCuriosity ? (personalitySession.pendingCuriosityQuestion ?? 'Thinking of a follow-up question…') : orientationQuestions[personalitySession.orientationAnswers.length];
    final stepNumber = isCuriosity ? personalitySession.curiosityExchanges.length + 1 : personalitySession.orientationAnswers.length + 1;
    return ListView(padding: const EdgeInsets.all(22), children: [
      Text((isCuriosity ? 'FOLLOWING MY CURIOSITY  ·  ' : 'GETTING TO KNOW YOU  ·  ') + stepNumber.toString().padLeft(2, '0') + ' / 20', style: const TextStyle(letterSpacing: 1.5, fontSize: 12, color: Colors.tealAccent)),
      const SizedBox(height: 14),
      LinearProgressIndicator(value: isCuriosity ? (personalitySession.curiosityExchanges.length + 0.5) / 20 : answered / orientationQuestions.length),
      const SizedBox(height: 30),
      Text(questionText, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      Text(isCuriosity ? 'Something in your answer made me curious. I would like to explore that thought a little further.' : 'There are no right answers. Your responses form a starting point, not a finished personality.'),
      const SizedBox(height: 22),
      if (isCuriosity && personalitySession.pendingCuriosityQuestion == null)
        FilledButton.icon(
          onPressed: generating ? null : _retryCuriosityQuestion,
          icon: const Icon(Icons.refresh),
          label: Text(generating ? 'Preparing question…' : 'Try generating the question again'),
        )
      else ...[
        TextField(controller: answerController, minLines: 5, maxLines: 9, decoration: const InputDecoration(hintText: 'Take your time…')),
        const SizedBox(height: 16),
        FilledButton(onPressed: generating ? null : _submitAnswer, child: Text(generating ? 'Working…' : isCuriosity ? 'Answer follow-up' : 'Save answer')),
      ],
      if (error != null) Text(error!, style: const TextStyle(color: Colors.orangeAccent)),
    ]);
  }

  Widget _chatPage() => Column(children: [
        Expanded(child: ListView(
          padding: FoundationVisualSpec.chatContentPadding,
          children: [
            AnimatedBuilder(animation: lineController, builder: (context, _) => CustomPaint(
              size: const Size(double.infinity, FoundationVisualSpec.soulLineHeight),
              painter: SoulLinePainter(phase: lineController.value, active: listening || generating || speaking),
            )),
            const SizedBox(height: 12),
            Center(child: Text(
              listening ? 'Listening…' : speaking ? 'Speaking…' : generating ? 'Thinking…' : 'MyAI · The Foundation',
              style: const TextStyle(color: Colors.tealAccent, letterSpacing: 0.6),
            )),
            const SizedBox(height: 16),
            if (chatMessages.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(vertical: 36), child: Text('I’m here. What shall we explore?', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70))),
            for (final message in chatMessages)
              Align(
                alignment: message['role'] == 'user' ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 310),
                  margin: const EdgeInsets.symmetric(vertical: 5),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: message['role'] == 'user' ? FoundationVisualSpec.userBubble : FoundationVisualSpec.assistantBubble,
                    borderRadius: BorderRadius.circular(FoundationVisualSpec.messageBubbleRadius),
                  ),
                  child: Text(message['body'] as String, style: FoundationVisualSpec.messageTextStyle),
                ),
              ),
            if (generating) const Padding(padding: EdgeInsets.all(10), child: Text('Thinking…', style: TextStyle(color: Colors.tealAccent))),
            if (pendingImaginedMemoryOffer && savedImaginedMemories.isNotEmpty)
              Card(margin: const EdgeInsets.fromLTRB(0, 8, 0, 8), child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('I have a little fictional memory to share. Would you like to hear it?', style: TextStyle(fontSize: 14)),
                const SizedBox(height: 8),
                Row(children: [
                  TextButton.icon(onPressed: _shareRandomImaginedMemory, icon: const Icon(Icons.auto_awesome), label: const Text('Share one')),
                  TextButton(onPressed: () => setState(() => pendingImaginedMemoryOffer = false), child: const Text('Not now')),
                ]),
              ]))),
          ],
        )),
        if (error != null) Padding(padding: const EdgeInsets.all(8), child: Text(error!, style: const TextStyle(color: Colors.orangeAccent))),
        SafeArea(child: Padding(padding: FoundationVisualSpec.composerPadding, child: Row(children: [
          Expanded(child: TextField(controller: chatController, minLines: 1, maxLines: 2, textInputAction: TextInputAction.send, onSubmitted: (_) => _sendMessage(), decoration: const InputDecoration(hintText: 'Talk to MyAI…'))),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: generating ? null : _sendMessage, tooltip: 'Send', icon: const Icon(Icons.arrow_upward)),
          IconButton.filledTonal(onPressed: generating ? null : _toggleVoice, tooltip: listening ? 'Stop listening' : 'Speak', icon: Icon(listening ? Icons.mic : Icons.mic_none)),
        ]))),
      ]);

  Widget _memoryPage() => ListView(padding: const EdgeInsets.all(18), children: [
        TextButton.icon(onPressed: () => setState(() => page = 1), icon: const Icon(Icons.arrow_back), label: const Text('Back to settings')),
        const Text('Memories', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const Text('Information you choose to save. Imagined memories must be clearly labelled as fiction, never as real events. Stored only on this phone.'),
        const SizedBox(height: 16),
        TextField(controller: topicController, decoration: const InputDecoration(hintText: 'Topic (optional)')),
        const SizedBox(height: 8),
        TextField(controller: memoryController, minLines: 3, maxLines: 5, decoration: const InputDecoration(hintText: 'Something to remember…')),
        const SizedBox(height: 8),
        FilledButton(onPressed: generating ? null : () => _saveMemory(), child: const Text('Save factual memory')),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: generating ? null : () => _saveMemory(imagined: true), icon: const Icon(Icons.auto_awesome_outlined), label: const Text('Save imagined memory (fiction)')),
        const SizedBox(height: 18),
        const Text('Factual memories', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const Text('Only these memories are supplied as evidence for factual personal-history answers.'),
        for (final m in savedMemories) Card(child: ListTile(
          title: Text(m['topic'] as String),
          subtitle: Text(m['body'] as String),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
             IconButton(
               tooltip: 'View original source and interpretation',
               icon: const Icon(Icons.source_outlined),
               onPressed: () => _showMemoryProvenance(memoryType: 'factual', memoryId: m['id'] as int),
             ),
             IconButton(
               tooltip: 'Delete memory',
               icon: const Icon(Icons.delete_outline),
               onPressed: () => _deleteMemory(m['id'] as int),
             ),
           ]),
        )),
        const SizedBox(height: 18),
        const Text('Imagined memories', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const Text('Fictional creations stored separately. These are never evidence that an event happened.'),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: savedImaginedMemories.isEmpty ? null : _shareRandomImaginedMemory,
          icon: const Icon(Icons.auto_awesome),
          label: const Text('Share a random fictional memory'),
        ),
        for (final m in savedImaginedMemories) Card(child: ListTile(
          leading: const Icon(Icons.auto_awesome_outlined),
          title: Text(m['topic'] as String),
          subtitle: Text(m['body'] as String),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
             IconButton(
               tooltip: 'View original source and interpretation',
               icon: const Icon(Icons.source_outlined),
               onPressed: () => _showMemoryProvenance(memoryType: 'imagined', memoryId: m['id'] as int),
             ),
             IconButton(
               tooltip: 'Delete imagined memory',
               icon: const Icon(Icons.delete_outline),
               onPressed: () => _deleteImaginedMemory(m['id'] as int),
             ),
           ]),
        )),
      ]);

  Widget _dataReportPage() => ListView(padding: const EdgeInsets.all(18), children: [
        TextButton.icon(onPressed: () => setState(() => page = 0), icon: const Icon(Icons.arrow_back), label: const Text('Back to settings')),
        const Text('Data Report', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('MyAI records technical session information and saves a report when Android pauses or closes the app. Nothing is uploaded automatically.'),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Each report contains app and Android versions, session duration, model and speech availability, database schema, process memory usage and a bounded timeline of technical event categories.'),
          const SizedBox(height: 10),
          const Text('It excludes conversation text, memories, personality profile, orientation answers, speech transcripts/audio, credentials and event details.'),
          const SizedBox(height: 12),
          Text(latestDataReportZipPath == null ? 'A report will be created when this session is finalised.' : 'Latest ZIP: ${p.basename(latestDataReportZipPath!)}'),
          if (dataReportSaveStatus != null) ...[
            const SizedBox(height: 8),
            Text(dataReportSaveStatus!),
          ],
          if (latestDataReportZipPath != null) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final zipPath = latestDataReportZipPath;
                if (zipPath == null || !await File(zipPath).exists()) return;
                await Share.shareXFiles([XFile(zipPath)], text: 'MyAI – The Foundation technical Data Report');
              },
              icon: const Icon(Icons.share_outlined),
              label: const Text('Share latest Data Report ZIP'),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: finalisingReport ? null : () => _finaliseDataReport(closeApp: true),
            icon: const Icon(Icons.power_settings_new),
            label: Text(finalisingReport ? 'Generating report…' : 'Generate report & close MyAI'),
          ),
          const SizedBox(height: 8),
          const Text('MyAI generates the ZIP first, then Android lets you choose the destination folder. MyAI closes only after the copy succeeds. Nothing is uploaded automatically.', style: TextStyle(color: Colors.white70)),
        ]))),
      ]);

  Widget _diagnosticsPage() => ListView(padding: const EdgeInsets.all(18), children: [
        TextButton.icon(onPressed: () => setState(() => page = 1), icon: const Icon(Icons.arrow_back), label: const Text('Back to settings')),
        const Text('Diagnostics', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('MyAI records technical events on this phone to help identify problems during testing. It does not send anything automatically.'),
        const SizedBox(height: 14),
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Model loaded: ${modelLoaded ? 'Yes' : 'No'}'),
          Text('Orientation: $answered / ${orientationQuestions.length}'),
          Text('Saved diagnostic events: ${diagnosticEvents.length}'),
          Text('Stored chat messages: ${chatMessages.length}'),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: _copyDiagnosticReport, icon: const Icon(Icons.copy), label: const Text('Copy diagnostic report')),
        ]))),
        const SizedBox(height: 12),
        const Text('Recent events', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        if (diagnosticEvents.isEmpty) const Text('No events recorded yet.'),
        for (final event in diagnosticEvents.take(40)) Card(child: ListTile(
          dense: true,
          title: Text('[${event['category']}] ${event['detail']}'),
          subtitle: Text(event['created_at'] as String),
        )),
      ]);

  Future<void> _setThinkingDetail(bool simple) async {
    setState(() => simpleThinking = simple);
    await store.setState('thinking_detail_level', simple ? 'simple' : 'detailed');
  }

  Widget _thinkingPage() {
    final snapshot = thinkingSnapshot;
    return ListView(padding: const EdgeInsets.all(18), children: [
      TextButton.icon(onPressed: () => setState(() => page = 1), icon: const Icon(Icons.arrow_back), label: const Text('Back to settings')),
      const Text('MyAI thinking', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text('See a clear summary of what MyAI is doing, which information it used and where it is uncertain. This is an explanation of its process, not private hidden reasoning.'),
      const SizedBox(height: 16),
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: true, label: Text('Simple'), icon: Icon(Icons.lightbulb_outline)),
          ButtonSegment(value: false, label: Text('Detailed'), icon: Icon(Icons.subject)),
        ],
        selected: {simpleThinking},
        onSelectionChanged: (selection) => _setThinkingDetail(selection.first),
      ),
      const SizedBox(height: 8),
      Text(simpleThinking
        ? 'Simple mode uses plain language and short explanations.'
        : 'Detailed mode shows the available context, retrieved memories, evidence and uncertainty.'),
      const SizedBox(height: 16),
      if (snapshot == null)
        const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('MyAI has not processed a chat message yet. Send a message and this page will show its latest thinking summary.')))
      else ...[
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('CURRENT ACTIVITY', style: TextStyle(letterSpacing: 1.2, fontSize: 11, color: Colors.tealAccent)),
          const SizedBox(height: 6),
          Text(snapshot.activity, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          const Text('YOUR MESSAGE', style: TextStyle(letterSpacing: 1.2, fontSize: 11, color: Colors.tealAccent)),
          const SizedBox(height: 4),
          Text(snapshot.userQuestion),
          const SizedBox(height: 12),
          if (simpleThinking) ...[
            const Text('In simple terms, MyAI checks your message, looks for useful saved information, considers its developing personality, then creates an answer. It should say when it does not know something rather than make up a real-life memory.'),
            const SizedBox(height: 8),
            Text(snapshot.retrievedMemories.isEmpty ? 'No relevant saved memories were found.' : 'It found ${snapshot.retrievedMemories.length} relevant saved memory item(s).'),
            const SizedBox(height: 8),
            const Text('Imagined memories are creative fiction only. They are never treated as real events.'),
          ] else ...[
            const Text('RETRIEVED MEMORIES', style: TextStyle(letterSpacing: 1.2, fontSize: 11, color: Colors.tealAccent)),
            const SizedBox(height: 4),
            if (snapshot.retrievedMemories.isEmpty) const Text('No directly relevant memories retrieved.'),
            for (final memory in snapshot.retrievedMemories) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('• $memory')),
            const SizedBox(height: 10),
            const Text('PERSONALITY CONTEXT', style: TextStyle(letterSpacing: 1.2, fontSize: 11, color: Colors.tealAccent)),
            const SizedBox(height: 4),
            Text(snapshot.personalityContext.isEmpty ? 'No profile context available.' : snapshot.personalityContext),
            const SizedBox(height: 10),
            const Text('EVIDENCE USED', style: TextStyle(letterSpacing: 1.2, fontSize: 11, color: Colors.tealAccent)),
            for (final item in snapshot.evidence) Text('• $item'),
            const SizedBox(height: 10),
            const Text('UNCERTAINTY / LIMITS', style: TextStyle(letterSpacing: 1.2, fontSize: 11, color: Colors.tealAccent)),
            for (final item in snapshot.uncertainty) Text('• $item'),
          ],
          const SizedBox(height: 10),
          Text('Updated: ${snapshot.updatedAt.toLocal()}', style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ]))),
      ],
    ]);
  }

  Widget _profilePage() => ListView(padding: const EdgeInsets.all(22), children: [
        TextButton.icon(onPressed: () => setState(() => page = 1), icon: const Icon(Icons.arrow_back), label: const Text('Back to settings')),
        const Text('Developing identity', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('This is a changing interpretation, not a fixed personality. It is refreshed as MyAI learns from later conversations and memories.'),
        const SizedBox(height: 18),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(profile))),
        const SizedBox(height: 12),
        Text('Orientation: ' + answered.toString() + ' / ' + orientationQuestions.length.toString()),
        Text('Saved memories: ' + savedMemories.length.toString()),
        const SizedBox(height: 8),
        const Text('Brain 0.0.1 · Personality Generator 0.0.1 · 41-answer source'),
      ]);
}


class SoulLinePainter extends CustomPainter {
  final double phase;
  final bool active;
  SoulLinePainter({required this.phase, required this.active});
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = FoundationVisualSpec.accent..strokeWidth = FoundationVisualSpec.soulLineStrokeWidth..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    final path = Path();
    final mid = size.height / 2;
    for (var x = 0.0; x <= size.width; x += 2) {
      final envelope = math.pow(math.sin(math.pi * x / size.width), 0.55).toDouble();
      final wave = math.sin((x / size.width * 5.5 * math.pi) + phase * math.pi * 2);
      final harmonic = math.sin((x / size.width * 11 * math.pi) - phase * math.pi * 3) * 0.28;
      final y = mid + (wave + harmonic) * envelope * (active ? 27 : 7);
      if (x == 0) { path.moveTo(x, y); } else { path.lineTo(x, y); }
    }
    canvas.drawPath(path, paint);
  }
  @override
  bool shouldRepaint(covariant SoulLinePainter old) => old.phase != phase || old.active != active;
}
