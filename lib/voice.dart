import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import 'content.dart';
import 'game_state.dart';
import 'voice_config.dart';
import 'voices.dart';

/// Mimo's mouth: wraps the text-to-speech engine and exposes observable state.
class Voice extends ChangeNotifier {
  final GameState game;
  final FlutterTts _tts = FlutterTts();

  bool speaking = false;
  String bubble = '';
  String currentText = '';
  (int, int)? range;
  String? missing;
  Timer? _fake, _guard, _hide;
  bool _wasSpeaking = false;
  int _id = 0;
  int _chain =
      0; // bumped whenever something new should interrupt a multi-sentence line
  final Random _rnd = Random();

  /// The voices stored on the phone, per language (see [_offlineVoices]).
  final Map<String, List<Map<String, String>>> _offlineCache = {};

  /// The speech bubble disappears a moment after the guide has finished speaking.
  @override
  void notifyListeners() {
    if (speaking) {
      _hide?.cancel();
    } else if (_wasSpeaking) {
      _hideBubbleSoon(_id, 1200);
    }
    _wasSpeaking = speaking;
    super.notifyListeners();
  }

  /// Clears the bubble after [ms], unless something newer has been said or is being said.
  void _hideBubbleSoon(int id, int ms) {
    _hide?.cancel();
    _hide = Timer(Duration(milliseconds: ms), () {
      if (id != _id || speaking || bubble.isEmpty) return;
      bubble = '';
      super.notifyListeners();
    });
  }

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  Voice(this.game) {
    _tts.setStartHandler(() {
      _lastStartMs = DateTime.now().millisecondsSinceEpoch;
      silent = false;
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
    _tts.setErrorHandler((message) {
      if (kDebugMode) debugPrint('TTS error: $message');
      lastError = '$message';
      final bad = _usedVoice;
      if (bad != null && _retriedId != _id) {
        // a voice from the phone's list that cannot really speak (not installed, or it needs the
        // internet): never use it again, and say this line again with the normal voice
        _badVoices.add(bad);
        _offlineCache.clear();
        _usedVoice = null;
        _retriedId = _id;
        unawaited(_speakPlain());
        return;
      }
      silent = true;
      // the engine itself is unhappy: choose one again before the next line
      _engineChecked = false;
      finished();
    });
    _tts.setProgressHandler((text, start, end, word) {
      range = (start, end);
      notifyListeners();
    });
  }

  /// [engine] picks one of the English voices installed on the phone (see [VoiceStyle.engine]).
  Future<void> say(
    String text, {
    String lang = 'en',
    String? caption,
    double? pitch,
    double rate = 0.95,
    int? engine,
  }) {
    _chain++;
    return _say(
      text,
      lang: lang,
      caption: caption,
      pitch: pitch,
      rate: rate,
      engine: engine,
    );
  }

  /// The last sentence that was said (for the "say it again" button), and its language.
  String _lastLine = '', _lastLineLang = 'en';
  String get lastLine => _lastLine;

  /// Says the last sentence once more. Does nothing before anything has been said.
  Future<void> replay() =>
      _lastLine.isEmpty ? Future.value() : say(_lastLine, lang: _lastLineLang);

  bool _engineChecked = false;

  /// True when the phone was asked to speak but never started (no working speech engine or voice).
  bool silent = false;
  int _lastStartMs = 0;

  /// Some phones (for example without a default speech engine chosen in their settings) have a
  /// speech engine installed but none selected, and then every word is silently lost. If the
  /// phone's default engine is missing or is not among the installed ones, pick an installed one
  /// (Google's if present) ourselves.
  Future<void> _ensureEngine() async {
    if (_engineChecked) return;
    if (kDebugMode) unawaited(_report());
    try {
      final raw = await _lim(_tts.getEngines);
      final engines = raw is List ? [for (final e in raw) '$e'] : <String>[];
      // Nothing listed yet is not remembered: the engine may still be starting up, and latching
      // "checked" here would leave the app silent for the rest of the run.
      if (engines.isEmpty) return;
      final def = await _lim(_tts.getDefaultEngine);
      final current = def == null ? '' : '$def';
      if (current.isEmpty || current == 'null' || !engines.contains(current)) {
        // (on some phones this call never answers: it must not hold up speaking)
        await _lim(
          _tts.setEngine(
            engines.contains(VoiceConfig.preferredEngine)
                ? VoiceConfig.preferredEngine!
                : engines.first,
          ),
        );
        // Choosing an engine builds a fresh one behind the scenes. Words sent to it before it has
        // finished starting are dropped without a sound, which is the very silence this guards
        // against, so give it a moment and forget the voices the old engine listed.
        await Future.delayed(const Duration(milliseconds: 500));
        _offlineCache.clear();
      }
      _engineChecked = true;
    } catch (_) {}
  }

  /// Waits for a speech-engine call at most [secs] seconds. Some phones' engines sometimes never
  /// answer, and then the app would wait forever and stay silent without saying why.
  Future<T?> _lim<T>(Future<T> call, {int secs = 3}) {
    // (the automated tests have no real speech engine, and a pending time limit would upset them)
    if (WidgetsBinding.instance.runtimeType.toString().contains('Test'))
      return call;
    return call
        .then<T?>((v) => v)
        .timeout(Duration(seconds: secs), onTimeout: () => null);
  }

  /// (debug runs only) Prints what the phone's speech engine can do, to find why nothing is heard.
  Future<void> _report() async {
    try {
      debugPrint(
        'TTS engines: ${await _tts.getEngines}  default: ${await _tts.getDefaultEngine}',
      );
      for (final t in ['en-US', 'en-GB', 'fr-FR', 'es-ES', 'ar-SA']) {
        debugPrint(
          'TTS isLanguageAvailable($t) = ${await _tts.isLanguageAvailable(t)}',
        );
      }
      final raw = await _tts.getVoices;
      if (raw is List) {
        final en = [
          for (final v in raw)
            if (v is Map && '${v['locale']}'.toLowerCase().startsWith('en')) v,
        ];
        debugPrint('TTS voices: ${raw.length} in total, ${en.length} English');
        for (final v in en.take(12)) {
          debugPrint('TTS   $v');
        }
      }
    } catch (e) {
      debugPrint('TTS report failed: $e');
    }
  }

  /// What the speech engine last reported when it failed (shown to help find the cause).
  String lastError = '';
  String? _usedVoice;
  final Set<String> _badVoices = {};
  int _retriedId = -1;
  String _lastText = '', _lastTag = 'en-US', _lastLang = 'en';
  double _lastPitch = 1.0, _lastRate = 0.5;

  /// Speaks the last line again with the language's normal voice.
  Future<void> _speakPlain() async {
    try {
      await _tts.setLanguage(_lastTag);
      // prefer a voice stored on the phone: never one that needs the internet. When the phone
      // lists none, the engine's own default still speaks, so it is worth asking anyway.
      final voices = await _offlineVoices(_lastLang, _lastTag);
      if (voices.isNotEmpty) {
        _usedVoice = voices.first['name'];
        await _tts.setVoice(voices.first);
      }
      await _tts.setPitch(_lastPitch);
      await _tts.setSpeechRate(_lastRate);
      await _tts.speak(_lastText);
    } catch (_) {
      silent = true;
      speaking = false;
      notifyListeners();
    }
  }

  /// The voices of language [lang] that are stored on the phone and work without the internet.
  /// Voices that are not installed, or that fetch their sound from a server, are left out: the app
  /// never goes online. Empty when there is none (then the guide cannot speak that language).
  Future<List<Map<String, String>>> _offlineVoices(
    String lang,
    String tag,
  ) async {
    final cached = _offlineCache[lang];
    if (cached != null) return cached;
    final found = <Map<String, String>>[];
    try {
      final raw = await _tts.getVoices;
      if (raw is List) {
        for (final v in raw) {
          if (v is Map) {
            final name = '${v['name']}', locale = '${v['locale']}';
            final features = '${v['features']}'.toLowerCase();
            final needsNet =
                '${v['network_required']}' == '1' ||
                name.toLowerCase().contains('network') ||
                features.contains('networkconnectionrequired');
            final missing = features.contains('notinstalled');
            final isServer = name.toLowerCase().contains('server');
            if (locale.toLowerCase().startsWith(lang) &&
                !needsNet &&
                !isServer &&
                !missing &&
                !name.toLowerCase().endsWith(
                  '-language',
                ) && // a language marker, not a voice
                !_badVoices.contains(name)) {
              found.add({'name': name, 'locale': locale});
            }
          }
        }
      }
    } catch (_) {}
    // Nothing found is not remembered: a phone that lists no voices now (the engine is still
    // waking up, or a voice is installed later) would otherwise stay silent for good.
    if (found.isEmpty) return found;
    // the exact locale first (en-US before en-GB), then by name
    final want = tag.toLowerCase().replaceAll('_', '-');
    found.sort((a, b) {
      final ax = a['locale']!.toLowerCase().replaceAll('_', '-') == want
          ? 0
          : 1;
      final bx = b['locale']!.toLowerCase().replaceAll('_', '-') == want
          ? 0
          : 1;
      return ax != bx ? ax - bx : a['name']!.compareTo(b['name']!);
    });
    return _offlineCache[lang] = found;
  }

  /// Speaks a whole line as one character. With several [styles] the voice changes from sentence
  /// to sentence, so a single character can sound like a small cast.
  Future<void> sayStyled(
    String text,
    List<VoiceStyle> styles, {
    String? caption,
    String lang = 'en',
  }) async {
    final chain = ++_chain;
    final parts = text
        .split(RegExp(r'(?<=[.!?])\s+'))
        .where((s) => s.trim().isNotEmpty)
        .toList();
    VoiceStyle? last;
    for (final part in parts) {
      if (chain != _chain) return;
      var s = styles[_rnd.nextInt(styles.length)];
      if (styles.length > 1 && s == last) {
        s = styles[(styles.indexOf(s) + 1) % styles.length];
      }
      last = s;
      await _say(
        part,
        lang: lang,
        caption: caption ?? text,
        pitch: s.pitch,
        rate: s.rate,
        engine: s.engine,
      );
      final mine = _id;
      var waited = 0;
      while (!speaking && waited < 1500 && mine == _id) {
        await Future.delayed(const Duration(milliseconds: 100));
        waited += 100;
      }
      waited = 0;
      while (speaking && waited < 40000 && mine == _id) {
        await Future.delayed(const Duration(milliseconds: 150));
        waited += 150;
      }
    }
  }

  Future<void> _say(
    String text, {
    String lang = 'en',
    String? caption,
    double? pitch,
    double rate = 0.95,
    int? engine,
  }) async {
    if (_suspended) return;
    if (kDebugMode) debugPrint('TTS say [$lang]: "$text"');
    final my = ++_id;
    bubble = caption ?? text;
    currentText = text;
    _lastLine = text;
    _lastLineLang = lang;
    range = null;
    missing = null;
    notifyListeners();
    if (!game.sound) {
      _fakeTalk(text);
      return;
    }
    final tag = Content.ttsLocales[lang] ?? 'en-US';
    try {
      await _ensureEngine();
      if (my != _id) return;
      final ok = await _lim(_tts.isLanguageAvailable(tag));
      if (my != _id) return;
      bool available = true;
      if (ok is bool) {
        available = ok;
      } else if (ok is num) {
        // Android TTS result codes: 0 = LANG_AVAILABLE, 1 = LANG_COUNTRY_AVAILABLE, 2 = LANG_COUNTRY_VAR_AVAILABLE.
        // Negative values (-1, -2) indicate missing data or unsupported language.
        available = ok >= 0;
      } else if (ok != null) {
        available = !'$ok'.toLowerCase().contains('not');
      }
      if (!available) {
        missing = lang;
        _fakeTalk(text);
        return;
      }
      await _lim(_tts.setVolume(1.0));
      await _lim(_tts.setLanguage(tag));
      _usedVoice = null;
      // Always a voice stored on the phone, never one that fetches its sound from the internet.
      // (The mixed character voices choose among them by number.)
      final voices = await _offlineVoices(lang, tag);
      if (my != _id) return;
      // No voice in the list is not the same as no voice at all: plenty of phones answer getVoices
      // with nothing useful and still speak perfectly with the engine's own default. Giving up
      // here is what made the guide mime the words in silence.
      if (voices.isNotEmpty) {
        // one consistent voice (see voice_config.dart), unless the guides' own voices are switched on
        final v = VoiceConfig.characterVoices && engine != null
            ? voices[engine % voices.length]
            : voices[VoiceConfig.pickVoice([
                for (final x in voices) x['name'] ?? '',
              ]).clamp(0, voices.length - 1)];
        await _lim(_tts.setVoice(v));
        _usedVoice = v['name'];
      }
      final usedPitch = VoiceConfig.characterVoices
          ? (pitch ?? (lang == 'en' ? game.pitch : 1.1))
          : VoiceConfig.pitch;
      final usedRate =
          ((VoiceConfig.characterVoices ? rate : VoiceConfig.rate) * 0.5).clamp(
            0.1,
            1.0,
          );
      await _lim(_tts.setPitch(usedPitch));
      await _lim(_tts.setSpeechRate(usedRate));
      _lastText = text;
      _lastTag = tag;
      _lastLang = lang;
      _lastPitch = usedPitch;
      _lastRate = usedRate;
      if (my != _id) return;
      // If nothing has started within 6 seconds, say so on screen instead of staying silent.
      final askedAt = DateTime.now().millisecondsSinceEpoch;
      Timer(const Duration(seconds: 6), () {
        if (_lastStartMs < askedAt && !silent && my == _id) {
          silent = true;
          // nothing came out: pick the engine again before the next line, in case the one in use
          // never started properly
          _engineChecked = false;
          notifyListeners();
        }
      });
      await _lim(_tts.speak(text), secs: 5);
      // Some phones never report that speaking has finished. Without this the app would think it
      // is still talking forever, and the microphone would never listen again.
      _guard?.cancel();
      _guard = Timer(
        Duration(
          milliseconds: (text.length * 160 / rate).clamp(3000, 25000).toInt(),
        ),
        () {
          if (my == _id && speaking) {
            speaking = false;
            range = null;
            notifyListeners();
          }
        },
      );
    } catch (_) {
      _fakeTalk(text);
    }
  }

  /// Speaks and completes when Mimo has finished talking (or after ~40 seconds).
  Future<void> sayWait(
    String text, {
    String lang = 'en',
    String? caption,
    double? pitch,
    double rate = 0.95,
    int? engine,
  }) async {
    await say(
      text,
      lang: lang,
      caption: caption,
      pitch: pitch,
      rate: rate,
      engine: engine,
    );
    var waited = 0;
    while (!speaking && waited < 1500 && !_suspended) {
      await Future.delayed(const Duration(milliseconds: 100));
      waited += 100;
    }
    waited = 0;
    while (speaking && waited < 40000 && !_suspended) {
      await Future.delayed(const Duration(milliseconds: 150));
      waited += 150;
    }
  }

  /// The long text being read aloud by [readLong] (null when nothing is), and where in it the
  /// piece being spoken now begins, so a screen can light up the word that is being said.
  String? readingText;
  int readOffset = 0;

  /// Reads a long text (a story) in short pieces of a few sentences, one after the other. Phones'
  /// speech engines cut off or stumble on very long texts, and a short piece is always clear. The
  /// voice is always the phone's first English voice at a normal pace, so every story sounds the
  /// same. Ends when the last piece is finished, or at once when [stop] is called.
  Future<void> readLong(
    String text, {
    String? caption,
    double pitch = 1.0,
    double rate = 0.9,
  }) async {
    final chain = ++_chain;
    readingText = text;
    notifyListeners();
    for (final (start, part) in _pieces(text)) {
      if (chain != _chain) return;
      readOffset = start;
      await _say(part, caption: caption ?? text, pitch: pitch, rate: rate);
      final mine = _id;
      var waited = 0;
      while (!speaking && waited < 1500 && mine == _id && !_suspended) {
        await Future.delayed(const Duration(milliseconds: 100));
        waited += 100;
      }
      waited = 0;
      while (speaking && waited < 40000 && mine == _id && !_suspended) {
        await Future.delayed(const Duration(milliseconds: 150));
        waited += 150;
      }
      if (chain == _chain)
        await Future.delayed(const Duration(milliseconds: 250));
    }
    if (chain == _chain) {
      readingText = null;
      notifyListeners();
    }
  }

  /// Cuts [text] after the sentence that takes a piece past [target] characters. Each piece is an
  /// exact part of the text, with the position where it starts.
  static List<(int, String)> _pieces(String text, {int target = 180}) {
    final out = <(int, String)>[];
    var start = 0;
    for (final m in RegExp('[^.!?]*[.!?]+[”’"\')]*\\s*').allMatches(text)) {
      if (m.end - start >= target) {
        out.add((start, text.substring(start, m.end).trimRight()));
        start = m.end;
      }
    }
    if (start < text.length && text.substring(start).trim().isNotEmpty) {
      out.add((start, text.substring(start).trimRight()));
    }
    return out;
  }

  /// Splits a text the way [readLong] does (exposed for tests).
  @visibleForTesting
  static List<(int, String)> piecesOf(String text, {int target = 180}) =>
      _pieces(text, target: target);

  /// Moves the guide's mouth while a sound that is not the speech engine plays (the 🎤 echo of
  /// the child's own recorded voice), without saying anything.
  void lipSync(bool on) {
    if (on) {
      _fake?.cancel();
      _guard?.cancel();
    }
    speaking = on;
    if (!on) range = null;
    notifyListeners();
  }

  void _fakeTalk(String text) {
    speaking = true;
    notifyListeners();
    _fake?.cancel();
    _fake = Timer(
      Duration(milliseconds: (text.length * 55).clamp(600, 6000)),
      () {
        speaking = false;
        notifyListeners();
      },
    );
  }

  /// True while the app is out of sight (minimized, screen locked). Nothing may start speaking
  /// then, even a line that a running routine (a song, a story) tries to say next.
  bool _suspended = false;
  bool get suspended => _suspended;

  /// The app left the screen: silence everything now and refuse new speech until [resume].
  Future<void> suspend() {
    _suspended = true;
    return stop();
  }

  /// The app is back in front: speaking is allowed again (nothing old is replayed).
  void resume() => _suspended = false;

  Future<void> stop({bool notify = true}) async {
    _id++;
    _chain++;
    _fake?.cancel();
    _guard?.cancel();
    _hide?.cancel();
    readingText = null;
    speaking = false;
    range = null;
    // A disposing screen may stop audio while Flutter is finalizing its tree.
    // Its replacement will read the stopped state on its first build.
    if (notify) notifyListeners();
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
          'error_no_match' ||
          'error_speech_timeout' => "I didn't hear anything. Try again!",
          'error_permission' => 'Please allow the microphone (Settings → Apps → WiggleGo → Permissions).',
          'error_language_not_supported' || 'error_language_unavailable' =>
            'This phone has no offline speech pack for that language. Download it once in the Google app: '
                'Settings → Voice → Offline speech recognition.',
          'error_busy' || 'error_recognizer_busy' =>
            'The phone is busy listening. Wait a moment and tap again.',
          'error_network' || 'error_network_timeout' =>
            'The app works offline only, and this phone has no offline speech pack. Download it once in the Google app: '
                'Settings → Voice → Offline speech recognition.',
          _ => 'Something went wrong. Try again!',
        };
        notifyListeners();
      },
      onStatus: (s) {
        if (s == 'done' || s == 'notListening') {
          listening = false;
          rms = 0;
        }
        notifyListeners();
      },
    );
    _inited = true;
    if (!available) {
      error = 'Please allow the microphone, and make sure speech recognition is available on this phone.';
      notifyListeners();
    }
    return available;
  }

  /// When the current listening started (to notice a recognizer that got stuck).
  int listeningSince = 0;

  Future<void> start(
    String localeId,
    void Function(String text) onResult,
  ) async {
    error = '';
    if (!await init()) return;
    try {
      if (_stt.isListening) await _stt.cancel();
    } catch (_) {}
    listening = true;
    listeningSince = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
    try {
      await _listen(localeId, onResult);
    } catch (_) {
      // the recognizer was busy or failed to start: mark it free so it is tried again shortly
      listening = false;
      rms = 0;
      notifyListeners();
    }
  }

  Future<void> _listen(
    String localeId,
    void Function(String text) onResult,
  ) async {
    await _stt.listen(
      listenOptions: stt.SpeechListenOptions(
        // only the phone's own recognizer: your voice is never sent over the internet
        onDevice: true,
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
