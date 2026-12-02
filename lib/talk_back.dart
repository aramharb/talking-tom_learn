import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'voices.dart';

/// What the talk-back microphone is doing.
enum TalkState { off, waiting, hearing, playing }

/// Talking-pet echo: records what the child says and plays the very same sound back in the
/// guide's voice (higher, lower, faster, slower). Nothing is turned into text, so it works in
/// every language and needs no speech pack, no internet and no speech service on the phone.
///
/// Speech is noticed by loudness: the room's quiet level is learned while listening, and a sound
/// clearly above it starts a take, which ends after a short silence. The recording stays on this
/// phone, in the app's own temporary folder, and is overwritten by the next take.
class TalkBack extends ChangeNotifier {
  TalkBack({required this.busy});

  /// True while the guide is talking itself: what the microphone picks up then is the guide's
  /// own voice, never something to repeat.
  final bool Function() busy;

  TalkState state = TalkState.off;

  /// How loud the microphone is right now, from 0 to 1 (for the listening animation).
  double level = 0;

  /// Why the microphone could not start (shown on screen), or empty.
  String error = '';

  /// Called when a take starts playing back, with the voice it is played in.
  void Function(VoiceStyle style)? onPlay;

  // (created only when first needed: making them talks to the phone, which tests have no part of)
  AudioRecorder? _rec;
  AudioPlayer? _player;
  StreamSubscription<Amplitude>? _amp;
  String? _path;
  List<VoiceStyle> _styles = VoiceStyles.resolve(const []);
  final Random _rnd = Random();
  int _run = 0; // bumped by stop(): a take that is still finishing then does nothing more

  // what the current recording has heard so far, in milliseconds since it began
  int _startedMs = 0, _speechFrom = -1, _lastLoudMs = 0;
  double _floor = -45; // the room's quiet level, in dBFS

  static const _tick = Duration(milliseconds: 80);
  static const _calibrateMs = 600; // every recording first learns how loud the room is
  static const _rise = 15.0; // dB above the quiet level that counts as speaking
  static const _endSilenceMs = 900; // this much quiet after speaking ends the take
  static const _maxTakeMs = 8000; // a take never runs longer than this
  static const _restartMs = 20000; // nothing said for this long: start a fresh recording

  bool get on => state != TalkState.off;

  /// Asks for the microphone permission (the phone shows its own question the first time).
  /// Done on its own, before listening starts: the phone's question briefly sends the app to the
  /// background, which switches the microphone off.
  Future<bool> allowed() async {
    try {
      return await (_rec ??= AudioRecorder()).hasPermission();
    } catch (_) {
      return false;
    }
  }

  /// Starts listening. [styles] are the guide's active voices, one is picked for every take.
  /// Returns false (with [error] set) when the microphone is not allowed or cannot start.
  Future<bool> start(List<VoiceStyle> styles) async {
    if (on) return true;
    _styles = styles.isEmpty ? VoiceStyles.resolve(const []) : styles;
    error = '';
    final rec = _rec ??= AudioRecorder();
    try {
      if (!await rec.hasPermission()) {
        error = 'Please allow the microphone (Settings → Apps → Mimo Learns → Permissions).';
        notifyListeners();
        return false;
      }
      _path ??= '${(await getTemporaryDirectory()).path}${Platform.pathSeparator}talk_back.wav';
    } catch (e) {
      error = 'The microphone could not start on this phone.';
      if (kDebugMode) debugPrint('TALKBACK start failed: $e');
      notifyListeners();
      return false;
    }
    final run = ++_run;
    _floor = -45;
    return _record(run);
  }

  /// Stops everything: no more listening, and a take that is playing is cut off.
  Future<void> stop() async {
    _run++;
    state = TalkState.off;
    level = 0;
    notifyListeners();
    await _amp?.cancel();
    _amp = null;
    try {
      await _rec?.cancel();
    } catch (_) {}
    try {
      await _player?.stop();
    } catch (_) {}
  }

