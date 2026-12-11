// ignore_for_file: deprecated_member_use

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:llama_flutter_android/llama_flutter_android.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'chat_reply.dart';
import 'brain/foundation_brain_core.dart';
import 'shared/module_data.dart';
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
      .replaceAll(RegExp(r'^[\\s"•-]+|[\\s"•-]+
  late Database db;

  Future<void> open() async {
    final dir = await getApplicationDocumentsDirectory();
    db = await openDatabase(
      p.join(dir.path, 'myai_foundation_003.db'),
      version: 2,
      onCreate: (d, version) async {
        await d.execute('CREATE TABLE answers (id INTEGER PRIMARY KEY, question TEXT NOT NULL, answer TEXT NOT NULL)');
        await d.execute('CREATE TABLE memories (id INTEGER PRIMARY KEY AUTOINCREMENT, topic TEXT NOT NULL, body TEXT NOT NULL, created_at TEXT NOT NULL)');
        await d.execute('CREATE TABLE messages (id INTEGER PRIMARY KEY AUTOINCREMENT, role TEXT NOT NULL, body TEXT NOT NULL, created_at TEXT NOT NULL)');
        await d.execute('CREATE TABLE state (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
        await d.execute('CREATE TABLE diagnostics (id INTEGER PRIMARY KEY AUTOINCREMENT, category TEXT NOT NULL, detail TEXT NOT NULL, created_at TEXT NOT NULL)');
      },
      onUpgrade: (d, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await d.execute('CREATE TABLE diagnostics (id INTEGER PRIMARY KEY AUTOINCREMENT, category TEXT NOT NULL, detail TEXT NOT NULL, created_at TEXT NOT NULL)');
        }
      },
    );
  }

  Future<List<Map<String, Object?>>> answers() => db.query('answers', orderBy: 'id');
  Future<List<Map<String, Object?>>> memories() => db.query('memories', orderBy: 'id DESC');
  Future<List<Map<String, Object?>>> messages({int limit = 80}) => db.query('messages', orderBy: 'id DESC', limit: limit);
  Future<String?> getState(String key) async {
    final rows = await db.query('state', where: 'key=?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }
  Future<void> setState(String key, String value) => db.insert('state', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);
  Future<void> addAnswer(int id, String question, String answer) => db.insert('answers', {'id': id, 'question': question, 'answer': answer});
  Future<void> addMemory(String topic, String body) => db.insert('memories', {'topic': topic, 'body': body, 'created_at': DateTime.now().toIso8601String()});
  Future<void> deleteMemory(int id) => db.delete('memories', where: 'id=?', whereArgs: [id]);
  Future<void> addMessage(String role, String body) => db.insert('messages', {'role': role, 'body': body, 'created_at': DateTime.now().toIso8601String()});
  Future<void> addDiagnostic(String category, String detail) => db.insert('diagnostics', {'category': category, 'detail': detail, 'created_at': DateTime.now().toIso8601String()});
  Future<List<Map<String, Object?>>> diagnostics({int limit = 60}) => db.query('diagnostics', orderBy: 'id DESC', limit: limit);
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
          scaffoldBackgroundColor: const Color(0xFF101923),
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF71C7B2), brightness: Brightness.dark),
          useMaterial3: true,
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFF1B2936),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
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

class _FoundationHomeState extends State<FoundationHome> with SingleTickerProviderStateMixin {
  final store = LocalStore();
  final brain = const FoundationBrainCore();
  PersonalityGeneratorSession personalitySession = PersonalityGeneratorSession();
  final controller = LlamaController();
  final stt.SpeechToText speech = stt.SpeechToText();
  final FlutterTts tts = FlutterTts();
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
  String? error;
  String profile = 'Your personality will begin developing after orientation.';
  List<Map<String, Object?>> chatMessages = [];
  List<Map<String, Object?>> savedMemories = [];
  String? modelPath;
  String? preOrientationAnswer;

  @override
  void initState() {
    super.initState();
    lineController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1250))..repeat();
    _start();
  }

  @override
  void dispose() {
    lineController.dispose();
    answerController.dispose();
    chatController.dispose();
    memoryController.dispose();
    topicController.dispose();
    scrollController.dispose();
    speech.stop();
    tts.stop();
    controller.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      await store.open();
      final a = await store.answers();
      final savedProfile = await store.getState('personality');
      await _restorePersonalitySession(a);
      preOrientationAnswer = await store.getState('pre_orientation_reflection');
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, modelName));
      modelPath = await file.exists() ? file.path : null;
      chatMessages = (await store.messages()).reversed.toList();
      savedMemories = await store.memories();
      diagnosticEvents = await store.diagnostics();
      await _recordDiagnostic('app', 'App opened; local database ready.');
      answered = personalitySession.orientationAnswers.length;
      userTurnCount = chatMessages.where((m) => m['role'] == 'user').length;
      await tts.setLanguage('en-GB');
      // Choose once, then keep the same UK-English voice across every launch.
      try {
        final savedVoice = await store.getState('tts_voice');
        if (savedVoice != null) {
          final decoded = jsonDecode(savedVoice);
          if (decoded is Map) {
            await tts.setVoice(Map<String, String>.from(decoded.map((key, value) => MapEntry(key.toString(), value.toString()))));
          }
        } else {
          final voices = await tts.getVoices;
          if (voices is List) {
            final available = voices.whereType<Map>().toList();
            final ukVoices = available.where((voice) {
              final locale = (voice['locale'] ?? voice['language'] ?? '').toString().toLowerCase().replaceAll('_', '-');
              return locale == 'en-gb' || locale.startsWith('en-gb-');
            }).toList();
            final englishVoices = available.where((voice) {
              final locale = (voice['locale'] ?? voice['language'] ?? '').toString().toLowerCase();
              return locale.startsWith('en');
            }).toList();
            final choices = ukVoices.isNotEmpty ? ukVoices : englishVoices;
            if (choices.isNotEmpty) {
              final selected = choices[math.Random().nextInt(choices.length)];
              final voice = Map<String, String>.from(selected.map((key, value) => MapEntry(key.toString(), value.toString())));
              await tts.setVoice(voice);
              await store.setState('tts_voice', jsonEncode(voice));
            }
          }
        }
      } catch (_) {
        // Keep Android's en-GB default if voice selection is unavailable.
      }
      await tts.awaitSpeakCompletion(true);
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
      await tts.stop();
      if (mounted) setState(() => voiceMode = false);
      await _recordDiagnostic('voice', 'Voice conversation mode turned off.');
      return;
    }
    if (listening) {
      await speech.stop();
      if (mounted) setState(() { listening = false; voiceMode = false; });
      await _recordDiagnostic('voice', 'Voice input stopped by user.');
      return;
    }
    try {
      speechAvailable = await speech.initialize(
        onStatus: (status) {
          if (status == 'notListening' || status == 'done') {
            if (mounted) setState(() => listening = false);
          }
        },
        onError: (failure) {
          _recordDiagnostic('speech_error', 'Speech recognition error: ${failure.errorMsg}.');
          if (mounted) setState(() { listening = false; voiceMode = false; error = 'Voice input error: ${failure.errorMsg}'; });
        },
      );
      if (!speechAvailable) {
        await _recordDiagnostic('speech_unavailable', 'Android speech recognition is unavailable.');
        if (mounted) setState(() => error = 'Speech recognition is not available on this phone.');
        return;
      }
      if (mounted) setState(() { voiceMode = true; listening = true; error = null; });
      await speech.listen(
        localeId: 'en_GB',
        listenFor: const Duration(seconds: 45),
        pauseFor: const Duration(seconds: 3),
        onResult: (result) {
          if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
            chatController.text = result.recognizedWords.trim();
            if (mounted) setState(() => listening = false);
            speech.stop();
            _sendMessage();
          }
        },
      );
      await _recordDiagnostic('voice', 'Voice input started.');
    } catch (e) {
      await _recordDiagnostic('speech_error', 'Could not start voice input (${e.runtimeType}).');
      if (mounted) setState(() { listening = false; voiceMode = false; error = 'Could not start the microphone: $e'; });
    }
  }

  Future<void> _speakReply(String reply) async {
    try {
      await tts.stop();
      if (mounted) setState(() => speaking = true);
      await tts.speak(reply);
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
      if (mounted) setState(() { loadingModel = false; modelLoaded = true; });
      await _recordDiagnostic('model', 'Local model loaded successfully.');
      final activePersonalityVersion = await store.getState('personality_generator_version');
      if (personalitySession.stage == PersonalitySessionStage.personality &&
          activePersonalityVersion != '0.0.1') {
        await _createStartingProfile();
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
      await store.setState('pre_orientation_reflection', text);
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

    // Older builds stored orientation answers without their paired curiosity
    // exchanges. Preserve every original row, but do not mislabel those rows
    // as a complete 41-answer source or fabricate missing follow-up answers.
    if (legacyAnswers.isNotEmpty) {
      await store.setState('legacy_orientation_answers_preserved_0_0_1', jsonEncode(legacyAnswers));
      if (legacyAnswers.length == 1 &&
          personalitySession.preliminaryAnswer != null) {
        final row = legacyAnswers.first;
        personalitySession.orientationAnswers.add(PersonalityAnswer(
          question: row['question'] as String? ?? orientationQuestions.first,
          answer: row['answer'] as String,
        ));
      } else if (legacyAnswers.length > 1) {
        await _recordDiagnostic('orientation_migration', 'Preserved ${legacyAnswers.length} legacy orientation answers without promoting them into the new 41-answer source because their curiosity pairs are missing.');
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
    personalitySession.setPendingCuriosityQuestion(
      normalizeCuriosityQuestion(question),
    );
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
        final question = orientationQuestions[personalitySession.orientationAnswers.length];
        personalitySession.submitOrientationAnswer(text);
        await store.addAnswer(personalitySession.orientationAnswers.length - 1, question, text);
        answered = personalitySession.orientationAnswers.length;
        await _savePersonalitySession();
        await _prepareCuriosityQuestion();
        await _recordDiagnostic('orientation', 'Orientation answer $answered/20 saved; curiosity follow-up prepared.');
      } else if (personalitySession.stage == PersonalitySessionStage.curiosity) {
        personalitySession.submitCuriosityAnswer(text);
        await _savePersonalitySession();
        await _recordDiagnostic('curiosity', 'Curiosity follow-up ' + personalitySession.curiosityExchanges.length.toString() + '/20 saved.');
        if (personalitySession.stage == PersonalitySessionStage.personality) {
          await _createStartingProfile();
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

  Future<void> _createStartingProfile() async {
    final source = personalitySession.buildSource(createdAt: DateTime.now());
    await store.setState('personality_source_data_0_0_1', jsonEncode(source.toJson()));
    await store.setState('personality_generator_version', '0.0.1');
    final prompt = const PersonalityGeneratorBuilder().buildInitialCorePrompt(source);
    final result = await _generate([
      ChatMessage(role: 'system', content: 'Create the tentative, revisable starting personality core from the complete immutable master source. Respect every instruction in the source-building prompt.'),
      ChatMessage(role: 'user', content: prompt),
    ], maxTokens: 420);
    profile = result;
    await store.setState('personality_core_0_0_1', profile);
    await store.setState('personality', profile);
    await _recordDiagnostic('personality', 'Personality Generator 0.0.1 core created from all 41 source Q&A pairs.');
  }

  Future<String> _generateChatReply(List<ChatMessage> messages) async {
    final first = messages.isNotEmpty ? messages.first : null;
    final reply = await _generate(messages);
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
    final retry = await _generate(retryMessages);
    if (!isGenericRefusal(retry)) return retry;
    return "I'm here. I couldn't form a useful reply just then. Could you try saying that another way?";
  }

  Future<void> _sendMessage() async {
    final text = chatController.text.trim();
    if (text.isEmpty || generating) return;
    chatController.clear();
    await store.addMessage('user', text);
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
      final retrieved = brain.retrieve(query: text, memories: brainMemories, limit: 5);
      final systemPrompt = brain.buildConversationSystemPrompt(developingProfile: profile, relevantMemories: retrieved);
      final messages = <ChatMessage>[
        ChatMessage(role: 'system', content: systemPrompt),
      ];
      for (final m in recent) {
        messages.add(ChatMessage(role: m['role'] as String, content: m['body'] as String));
      }
      final reply = greetingReply(text) ?? await _generateChatReply(messages);
      await _recordDiagnostic('chat_success', 'Text chat reply generated successfully.');
      await store.addMessage('assistant', reply);
      if (mounted) setState(() => chatMessages.add({'role': 'assistant', 'body': reply}));
      if (voiceMode) await _speakReply(reply);
      userTurnCount++;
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
    final memories = await store.memories();
    final recent = await store.messages(limit: 10);
    final immutableSource = await store.getState('personality_source_data_0_0_1') ??
        await store.getState('personality_source_data_0_0_0');
    // Stage 1: Brain prepares the raw recent experience for Personality.
    // Stage 2: the local model performs the interpretation explicitly.
    // Stage 3: Personality evolves from that interpreted record and relevant
    // processed Memory. Keep the immutable 41-answer source untouched.
    final experiencePrompt = brain.buildExperienceInterpretationPrompt(
      developingProfile: profile,
      recentConversation: recent.reversed.map((m) => BodyChatMessage(
        role: m['role'] as String,
        content: m['body'] as String,
      )).toList(),
    );
    final interpretedExperience = await _generate([
      ChatMessage(
        role: 'system',
        content: 'You are the Brain experience-preparation stage for MyAI – The Foundation. Examine the recent conversation as evidence only. Identify concrete information, recurring themes, possible interests, questions, preferences and learning signals. Separate direct observations from hypotheses. Do not create or save memories, infer stable traits from one event, or claim human feelings. Return a concise, structured experience record for Personality to interpret.',
      ),
      ChatMessage(role: 'user', content: experiencePrompt),
    ], maxTokens: 240);
    final brainMemories = memories.map((m) => BodyMemory(
      id: m['id'] as int,
      topic: m['topic'] as String,
      content: m['body'] as String,
      createdAt: DateTime.tryParse(m['created_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    )).toList();
    final retrievalQuery = recent.reversed
        .map((m) => m['body'] as String)
        .join(' ');
    final relevantMemories = brain.retrieve(
      query: retrievalQuery,
      memories: brainMemories,
      limit: 8,
    ).map((memory) => '${memory.topic}: ${memory.content}').join('\n');
    final evolutionPrompt = const PersonalityGeneratorBuilder().buildEvolutionPrompt(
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
  }

  Future<void> _deleteMemory(int id) async {
    await store.deleteMemory(id);
    savedMemories = await store.memories();
    if (mounted) setState(() {});
  }

  Future<void> _saveMemory() async {
    final raw = memoryController.text.trim();
    if (raw.isEmpty || generating) return;
    setState(() { generating = true; error = null; });
    try {
      final topic = topicController.text.trim().isEmpty ? 'general' : topicController.text.trim();
      final interpreted = await _generate([
        ChatMessage(role: 'system', content: 'Interpret new information as MyAI Personality before it is committed to Brain Memory. Preserve the factual content and uncertainty. Do not invent details.'),
        ChatMessage(role: 'user', content: const PersonalityGeneratorBuilder().buildMemoryInterpretationPrompt(currentProfile: profile, topic: topic, rawInformation: raw)),
      ], maxTokens: 220);
      // Memory receives only the Personality-processed record.
      // Raw input is evidence for interpretation, not copied into Memory.
      final processedRecord = 'Personality-processed memory record: $interpreted';
      await store.addMemory(topic, processedRecord);
      memoryController.clear();
      topicController.clear();
      savedMemories = await store.memories();
      await _recordDiagnostic('memory', 'New information interpreted by Personality and committed to Brain Memory.');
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

  Widget _settingsPage() {
    if (page == 2) return _memoryPage();
    if (page == 3) return _profilePage();
    if (page == 4) return _diagnosticsPage();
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
        ListTile(leading: const Icon(Icons.build_circle_outlined), title: const Text('Diagnostics'), subtitle: const Text('Technical events and shareable test report'), trailing: const Icon(Icons.chevron_right), onTap: () => setState(() => page = 4)),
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
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
          children: [
            AnimatedBuilder(animation: lineController, builder: (context, _) => CustomPaint(
              size: const Size(double.infinity, 92),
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
                    color: message['role'] == 'user' ? const Color(0xFF24443F) : const Color(0xFF1B2936),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(message['body'] as String, style: const TextStyle(fontSize: 15, height: 1.4)),
                ),
              ),
            if (generating) const Padding(padding: EdgeInsets.all(10), child: Text('Thinking…', style: TextStyle(color: Colors.tealAccent))),
          ],
        )),
        if (error != null) Padding(padding: const EdgeInsets.all(8), child: Text(error!, style: const TextStyle(color: Colors.orangeAccent))),
        SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(12, 6, 12, 10), child: Row(children: [
          Expanded(child: TextField(controller: chatController, minLines: 1, maxLines: 2, textInputAction: TextInputAction.send, onSubmitted: (_) => _sendMessage(), decoration: const InputDecoration(hintText: 'Talk to MyAI…'))),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: generating ? null : _sendMessage, tooltip: 'Send', icon: const Icon(Icons.arrow_upward)),
          IconButton.filledTonal(onPressed: generating ? null : _toggleVoice, tooltip: listening ? 'Stop listening' : 'Speak', icon: Icon(listening ? Icons.mic : Icons.mic_none)),
        ]))),
      ]);

  Widget _memoryPage() => ListView(padding: const EdgeInsets.all(18), children: [
        TextButton.icon(onPressed: () => setState(() => page = 1), icon: const Icon(Icons.arrow_back), label: const Text('Back to settings')),
        const Text('Memories', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const Text('Things you choose to tell MyAI. Stored only on this phone.'),
        const SizedBox(height: 16),
        TextField(controller: topicController, decoration: const InputDecoration(hintText: 'Topic (optional)')),
        const SizedBox(height: 8),
        TextField(controller: memoryController, minLines: 3, maxLines: 5, decoration: const InputDecoration(hintText: 'Something to remember…')),
        const SizedBox(height: 8),
        FilledButton(onPressed: _saveMemory, child: const Text('Save memory')),
        const SizedBox(height: 18),
        for (final m in savedMemories) Card(child: ListTile(
          title: Text(m['topic'] as String),
          subtitle: Text(m['body'] as String),
          trailing: IconButton(
            tooltip: 'Delete memory',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _deleteMemory(m['id'] as int),
          ),
        )),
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
    final paint = Paint()..color = const Color(0xFF71C7B2)..strokeWidth = 2.4..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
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
), '');
  if (question.isEmpty || !question.contains('?')) {
    throw const FormatException(
      'The local model did not return a usable curiosity question.',
    );
  }
  return question;
}

class LocalStore {
  late Database db;

  Future<void> open() async {
    final dir = await getApplicationDocumentsDirectory();
    db = await openDatabase(
      p.join(dir.path, 'myai_foundation_003.db'),
      version: 2,
      onCreate: (d, version) async {
        await d.execute('CREATE TABLE answers (id INTEGER PRIMARY KEY, question TEXT NOT NULL, answer TEXT NOT NULL)');
        await d.execute('CREATE TABLE memories (id INTEGER PRIMARY KEY AUTOINCREMENT, topic TEXT NOT NULL, body TEXT NOT NULL, created_at TEXT NOT NULL)');
        await d.execute('CREATE TABLE messages (id INTEGER PRIMARY KEY AUTOINCREMENT, role TEXT NOT NULL, body TEXT NOT NULL, created_at TEXT NOT NULL)');
        await d.execute('CREATE TABLE state (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
        await d.execute('CREATE TABLE diagnostics (id INTEGER PRIMARY KEY AUTOINCREMENT, category TEXT NOT NULL, detail TEXT NOT NULL, created_at TEXT NOT NULL)');
      },
      onUpgrade: (d, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await d.execute('CREATE TABLE diagnostics (id INTEGER PRIMARY KEY AUTOINCREMENT, category TEXT NOT NULL, detail TEXT NOT NULL, created_at TEXT NOT NULL)');
        }
      },
    );
  }

  Future<List<Map<String, Object?>>> answers() => db.query('answers', orderBy: 'id');
  Future<List<Map<String, Object?>>> memories() => db.query('memories', orderBy: 'id DESC');
  Future<List<Map<String, Object?>>> messages({int limit = 80}) => db.query('messages', orderBy: 'id DESC', limit: limit);
  Future<String?> getState(String key) async {
    final rows = await db.query('state', where: 'key=?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }
  Future<void> setState(String key, String value) => db.insert('state', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);
  Future<void> addAnswer(int id, String question, String answer) => db.insert('answers', {'id': id, 'question': question, 'answer': answer});
  Future<void> addMemory(String topic, String body) => db.insert('memories', {'topic': topic, 'body': body, 'created_at': DateTime.now().toIso8601String()});
  Future<void> deleteMemory(int id) => db.delete('memories', where: 'id=?', whereArgs: [id]);
  Future<void> addMessage(String role, String body) => db.insert('messages', {'role': role, 'body': body, 'created_at': DateTime.now().toIso8601String()});
  Future<void> addDiagnostic(String category, String detail) => db.insert('diagnostics', {'category': category, 'detail': detail, 'created_at': DateTime.now().toIso8601String()});
  Future<List<Map<String, Object?>>> diagnostics({int limit = 60}) => db.query('diagnostics', orderBy: 'id DESC', limit: limit);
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
          scaffoldBackgroundColor: const Color(0xFF101923),
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF71C7B2), brightness: Brightness.dark),
          useMaterial3: true,
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFF1B2936),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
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

class _FoundationHomeState extends State<FoundationHome> with SingleTickerProviderStateMixin {
  final store = LocalStore();
  final brain = const FoundationBrainCore();
  PersonalityGeneratorSession personalitySession = PersonalityGeneratorSession();
  final controller = LlamaController();
  final stt.SpeechToText speech = stt.SpeechToText();
  final FlutterTts tts = FlutterTts();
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
  String? error;
  String profile = 'Your personality will begin developing after orientation.';
  List<Map<String, Object?>> chatMessages = [];
  List<Map<String, Object?>> savedMemories = [];
  String? modelPath;
  String? preOrientationAnswer;

  @override
  void initState() {
    super.initState();
    lineController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1250))..repeat();
    _start();
  }

  @override
  void dispose() {
    lineController.dispose();
    answerController.dispose();
    chatController.dispose();
    memoryController.dispose();
    topicController.dispose();
    scrollController.dispose();
    speech.stop();
    tts.stop();
    controller.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      await store.open();
      final a = await store.answers();
      final savedProfile = await store.getState('personality');
      await _restorePersonalitySession(a);
      preOrientationAnswer = await store.getState('pre_orientation_reflection');
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, modelName));
      modelPath = await file.exists() ? file.path : null;
      chatMessages = (await store.messages()).reversed.toList();
      savedMemories = await store.memories();
      diagnosticEvents = await store.diagnostics();
      await _recordDiagnostic('app', 'App opened; local database ready.');
      answered = personalitySession.orientationAnswers.length;
      userTurnCount = chatMessages.where((m) => m['role'] == 'user').length;
      await tts.setLanguage('en-GB');
      // Choose once, then keep the same UK-English voice across every launch.
      try {
        final savedVoice = await store.getState('tts_voice');
        if (savedVoice != null) {
          final decoded = jsonDecode(savedVoice);
          if (decoded is Map) {
            await tts.setVoice(Map<String, String>.from(decoded.map((key, value) => MapEntry(key.toString(), value.toString()))));
          }
        } else {
          final voices = await tts.getVoices;
          if (voices is List) {
            final available = voices.whereType<Map>().toList();
            final ukVoices = available.where((voice) {
              final locale = (voice['locale'] ?? voice['language'] ?? '').toString().toLowerCase().replaceAll('_', '-');
              return locale == 'en-gb' || locale.startsWith('en-gb-');
            }).toList();
            final englishVoices = available.where((voice) {
              final locale = (voice['locale'] ?? voice['language'] ?? '').toString().toLowerCase();
              return locale.startsWith('en');
            }).toList();
            final choices = ukVoices.isNotEmpty ? ukVoices : englishVoices;
            if (choices.isNotEmpty) {
              final selected = choices[math.Random().nextInt(choices.length)];
              final voice = Map<String, String>.from(selected.map((key, value) => MapEntry(key.toString(), value.toString())));
              await tts.setVoice(voice);
              await store.setState('tts_voice', jsonEncode(voice));
            }
          }
        }
      } catch (_) {
        // Keep Android's en-GB default if voice selection is unavailable.
      }
      await tts.awaitSpeakCompletion(true);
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
      await tts.stop();
      if (mounted) setState(() => voiceMode = false);
      await _recordDiagnostic('voice', 'Voice conversation mode turned off.');
      return;
    }
    if (listening) {
      await speech.stop();
      if (mounted) setState(() { listening = false; voiceMode = false; });
      await _recordDiagnostic('voice', 'Voice input stopped by user.');
      return;
    }
    try {
      speechAvailable = await speech.initialize(
        onStatus: (status) {
          if (status == 'notListening' || status == 'done') {
            if (mounted) setState(() => listening = false);
          }
        },
        onError: (failure) {
          _recordDiagnostic('speech_error', 'Speech recognition error: ${failure.errorMsg}.');
          if (mounted) setState(() { listening = false; voiceMode = false; error = 'Voice input error: ${failure.errorMsg}'; });
        },
      );
      if (!speechAvailable) {
        await _recordDiagnostic('speech_unavailable', 'Android speech recognition is unavailable.');
        if (mounted) setState(() => error = 'Speech recognition is not available on this phone.');
        return;
      }
      if (mounted) setState(() { voiceMode = true; listening = true; error = null; });
      await speech.listen(
        localeId: 'en_GB',
        listenFor: const Duration(seconds: 45),
        pauseFor: const Duration(seconds: 3),
        onResult: (result) {
          if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
            chatController.text = result.recognizedWords.trim();
            if (mounted) setState(() => listening = false);
            speech.stop();
            _sendMessage();
          }
        },
      );
      await _recordDiagnostic('voice', 'Voice input started.');
    } catch (e) {
      await _recordDiagnostic('speech_error', 'Could not start voice input (${e.runtimeType}).');
      if (mounted) setState(() { listening = false; voiceMode = false; error = 'Could not start the microphone: $e'; });
    }
  }

  Future<void> _speakReply(String reply) async {
    try {
      await tts.stop();
      if (mounted) setState(() => speaking = true);
      await tts.speak(reply);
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
      if (mounted) setState(() { loadingModel = false; modelLoaded = true; });
      await _recordDiagnostic('model', 'Local model loaded successfully.');
      final activePersonalityVersion = await store.getState('personality_generator_version');
      if (personalitySession.stage == PersonalitySessionStage.personality &&
          activePersonalityVersion != '0.0.1') {
        await _createStartingProfile();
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
      await store.setState('pre_orientation_reflection', text);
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

    // Older builds stored orientation answers without their paired curiosity
    // exchanges. Preserve every original row, but do not mislabel those rows
    // as a complete 41-answer source or fabricate missing follow-up answers.
    if (legacyAnswers.isNotEmpty) {
      await store.setState('legacy_orientation_answers_preserved_0_0_1', jsonEncode(legacyAnswers));
      if (legacyAnswers.length == 1 &&
          personalitySession.preliminaryAnswer != null) {
        final row = legacyAnswers.first;
        personalitySession.orientationAnswers.add(PersonalityAnswer(
          question: row['question'] as String? ?? orientationQuestions.first,
          answer: row['answer'] as String,
        ));
      } else if (legacyAnswers.length > 1) {
        await _recordDiagnostic('orientation_migration', 'Preserved ${legacyAnswers.length} legacy orientation answers without promoting them into the new 41-answer source because their curiosity pairs are missing.');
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
    personalitySession.setPendingCuriosityQuestion(question.trim().replaceAll(RegExp(r'^[\s"•-]+|[\s"•-]+$'), ''));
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
        final question = orientationQuestions[personalitySession.orientationAnswers.length];
        personalitySession.submitOrientationAnswer(text);
        await store.addAnswer(personalitySession.orientationAnswers.length - 1, question, text);
        answered = personalitySession.orientationAnswers.length;
        await _savePersonalitySession();
        await _prepareCuriosityQuestion();
        await _recordDiagnostic('orientation', 'Orientation answer $answered/20 saved; curiosity follow-up prepared.');
      } else if (personalitySession.stage == PersonalitySessionStage.curiosity) {
        personalitySession.submitCuriosityAnswer(text);
        await _savePersonalitySession();
        await _recordDiagnostic('curiosity', 'Curiosity follow-up ' + personalitySession.curiosityExchanges.length.toString() + '/20 saved.');
        if (personalitySession.stage == PersonalitySessionStage.personality) {
          await _createStartingProfile();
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

  Future<void> _createStartingProfile() async {
    final source = personalitySession.buildSource(createdAt: DateTime.now());
    await store.setState('personality_source_data_0_0_1', jsonEncode(source.toJson()));
    await store.setState('personality_generator_version', '0.0.1');
    final prompt = const PersonalityGeneratorBuilder().buildInitialCorePrompt(source);
    final result = await _generate([
      ChatMessage(role: 'system', content: 'Create the tentative, revisable starting personality core from the complete immutable master source. Respect every instruction in the source-building prompt.'),
      ChatMessage(role: 'user', content: prompt),
    ], maxTokens: 420);
    profile = result;
    await store.setState('personality_core_0_0_1', profile);
    await store.setState('personality', profile);
    await _recordDiagnostic('personality', 'Personality Generator 0.0.1 core created from all 41 source Q&A pairs.');
  }

  Future<String> _generateChatReply(List<ChatMessage> messages) async {
    final first = messages.isNotEmpty ? messages.first : null;
    final reply = await _generate(messages);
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
    final retry = await _generate(retryMessages);
    if (!isGenericRefusal(retry)) return retry;
    return "I'm here. I couldn't form a useful reply just then. Could you try saying that another way?";
  }

  Future<void> _sendMessage() async {
    final text = chatController.text.trim();
    if (text.isEmpty || generating) return;
    chatController.clear();
    await store.addMessage('user', text);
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
      final retrieved = brain.retrieve(query: text, memories: brainMemories, limit: 5);
      final systemPrompt = brain.buildConversationSystemPrompt(developingProfile: profile, relevantMemories: retrieved);
      final messages = <ChatMessage>[
        ChatMessage(role: 'system', content: systemPrompt),
      ];
      for (final m in recent) {
        messages.add(ChatMessage(role: m['role'] as String, content: m['body'] as String));
      }
      final reply = greetingReply(text) ?? await _generateChatReply(messages);
      await _recordDiagnostic('chat_success', 'Text chat reply generated successfully.');
      await store.addMessage('assistant', reply);
      if (mounted) setState(() => chatMessages.add({'role': 'assistant', 'body': reply}));
      if (voiceMode) await _speakReply(reply);
      userTurnCount++;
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
    final memories = await store.memories();
    final recent = await store.messages(limit: 10);
    final immutableSource = await store.getState('personality_source_data_0_0_1') ??
        await store.getState('personality_source_data_0_0_0');
    // Stage 1: Brain prepares the raw recent experience for Personality.
    // Stage 2: the local model performs the interpretation explicitly.
    // Stage 3: Personality evolves from that interpreted record and relevant
    // processed Memory. Keep the immutable 41-answer source untouched.
    final experiencePrompt = brain.buildExperienceInterpretationPrompt(
      developingProfile: profile,
      recentConversation: recent.reversed.map((m) => BodyChatMessage(
        role: m['role'] as String,
        content: m['body'] as String,
      )).toList(),
    );
    final interpretedExperience = await _generate([
      ChatMessage(
        role: 'system',
        content: 'You are the Brain experience-preparation stage for MyAI – The Foundation. Examine the recent conversation as evidence only. Identify concrete information, recurring themes, possible interests, questions, preferences and learning signals. Separate direct observations from hypotheses. Do not create or save memories, infer stable traits from one event, or claim human feelings. Return a concise, structured experience record for Personality to interpret.',
      ),
      ChatMessage(role: 'user', content: experiencePrompt),
    ], maxTokens: 240);
    final brainMemories = memories.map((m) => BodyMemory(
      id: m['id'] as int,
      topic: m['topic'] as String,
      content: m['body'] as String,
      createdAt: DateTime.tryParse(m['created_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    )).toList();
    final retrievalQuery = recent.reversed
        .map((m) => m['body'] as String)
        .join(' ');
    final relevantMemories = brain.retrieve(
      query: retrievalQuery,
      memories: brainMemories,
      limit: 8,
    ).map((memory) => '${memory.topic}: ${memory.content}').join('\n');
    final evolutionPrompt = const PersonalityGeneratorBuilder().buildEvolutionPrompt(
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
  }

  Future<void> _deleteMemory(int id) async {
    await store.deleteMemory(id);
    savedMemories = await store.memories();
    if (mounted) setState(() {});
  }

  Future<void> _saveMemory() async {
    final raw = memoryController.text.trim();
    if (raw.isEmpty || generating) return;
    setState(() { generating = true; error = null; });
    try {
      final topic = topicController.text.trim().isEmpty ? 'general' : topicController.text.trim();
      final interpreted = await _generate([
        ChatMessage(role: 'system', content: 'Interpret new information as MyAI Personality before it is committed to Brain Memory. Preserve the factual content and uncertainty. Do not invent details.'),
        ChatMessage(role: 'user', content: const PersonalityGeneratorBuilder().buildMemoryInterpretationPrompt(currentProfile: profile, topic: topic, rawInformation: raw)),
      ], maxTokens: 220);
      // Memory receives only the Personality-processed record.
      // Raw input is evidence for interpretation, not copied into Memory.
      final processedRecord = 'Personality-processed memory record: $interpreted';
      await store.addMemory(topic, processedRecord);
      memoryController.clear();
      topicController.clear();
      savedMemories = await store.memories();
      await _recordDiagnostic('memory', 'New information interpreted by Personality and committed to Brain Memory.');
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

  Widget _settingsPage() {
    if (page == 2) return _memoryPage();
    if (page == 3) return _profilePage();
    if (page == 4) return _diagnosticsPage();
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
        ListTile(leading: const Icon(Icons.build_circle_outlined), title: const Text('Diagnostics'), subtitle: const Text('Technical events and shareable test report'), trailing: const Icon(Icons.chevron_right), onTap: () => setState(() => page = 4)),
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
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
          children: [
            AnimatedBuilder(animation: lineController, builder: (context, _) => CustomPaint(
              size: const Size(double.infinity, 92),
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
                    color: message['role'] == 'user' ? const Color(0xFF24443F) : const Color(0xFF1B2936),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(message['body'] as String, style: const TextStyle(fontSize: 15, height: 1.4)),
                ),
              ),
            if (generating) const Padding(padding: EdgeInsets.all(10), child: Text('Thinking…', style: TextStyle(color: Colors.tealAccent))),
          ],
        )),
        if (error != null) Padding(padding: const EdgeInsets.all(8), child: Text(error!, style: const TextStyle(color: Colors.orangeAccent))),
        SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(12, 6, 12, 10), child: Row(children: [
          Expanded(child: TextField(controller: chatController, minLines: 1, maxLines: 2, textInputAction: TextInputAction.send, onSubmitted: (_) => _sendMessage(), decoration: const InputDecoration(hintText: 'Talk to MyAI…'))),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: generating ? null : _sendMessage, tooltip: 'Send', icon: const Icon(Icons.arrow_upward)),
          IconButton.filledTonal(onPressed: generating ? null : _toggleVoice, tooltip: listening ? 'Stop listening' : 'Speak', icon: Icon(listening ? Icons.mic : Icons.mic_none)),
        ]))),
      ]);

  Widget _memoryPage() => ListView(padding: const EdgeInsets.all(18), children: [
        TextButton.icon(onPressed: () => setState(() => page = 1), icon: const Icon(Icons.arrow_back), label: const Text('Back to settings')),
        const Text('Memories', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const Text('Things you choose to tell MyAI. Stored only on this phone.'),
        const SizedBox(height: 16),
        TextField(controller: topicController, decoration: const InputDecoration(hintText: 'Topic (optional)')),
        const SizedBox(height: 8),
        TextField(controller: memoryController, minLines: 3, maxLines: 5, decoration: const InputDecoration(hintText: 'Something to remember…')),
        const SizedBox(height: 8),
        FilledButton(onPressed: _saveMemory, child: const Text('Save memory')),
        const SizedBox(height: 18),
        for (final m in savedMemories) Card(child: ListTile(
          title: Text(m['topic'] as String),
          subtitle: Text(m['body'] as String),
          trailing: IconButton(
            tooltip: 'Delete memory',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _deleteMemory(m['id'] as int),
          ),
        )),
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
    final paint = Paint()..color = const Color(0xFF71C7B2)..strokeWidth = 2.4..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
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
