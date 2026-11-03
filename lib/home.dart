import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'content.dart';
import 'data.dart';
import 'extra.dart';
import 'games.dart';
import 'echo.dart';
import 'mimo_cat.dart';
import 'quiz.dart';
import 'widgets.dart';

class _Tile {
  final String emoji, label;
  final Widget Function(AppCtx)? screen;
  const _Tile(this.emoji, this.label, this.screen);
}

final _tiles = <_Tile>[
  _Tile('🍎', 'Math', (a) => QuizScreen(a, Subject.math)),
  _Tile('🔬', 'Science', (a) => QuizScreen(a, Subject.science)),
  _Tile('🗣️', 'Languages', (a) => QuizScreen(a, Subject.language)),
  _Tile('🦁', 'Counting', (a) => QuizScreen(a, Subject.counting)),
  _Tile('🕒', 'Clock', (a) => QuizScreen(a, Subject.clock)),
  _Tile('🔤', 'Spelling', (a) => SpellingScreen(a)),
  _Tile('🧠', 'Memory', (a) => MemoryScreen(a)),
  _Tile('🎤', 'Echo', (a) => EchoScreen(a)),
  _Tile('📚', 'Stories', (a) => StoryScreen(a)),
  _Tile('🛍️', 'Shop', (a) => ShopScreen(a)),
  _Tile('🏆', 'Trophies', (a) => TrophiesScreen(a)),
  const _Tile('💤', 'Sleep', null),
];