  /// A new recording, waiting for the child to speak.
  Future<bool> _record(int run) async {
    final rec = _rec!;
    try {
      if (await rec.isRecording()) await rec.cancel();
      await rec.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 22050,
          numChannels: 1,
          // the phone's own clean-up flattens a child's voice and can cut quiet words: off
          autoGain: false,
          echoCancel: false,
          noiseSuppress: false,
        ),
        path: _path!,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('TALKBACK record failed: $e');
      error = 'The microphone is busy or not available. Try again in a moment.';
      state = TalkState.off;
      notifyListeners();
      return false;
    }
    if (run != _run) return false;
    _startedMs = DateTime.now().millisecondsSinceEpoch;
    _speechFrom = -1;
    _lastLoudMs = 0;
    state = TalkState.waiting;
    notifyListeners();
    await _amp?.cancel();
    _amp = rec.onAmplitudeChanged(_tick).listen((a) => _onLevel(run, a.current));
    return true;
  }

  void _onLevel(int run, double db) {
    if (_restarting || run != _run) return;
    if (state != TalkState.waiting && state != TalkState.hearing) return;
    if (db.isNaN || db.isInfinite) return;
    final now = DateTime.now().millisecondsSinceEpoch - _startedMs;
    if (busy()) {
      // the guide is talking: never take its voice for the child's, and start afresh after
      unawaited(_restart(run));
      return;
    }
    if (state == TalkState.waiting && now < _calibrateMs) {
      // a TV, a fan or a busy classroom is not someone talking to the guide: learn its level first
      _floor = now < 2 * _tick.inMilliseconds ? db : _floor * 0.6 + db * 0.4;
      level = 0;
      return;
    }
    // (in a very loud room the bar would sit above the loudest sound: keep it reachable)
    final bar = min(_floor + _rise, -6.0);
    level = ((db - _floor) / 30).clamp(0.0, 1.0);
    final loud = db > bar && db > -55;
    if (state == TalkState.waiting) {
      if (loud) {
        state = TalkState.hearing;
        _speechFrom = now;
        _lastLoudMs = now;
      } else {
        // keep learning the room: the quiet level follows a quieter room quickly, a louder one slowly
        _floor = db < _floor ? _floor * 0.7 + db * 0.3 : _floor * 0.97 + db * 0.03;
        if (now > _restartMs) unawaited(_restart(run));
      }
      notifyListeners();
      return;
    }
    // hearing
    if (db > bar - _rise * 0.4) _lastLoudMs = now;
    final spoke = now - _speechFrom;
    if (now - _lastLoudMs > _endSilenceMs || spoke > _maxTakeMs) {
      unawaited(_playBack(run, _speechFrom, _lastLoudMs));
    }
    notifyListeners();
  }

  bool _restarting = false;

  Future<void> _restart(int run) async {
    if (_restarting || run != _run) return;
    _restarting = true;
    // (a take the guide talked over is dropped: it would echo the guide, not the child)
    _speechFrom = -1;
    state = TalkState.waiting;
    level = 0;
    notifyListeners();
    await _amp?.cancel();
    _amp = null;
    try {
      while (busy() && run == _run) {
        await Future.delayed(const Duration(milliseconds: 200));
      }
      if (run == _run) await _record(run);
    } finally {
      _restarting = false;
    }
  }

  /// Plays the part of the recording between [fromMs] and [toMs] in one of the guide's voices,
  /// then listens again.
  Future<void> _playBack(int run, int fromMs, int toMs) async {
    if (run != _run || state != TalkState.hearing) return;
    state = TalkState.playing;
    level = 0;
    notifyListeners();
    await _amp?.cancel();
    _amp = null;
    String? path;
    try {
      path = await _rec!.stop();
    } catch (_) {}
    // a tap or a bump is not a word: anything shorter than a quarter of a second is dropped
    if (run == _run && path != null && toMs - fromMs >= 250) {
      final style = _styles[_rnd.nextInt(_styles.length)];
      onPlay?.call(style);
      try {
        final p = _player ??= AudioPlayer();
        await p.setFilePath(path);
        // just the words, with a little air either side
        await p.setClip(
          start: Duration(milliseconds: max(0, fromMs - 250)),
          end: Duration(milliseconds: toMs + 250),
        );
        await p.setVolume(1.0);
        await p.setPitch(_pitchFor(style));
        await p.setSpeed(_speedFor(style));
        if (run == _run) {
          await p.play(); // completes when the take has been played to its end (or stopped)
          await p.stop();
        }
      } catch (e) {
        if (kDebugMode) debugPrint('TALKBACK playback failed: $e');
      }
    }
    if (run != _run) return;
    // a short pause, so the end of the playback is not picked up as the start of the next take
    await Future.delayed(const Duration(milliseconds: 350));
    if (run == _run) await _record(run);
  }

  /// The playback pitch for a voice. The guide's voices are tuned for the speech engine (1 =
  /// normal); the same numbers shift a recorded voice up or down, kept within what sounds clear.
  static double _pitchFor(VoiceStyle s) => s.pitch.clamp(0.55, 2.0);

  /// The playback speed for a voice: a little of the voice's pace, so a giant drawls and a
  /// chipmunk chatters, but every word stays easy to follow.
  static double _speedFor(VoiceStyle s) => (0.4 + 0.6 * s.rate).clamp(0.7, 1.5);

  @visibleForTesting
  static double pitchFor(VoiceStyle s) => _pitchFor(s);
  @visibleForTesting
  static double speedFor(VoiceStyle s) => _speedFor(s);

  @override
  void dispose() {
    _run++;
    _amp?.cancel();
    _rec?.dispose();
    _player?.dispose();
    super.dispose();
  }
}
