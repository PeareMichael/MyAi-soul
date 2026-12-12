// The speech_to_text 7.3 API still exposes these supported legacy parameters.
// Keep the adapter compatible while the upstream options API is unavailable.
// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import 'body_ports.dart';

/// Android speech adapter. The BODY talks to the stable BodySpeechPort;
/// platform plugins remain contained in this implementation.
class PlatformBodySpeech implements BodySpeechPort {
  PlatformBodySpeech({
    void Function(String status)? onStatus,
    void Function(String message)? onError,
  })  : _onStatus = onStatus,
        _onError = onError;

  final void Function(String status)? _onStatus;
  final void Function(String message)? _onError;
  final stt.SpeechToText _recognizer = stt.SpeechToText();
  final FlutterTts _synthesizer = FlutterTts();
  bool _available = false;

  @override
  Future<bool> get isAvailable async => _available;

  /// Select and persist one UK-English voice when the device offers one.
  Future<void> configureUkVoice({
    required Future<String?> Function() loadSavedVoice,
    required Future<void> Function(String encodedVoice) saveVoice,
  }) async {
    await _synthesizer.setLanguage('en-GB');
    try {
      final savedVoice = await loadSavedVoice();
      if (savedVoice != null) {
        final decoded = _decodeVoice(savedVoice);
        if (decoded != null) {
          await _synthesizer.setVoice(decoded);
        }
      } else {
        final voices = await _synthesizer.getVoices;
        if (voices is List) {
          final available = voices.whereType<Map>().toList();
          final ukVoices = available.where((voice) {
            final locale = (voice['locale'] ?? voice['language'] ?? '')
                .toString()
                .toLowerCase()
                .replaceAll('_', '-');
            return locale == 'en-gb' || locale.startsWith('en-gb-');
          }).toList();
          final englishVoices = available.where((voice) {
            final locale = (voice['locale'] ?? voice['language'] ?? '')
                .toString()
                .toLowerCase();
            return locale.startsWith('en');
          }).toList();
          final choices = ukVoices.isNotEmpty ? ukVoices : englishVoices;
          if (choices.isNotEmpty) {
            final selected = choices.first;
            final voice = Map<String, String>.from(
              selected.map((key, value) =>
                  MapEntry(key.toString(), value.toString())),
            );
            await _synthesizer.setVoice(voice);
            await saveVoice(jsonEncode(voice));
          }
        }
      }
    } catch (_) {
      // Android's en-GB default remains the safe fallback.
    }
    await _synthesizer.awaitSpeakCompletion(true);
  }

  Map<String, String>? _decodeVoice(String encoded) {
    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! Map) return null;
      return Map<String, String>.from(decoded.map(
        (key, value) => MapEntry(key.toString(), value.toString()),
      ));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> startListening(
    Future<void> Function(String transcript) onFinalResult,
  ) async {
    _available = await _recognizer.initialize(
      onStatus: (status) => _onStatus?.call(status),
      onError: (failure) => _onError?.call(failure.errorMsg),
    );
    if (!_available) {
      throw StateError('Android speech recognition is unavailable.');
    }
    await _recognizer.listen(
      localeId: 'en_GB',
      listenFor: const Duration(seconds: 45),
      pauseFor: const Duration(seconds: 3),
      onResult: (result) {
        final transcript = result.recognizedWords.trim();
        if (result.finalResult && transcript.isNotEmpty) {
          unawaited(onFinalResult(transcript));
        }
      },
    );
  }

  @override
  Future<void> stopListening() => _recognizer.stop();

  @override
  Future<void> speak(String text) async {
    await _synthesizer.speak(text);
  }

  @override
  Future<void> stopSpeaking() async {
    await _synthesizer.stop();
  }

  Future<void> dispose() async {
    await _recognizer.stop();
    await _synthesizer.stop();
  }
}