class HomeScreen extends StatefulWidget {
  final AppCtx app;
  const HomeScreen(this.app, {super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AppCtx get app => widget.app;
  final Random _rnd = Random();

  Mood? moodOverride;
  int reactKey = 0, petCount = 0, _token = 0;
  bool voiceMode = false;
  String lastHeard = '';
  int _lastLoud = 0, _lastShake = 0;
  bool _wasLoud = false;

  Timer? _overrideTimer, _tickTimer, _idleTimer, _listenTimer;
  StreamSubscription<AccelerometerEvent>? _accel;

  @override
  void initState() {
    super.initState();
    _tickTimer = Timer.periodic(const Duration(seconds: 3), (t) {
      // sleeping restores energy every 3 s; awake needs drop every 30 s
      if (app.game.sleeping) {
        app.game.tick();
      } else if (t.tick % 10 == 0) {
        app.game.tick();
      }
    });
    _scheduleIdle();
    app.ear.addListener(_onEar);
    try {
      _accel = accelerometerEventStream().listen((e) {
        final g = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
        final now = DateTime.now().millisecondsSinceEpoch;
        if (g > 24 && now - _lastShake > 2500 && mounted) {
          _lastShake = now;
          _shake();
        }
      }, onError: (_) {});
    } catch (_) {}
    Future.delayed(const Duration(milliseconds: 600), _greet);
  }

  @override
  void dispose() {
    app.ear.removeListener(_onEar);
    _overrideTimer?.cancel();
    _tickTimer?.cancel();
    _idleTimer?.cancel();
    _listenTimer?.cancel();
    _accel?.cancel();
    super.dispose();
  }

  void _greet() {
    final g = app.game;
    if (!mounted || g.greeted) return;
    g.greeted = true;
    if (g.dailyGift) {
      g.dailyGift = false;
      app.voice.say('Welcome back! Here are ten coins for visiting today. You are on a ${g.streak} day streak!');
    } else {
      app.voice.say("Hi! I'm ${g.name}, your teacher cat. Tap me, talk to me, or pick something to learn!");
    }
  }

  // ---------------- helpers ----------------

  void _react(Mood m, [int ms = 2600]) {
    _overrideTimer?.cancel();
    setState(() {
      moodOverride = m;
      reactKey++;
    });
    _overrideTimer = Timer(Duration(milliseconds: ms), () {
      if (mounted) setState(() => moodOverride = null);
    });
  }

  /// Runs a multi-step performance (joke, song, riddle...). Starting a new one cancels the previous.
  void _perform(Future<void> Function(bool Function() alive) body) {
    final id = ++_token;
    app.voice.stop();
    body(() => id == _token && mounted);
  }

  void _cancelRoutine() => _token++;

  Future<void> _wait(int ms) => Future.delayed(Duration(milliseconds: ms));

  // ---------------- performances ----------------

  void _tellJoke() => _perform((alive) async {
        final j = Content.pick(kJokes);
        _react(Mood.think, 20000);
        await app.voice.sayWait(j[0]);
        if (!alive()) return;
        await _wait(900);
        if (!alive()) return;
        _react(Mood.happy, 5000);
        await app.voice.sayWait(j[1], pitch: 1.8);
        if (!alive()) return;
        app.voice.say('Hehehe! Get it?', pitch: 1.9);
      });

  void _tellRiddle() => _perform((alive) async {
        final r = Content.pick(kRiddles);
        _react(Mood.think, 30000);
        await app.voice.sayWait('Here is a riddle. ${r[0]}');
        if (!alive()) return;
        await _wait(6000);
        if (!alive()) return;
        _react(Mood.happy, 4000);
        app.voice.say('The answer is: ${r[1]}!');
      });

  void _sing() => _perform((alive) async {
        final entry = Content.songs.entries.elementAt(_rnd.nextInt(Content.songs.length));
        _react(Mood.dance, 120000);
        await app.voice.sayWait("Let's sing the ${entry.key}!", pitch: 1.5);
        for (final line in entry.value) {
          if (!alive()) return;
          await app.voice.sayWait(line, pitch: 1.7, rate: 0.7);
        }
        if (!alive()) return;
        _react(Mood.happy, 3000);
        app.voice.say('Yay! That was fun!', pitch: 1.8);
        app.game.touch(joyAdd: 10, smartsAdd: 3);
      });

  void _dance() => _perform((alive) async {
        _react(Mood.dance, 6000);
        app.game.touch(joyAdd: 4);
        await app.voice.sayWait('Let us dance! La la la!', pitch: 1.8, rate: 0.8);
      });

  void _goToSleep() {
    _cancelRoutine();
    app.voice.say("Goodnight! Zzz... I'll rest and get my energy back.");
    app.game.setSleeping(true);
  }

  void _wake() {
    app.game.setSleeping(false);
    _react(Mood.happy);
    app.voice.say('Good morning! I feel great!');
  }

  void _shake() {
    if (app.game.sleeping) return;
    _cancelRoutine();
    _react(Mood.dizzy, 3500);
    app.voice.say('Whoa! Everything is spinning!', pitch: 1.9);
  }

  // ---------------- navigation ----------------

  Future<void> _open(Widget screen) async {
    _stopVoiceMode();
    app.game.setSleeping(false);
    _cancelRoutine();
    await openScreen(context, app, screen);
  }

  void _openTarget(String t) {
    final screen = switch (t) {
      'math' => QuizScreen(app, Subject.math),
      'science' => QuizScreen(app, Subject.science),
      'language' => QuizScreen(app, Subject.language),
      'counting' => QuizScreen(app, Subject.counting),
      'clock' => QuizScreen(app, Subject.clock),
      'spelling' => SpellingScreen(app),
      'memory' => MemoryScreen(app),
      'echo' => EchoScreen(app),
      'shop' => ShopScreen(app),
      'trophies' => TrophiesScreen(app),
      _ => StoryScreen(app),
    };
    _open(screen);
  }

  // ---------------- voice mode ----------------

  void _stopVoiceMode() {
    voiceMode = false;
    _listenTimer?.cancel();
    app.ear.stop();
  }

  Future<void> _toggleVoiceMode() async {
    if (voiceMode) {
      setState(_stopVoiceMode);
      app.voice.say("Okay, I'll stop listening.");
      return;
    }
    final ok = await app.ear.init();
    if (!ok || !mounted) {
      app.voice.say("Sorry, I can't use the microphone. Please allow it in your phone's settings.");
      return;
    }
    setState(() => voiceMode = true);
    app.voice.say("I'm listening! Try saying: tell me a joke.");
    _listenTimer?.cancel();
    // continuous listening: reopen the microphone whenever Mimo is quiet
    _listenTimer = Timer.periodic(const Duration(milliseconds: 900), (_) {
      if (voiceMode && !app.voice.speaking && !app.ear.listening && mounted) {
        app.ear.start('en_US', _hear);
      }
    });
  }

  void _onEar() {
    final ear = app.ear;
    // permission lost or recognizer gone: leave voice mode
    if (voiceMode && (ear.error.contains('allow the microphone') || ear.error.contains('not available'))) {
      setState(_stopVoiceMode);
    }
    // reacting to loud sounds
    final loud = ear.rms > 0.88;
    if (loud && !_wasLoud && voiceMode && !app.voice.speaking) {
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - _lastLoud > 9000) {
        _lastLoud = now;
        _react(Mood.dizzy, 1800);
        app.voice.say("Whoa! That's loud!", pitch: 1.9);
      }
    }
    _wasLoud = loud;
  }

  /// Called with whatever the child said.
  void _hear(String text) {
    if (!mounted) return;
    setState(() => lastHeard = text);
    final g = app.game;
    g.echoUsed();
    if (g.sleeping) {
      _wake();
      return;
    }
    final c = Commands.parse(text);
    switch (c.type) {
      case CmdType.joke:
        _tellJoke();
      case CmdType.riddle:
        _tellRiddle();
      case CmdType.sing:
        _sing();
      case CmdType.dance:
        _dance();
      case CmdType.sleep:
        _goToSleep();
      case CmdType.wave:
        _react(Mood.wave, 3000);
        app.voice.say("Hello! I'm ${g.name}. Nice to hear you!", pitch: 1.7);
      case CmdType.howAreYou:
        _react(g.food < 30 || g.joy < 30 ? Mood.sad : Mood.happy);
        app.voice.say(g.food < 30
            ? "I'm hungry! Answer some math questions to feed me."
            : g.energy < 25
                ? "I'm so sleepy. Maybe it's time for bed?"
                : g.joy < 30
                    ? "I'm a little bored. Let's play a game!"
                    : "I'm purr-fect! Thank you for asking.");
      case CmdType.name:
        _react(Mood.happy);
        app.voice.say("My name is ${g.name}! I'm your teacher cat. What's your name?");
      case CmdType.fact:
        _react(Mood.think, 6000);
        app.voice.say(Content.pick(kFacts));
      case CmdType.help:
        app.voice.say(Commands.helpText);
      case CmdType.story:
        _openTarget('story');
      case CmdType.open:
        app.voice.say("Okay, let's go!");
        _openTarget(c.text);
      case CmdType.spell:
        _perform((alive) async {
          _react(Mood.think, 15000);
          final letters = c.text.toUpperCase().split('').join(', ');
          await app.voice.sayWait('${c.text} is spelled: $letters.', rate: 0.75);
          if (!alive()) return;
          _react(Mood.happy, 3000);
          app.voice.say('${c.text}! Did you get it?');
        });
      case CmdType.reply:
        _perform((alive) async {
          _react(Mood.happy, 8000);
          if (c.intro.isNotEmpty) {
            await app.voice.sayWait(c.intro);
            if (!alive()) return;
            app.voice.say(c.text, lang: c.lang);
          } else {
            app.voice.say(c.text);
          }
        });
      case CmdType.say:
        // Classic talking-pet behavior: repeat what the child said in a funny voice.
        _react(Mood.happy, 4000);
        app.voice.say(c.text, pitch: 1.9, rate: 1.1);
    }
  }

  // ---------------- idle behaviour ----------------

  void _scheduleIdle() {
    _idleTimer = Timer(Duration(milliseconds: 15000 + _rnd.nextInt(13000)), () {
      if (!mounted) return;
      final g = app.game;
      if (!g.sleeping && moodOverride == null && !app.voice.speaking && !app.ear.listening) {
        switch (_rnd.nextInt(5)) {
          case 0:
            if (g.energy < 60) {
              _react(Mood.yawn, 3200);
              app.voice.say('Yaaaawn... I am a little sleepy.', pitch: 1.1, rate: 0.7);
            } else {
              _react(Mood.wave, 2800);
              app.voice.say('Hi there! Want to learn something?');
            }
          case 1:
            _react(Mood.wave, 2800);
            app.voice.say('Psst! Try saying: tell me a joke.');
          case 2:
            app.voice.say(g.food < 50 ? 'My tummy is rumbling! Math questions feed me.' : 'Tap my nose, I dare you!');
          case 3:
            _react(Mood.happy);
            app.voice.say('Meow!', pitch: 1.8);
          default:
            app.voice.say('Did you know you can pet me? Slide your finger over my head!');
        }
      }
      _scheduleIdle();
    });
  }

  // ---------------- touch ----------------

  void _onTap(Zone z) {
    final g = app.game;
    if (g.sleeping) {
      _wake();
      return;
    }
    _cancelRoutine();
    switch (z) {
      case Zone.head:
        _react(Mood.happy);
        g.touch(joyAdd: 2, smartsAdd: 1);
        app.voice.say(Content.pick(kFacts));
      case Zone.belly:
        _react(Mood.happy);
        g.touch(joyAdd: 3);
        app.voice.say(Content.pick(['Hehe! That tickles!', 'Meow ha ha ha!', "Stop it, I'm giggling!"]), pitch: 1.8);
      case Zone.feet:
        _react(Mood.dizzy);
        app.voice.say('Whoa! Watch my toes! Boing boing!', pitch: 1.9);
      case Zone.ears:
        _react(Mood.listen, 2200);
        app.voice.say('Hehe, my ears are ticklish!', pitch: 1.8);
      case Zone.nose:
        _react(Mood.sneeze, 2000);
        app.voice.say('Ah... ah... achoo!', pitch: 1.8, rate: 0.8);
      case Zone.tail:
        _react(Mood.happy);
        app.voice.say('Meow! Careful with my tail!', pitch: 1.7);
    }
  }

  void _onDoubleTap() {
    if (app.game.sleeping) return;
    _cancelRoutine();
    _react(Mood.dance, 2600);
    app.game.touch(joyAdd: 3);
    app.voice.say('Wheeee!', pitch: 1.9);
  }

  void _onLongPress(Zone z) {
    if (app.game.sleeping) return;
    _cancelRoutine();
    _react(Mood.purr, 4200);
    app.game.touch(joyAdd: 4);
    app.voice.say('Purrrrrr... that feels so nice.', pitch: 0.9, rate: 0.6);
  }

  void _onPet(Zone z) {
    if (app.game.sleeping) return;
    petCount++;
    if (moodOverride != Mood.purr) _react(Mood.purr, 3200);
    app.game.touch(joyAdd: 1);
    if (petCount % 4 == 0 && !app.voice.speaking) {
      app.voice.say(Content.pick(['Purr purr purr.', 'Mmm, right there!', 'I love head scratches.']), pitch: 1.0, rate: 0.7);
    }
  }

  // ---------------- build ----------------

  @override
  Widget build(BuildContext context) {
    return Live(app, (context) {
      final g = app.game;
      final ear = app.ear;
      final baseMood = g.sleeping ? Mood.sleep : ((g.food < 25 || g.joy < 20) ? Mood.sad : Mood.normal);
      final mood = moodOverride ?? ((ear.listening && !g.sleeping) ? Mood.listen : baseMood);

      return Scaffold(
        body: Stack(children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFE0B2), Color(0xFFFFF3E0), Color(0xFFD7B98E)],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(children: [
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${g.name} · Level ${g.level}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: kInk)),
                        FractionallySizedBox(widthFactor: 0.9, child: ProgressBar(g.xpInLevel / 100, kOrange, height: 8)),
                      ]),
                    ),
                    MChip('🪙 ${g.coins}'),
                    const SizedBox(width: 6),
                    MChip('🔥 ${g.streak}'),
                    const SizedBox(width: 6),
                    MChip('⚙️', onTap: () => _open(ParentScreen(app))),
                  ]),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(children: [
                      Expanded(child: StatBar('🍖', g.food, const Color(0xFFEF5350))),
                      const SizedBox(width: 8),
                      Expanded(child: StatBar('⚡', g.energy, const Color(0xFFFFCA28))),
                      const SizedBox(width: 8),
                      Expanded(child: StatBar('😊', g.joy, const Color(0xFF66BB6A))),
                      const SizedBox(width: 8),
                      Expanded(child: StatBar('🧠', g.smarts, const Color(0xFF42A5F5))),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(children: [
                      Text(g.goalClaimed ? '🎯 Daily goal done! +20 🪙' : '🎯 Daily goal ${g.todayCorrect}/${g.dailyGoal}',
                          style: const TextStyle(fontSize: 12, color: kInk)),
                      const SizedBox(width: 8),
                      Expanded(child: ProgressBar(g.todayCorrect / g.dailyGoal, kTeal, height: 6)),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: SizedBox(
                      width: double.infinity,
                      child: Bubble(app.voice.bubble.isNotEmpty ? app.voice.bubble : 'Tap, pet or talk to me! Turn on 🎙️ Voice mode to chat.'),
                    ),
                  ),
                  if (voiceMode)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        lastHeard.isEmpty ? '🎙️ Listening... say “tell me a joke”' : '🎙️ You said: “$lastHeard”',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: Color(0xFFC62828)),
                      ),
                    ),
                  Expanded(
                    child: Stack(alignment: Alignment.center, children: [
                      const Align(alignment: Alignment.topLeft, child: Text('🪟', style: TextStyle(fontSize: 44))),
                      const Align(alignment: Alignment.bottomRight, child: Text('🪴', style: TextStyle(fontSize: 44))),
                      MimoHere(
                        app,
                        mood,
                        reactKey: reactKey,
                        earLevel: ear.rms,
                        onTap: _onTap,
                        onDoubleTap: _onDoubleTap,
                        onLongPress: _onLongPress,
                        onPet: _onPet,
                        onShake: _shake,
                      ),
                    ]),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      MChip(voiceMode ? '🎙️ Listening… (tap to stop)' : '🎙️ Voice mode',
                          bg: voiceMode ? const Color(0xFFFFCDD2) : Colors.white, onTap: _toggleVoiceMode),
                      const SizedBox(width: 8),
                      MChip('😂 Joke', onTap: () => g.sleeping ? null : _tellJoke()),
                      const SizedBox(width: 8),
                      MChip('🎵 Sing', onTap: () => g.sleeping ? null : _sing()),
                      const SizedBox(width: 8),
                      MChip('💃 Dance', onTap: () => g.sleeping ? null : _dance()),
                      const SizedBox(width: 8),
                      MChip('🧩 Riddle', onTap: () => g.sleeping ? null : _tellRiddle()),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(children: [
                      for (var r = 0; r < _tiles.length; r += 4)
                        Padding(
                          padding: EdgeInsets.only(top: r == 0 ? 0 : 6),
                          child: Row(children: [
                            for (var i = r; i < r + 4; i++) ...[
                              if (i > r) const SizedBox(width: 6),
                              Expanded(child: _tile(_tiles[i])),
                            ],
                          ]),
                        ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
          if (g.sleeping)
            Positioned.fill(
              child: GestureDetector(
                onTap: _wake,
                child: Container(
                  color: const Color(0xAA0D1B2A),
                  alignment: Alignment.topCenter,
                  padding: const EdgeInsets.only(top: 140),
                  child: Text(
                    '😴 ${g.name} is sleeping... Energy ${g.energy}%\nTap (or say hello) to wake up',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 18, decoration: TextDecoration.none),
                  ),
                ),
              ),
            ),
        ]),
      );
    });
  }

  Widget _tile(_Tile t) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      elevation: 3,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          if (t.screen != null) {
            _open(t.screen!(app));
          } else {
            _goToSleep();
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(children: [
            Text(t.emoji, style: const TextStyle(fontSize: 26)),
            Text(t.label,
                maxLines: 1, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kInk)),
          ]),
        ),
      ),
    );
  }
}
