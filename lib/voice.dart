import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import 'content.dart';
import 'game_state.dart';

/// Mimo's mouth: wraps the text-to-speech engine and exposes observable state.
class Voice extends ChangeNotifier {
  final GameState game;
  final FlutterTts _tts = FlutterTts();

  bool speaking = false;
  String bubble = '';
  String currentText = '';
  (int, int)? range;
  String? missing;
  Timer? _fake;
  int _id = 0;

  Voice(this.game) {
    _tts.setStartHandler(() {
      speaking = true;
      notifyListeners();
    });
    void finished() {
      speaking = false;
      range = null;
      notifyListeners();
    }

    _tts.setCompletionHandler(finished);
    _tts.setCancelHandler(finished);
    _tts.setErrorHandler((_) => finished());
    _tts.setProgressHandler((text, start, end, word) {
      range = (start, end);
      notifyListeners();
    });
  }

  Future<void> say(String text, {String lang = 'en', String? caption, double? pitch, double rate = 0.95}) async {
    final my = ++_id;
    bubble = caption ?? text;
    currentText = text;
    range = null;
    missing = null;
    notifyListeners();
    if (!game.sound) {
      _fakeTalk(text);
      return;
    }
    final tag = Content.ttsLocales[lang] ?? 'en-US';
    try {
      final ok = await _tts.isLanguageAvailable(tag);
      if (my != _id) return;
      if (ok == false || ok == 0) {
        missing = lang;
        _fakeTalk(text);
        return;
      }
      await _tts.setLanguage(tag);
      await _tts.setPitch(pitch ?? (lang == 'en' ? game.pitch : 1.1));
      await _tts.setSpeechRate((rate * 0.5).clamp(0.1, 1.0));
      if (my != _id) return;
      await _tts.speak(text);
    } catch (_) {
      _fakeTalk(text);
    }
  }

  /// Speaks and completes when Mimo has finished talking (or after ~40 seconds).
  Future<void> sayWait(String text, {String lang = 'en', String? caption, double? pitch, double rate = 0.95}) async {
    await say(text, lang: lang, caption: caption, pitch: pitch, rate: rate);
    var waited = 0;
    while (!speaking && waited < 1500) {
      await Future.delayed(const Duration(milliseconds: 100));
      waited += 100;
    }
    waited = 0;
    while (speaking && waited < 40000) {
      await Future.delayed(const Duration(milliseconds: 150));
      waited += 150;
    }
  }

  void _fakeTalk(String text) {
    speaking = true;
    notifyListeners();
    _fake?.cancel();
    _fake = Timer(Duration(milliseconds: (text.length * 55).clamp(600, 6000)), () {
      speaking = false;
      notifyListeners();
    });
  }

  Future<void> stop() async {
    _id++;
    _fake?.cancel();
    speaking = false;
    range = null;
    notifyListeners();
    try {
      await _tts.stop();
    } catch (_) {}
  }
}

/// Mimo's ears: wraps speech-to-text.
class Ear extends ChangeNotifier {
  final stt.SpeechToText _stt = stt.SpeechToText();
  bool listening = false;
  double rms = 0;
  String error = '';
  bool _inited = false;
  bool available = false;

  /// Initialises the recognizer; this also asks Android for the microphone permission.
  Future<bool> init() async {
    if (_inited && available) return true;
    available = await _stt.initialize(
      onError: (e) {
        listening = false;
        rms = 0;
        error = switch (e.errorMsg) {
          'error_no_match' || 'error_speech_timeout' => "I didn't hear anything. Try again!",
          'error_permission' => 'Please allow the microphone.',
          'error_network' || 'error_network_timeout' => 'Speech needs internet on some phones.',
          _ => 'Something went wrong. Try again!',
        };
        notifyListeners();
      },
      onStatus: (s) {
        if (s == 'done' || s == 'notListening') {
          listening = false;
          rms = 0;
          notifyListeners();
        }
      },
    );
    _inited = true;
    if (!available) {
      error = 'Please allow the microphone, and make sure speech recognition is available on this phone.';
      notifyListeners();
    }
    return available;
  }

  Future<void> start(String localeId, void Function(String text) onResult) async {
    error = '';
    if (!await init()) return;
    if (_stt.isListening) await _stt.cancel();
    listening = true;
    notifyListeners();
    await _stt.listen(
      listenOptions: stt.SpeechListenOptions(
        localeId: localeId,
        listenFor: const Duration(seconds: 20),
        pauseFor: const Duration(seconds: 3),
        partialResults: false,
        cancelOnError: true,
        listenMode: stt.ListenMode.dictation,
      ),
      onSoundLevelChange: (level) {
        rms = ((level + 2) / 12).clamp(0.0, 1.0);
        notifyListeners();
      },
      onResult: (r) {
        if (!r.finalResult) return;
        listening = false;
        rms = 0;
        if (r.recognizedWords.trim().isEmpty) {
          error = "I didn't catch that. Try again!";
          notifyListeners();
        } else {
          notifyListeners();
          onResult(r.recognizedWords);
        }
      },
    );
  }

  Future<void> stop() async {
    try {
      await _stt.cancel();
    } catch (_) {}
    listening = false;
    rms = 0;
    notifyListeners();
  }
}
