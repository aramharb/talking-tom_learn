import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'closet.dart';
import 'care_spin.dart';
import 'content.dart';
import 'data.dart';
import 'duo.dart';
import 'extra.dart';
import 'friend_screens.dart';
import 'friends.dart';
import 'ads.dart';
import 'fun_data.dart';
import 'ambient.dart';
import 'dances.dart';
import 'camera_source.dart' show ExpressionSource;
import 'expression.dart' show ExprMood, Expression;
import 'paint_screen.dart';
import 'voices.dart';
import 'solo_stage.dart';
import 'talk_back.dart';
import 'game_state.dart';
import 'games.dart';
import 'echo.dart';
import 'hud.dart';
import 'mimo_cat.dart';
import 'quiz.dart';
import 'room.dart';
import 'widgets.dart';

class _Tile {
  final String emoji, label;
  final Widget Function(AppCtx)? screen;
  const _Tile(this.emoji, this.label, this.screen);
}

final _tiles = <_Tile>[
  _Tile('🐾', 'Friends', (a) => FriendsScreen(a)),
  const _Tile('🧼', 'Pet Care', null),
  const _Tile('🎰', 'Lucky Spin', null),
  _Tile('🍎', 'Math', (a) => QuizScreen(a, Subject.math)),
  _Tile('🔬', 'Science', (a) => QuizScreen(a, Subject.science)),
  _Tile('🗣️', 'Languages', (a) => QuizScreen(a, Subject.language)),
  _Tile('🦁', 'Counting', (a) => QuizScreen(a, Subject.counting)),
  _Tile('🕒', 'Clock', (a) => QuizScreen(a, Subject.clock)),
  _Tile('🔤', 'Spelling', (a) => SpellingScreen(a)),
  _Tile('🧠', 'Memory', (a) => MemoryScreen(a)),
  _Tile('🎤', 'Echo', (a) => EchoScreen(a)),
  _Tile('📚', 'Stories', (a) => StoryScreen(a)),
  _Tile('👗', 'Closet', (a) => ClosetScreen(a)),
  _Tile('🛍️', 'Shop', (a) => ShopScreen(a)),
  _Tile('🎨', 'Painting', (a) => PaintScreen(a)),
  _Tile('🏆', 'Trophies', (a) => TrophiesScreen(a)),
  const _Tile('💤', 'Sleep', null),
  const _Tile('💃', 'Dance', null),
];

/// The learning buttons of one friend (math, counting, clock...), for the mirror home screen.
List<
  ({String emoji, String label, Widget Function(AppCtx) screen, Color color})
>
learningTilesFor(Friend f) {
  return [
    for (final s in f.skills)
      (
        emoji: skillEmoji(s),
        label: skillLabel(s),
        screen: (AppCtx a) => skillScreen(s, a),
        color: f.color,
      ),
  ];
}

class HomeScreen extends StatefulWidget {
  final AppCtx app;

  /// Replaceable so tests do not need a real camera.
  final ExpressionSource Function()? sourceFactory;
  const HomeScreen(this.app, {super.key, this.sourceFactory});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  AppCtx get app => widget.app;
  final Random _rnd = Random();
  final DuoController duo = DuoController();

  /// The camera, quietly watching your face in the background, and a note of when it last spoke.
  late final AmbientSense _sense = AmbientSense(
    onMood: _reactToMood,
    sourceFactory: widget.sourceFactory,
  );
  int _lastMoodSpeechMs = 0;
  bool _paused = false; // the app is in the background

  Mood? moodOverride;
  int reactKey = 0, petCount = 0, _token = 0;
  int _lastShake = 0;

  Timer? _overrideTimer, _tickTimer, _idleTimer;
  StreamSubscription<AccelerometerEvent>? _accel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    app.game.addListener(_syncSenses);
    // (the camera and the microphone never start by themselves: only the 🤪 and 🎤 buttons turn
    // them on, and they ask for permission at that moment)
    _tickTimer = Timer.periodic(const Duration(seconds: 3), (t) {
      // sleeping restores energy every 3 s; awake needs drop every 30 s
      if (app.game.sleeping) {
        app.game.tick();
      } else if (t.tick % 10 == 0) {
        app.game.tick();
      }
    });
    _scheduleIdle();
    _talk.addListener(_onTalk);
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
    WidgetsBinding.instance.removeObserver(this);
    app.game.removeListener(_syncSenses);
    _sense.dispose();
    _stopVoiceMode();
    _talk.removeListener(_onTalk);
    _talk.dispose();
    _overrideTimer?.cancel();
    _tickTimer?.cancel();
    _idleTimer?.cancel();
    _accel?.cancel();
    duo.dispose();
    super.dispose();
  }

  void _greet() {
    final g = app.game;
    if (!mounted || g.greeted) return;
    g.greeted = true;
    final guideId = g.mainFriend;
    final guide = guideId == null ? null : Friends.byId(guideId);
    void welcome() {
      if (guide != null) {
        app.voice.sayStyled(
          guide.welcome,
          VoiceStyles.resolve(g.voicesFor(guide.id)),
        );
      } else {
        app.voice.say(
          "Hi! I'm ${g.name}, your teacher cat. Tap me, talk to me, or pick something to learn!",
        );
      }
    }

    if (guide != null) {
      // the guide says its own phrase and nothing else
      g.dailyGift = false;
      welcome();
    } else if (g.dailyGift) {
      g.dailyGift = false;
      // the gift first, then the guide introduces itself
      final gift = app.voice.sayWait(
        'Welcome back! Here are ten coins for visiting today. You are on a ${g.streak} day streak!',
      );
      if (guide != null) gift.then((_) => mounted ? welcome() : null);
    } else {
      welcome();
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

  /// Says one line of a routine in the chosen guide's own voices (Mimo's voice before a guide).
  Future<void> _line(String text, {double? pitch, double rate = 0.95}) {
    final id = app.game.mainFriend;
    if (id == null) return app.voice.sayWait(text, pitch: pitch, rate: rate);
    return app.voice.sayStyled(
      text,
      VoiceStyles.resolve(app.game.voicesFor(id)),
    );
  }

  /// A laugh: the little hop of the guide, or Mimo's happy face.
  void _laugh() {
    _react(Mood.happy, 3000);
    if (app.game.mainFriend != null) duo.react(0);
  }

  /// Tells a joke the way a person would: no announcement, it just starts. Which joke comes from
  /// the child's age band and is never repeated until the pool has been used up.
  void _tellJoke() => _perform((alive) async {
    final band = app.game.ageBand;
    final pool = FunPools.jokes(band);
    final j = pool[app.game.pickFresh('joke$band', pool.length, _rnd)];
    _react(Mood.think, 20000);
    await _line('${Content.pick(FunPools.jokeOpeners)} ${j[0]}');
    if (!alive()) return;
    await _wait(1200);
    if (!alive()) return;
    _laugh();
    await _line(j[1], pitch: 1.8);
    if (!alive()) return;
    await _wait(300);
    if (!alive()) return;
    _laugh();
    await _line(
      Content.pick([
        'Hehehe!',
        'Ha ha ha, get it?',
        'Hee hee, that one gets me every time!',
      ]),
      pitch: 1.9,
    );
  });

  /// Asks a riddle, waits quietly so the child can guess, then gives the answer with a laugh.
  void _tellRiddle() => _perform((alive) async {
    final band = app.game.ageBand;
    final pool = FunPools.riddles(band);
    final r = pool[app.game.pickFresh('riddle$band', pool.length, _rnd)];
    _react(Mood.think, 60000);
    await _line('${Content.pick(FunPools.riddleOpeners)} ${r[0]}');
    if (!alive()) return;
    await _wait(FunPools.guessSeconds[band] * 1000);
    if (!alive()) return;
    _laugh();
    final answer = r[1].replaceAll(RegExp(r'[!.]+$'), '');
    await _line('Did you get it? It is... $answer!', pitch: 1.8);
    if (!alive()) return;
    _laugh();
    await _line(Content.pick(['Hehehe!', 'Ha ha, tricky, right?']), pitch: 1.9);
  });

  /// True while a song is being sung, so a touch can stop it.
  bool _singing = false;

  /// Starts singing straight away, dancing between lines. A tap stops it.
  void _sing() => _perform((alive) async {
    final band = app.game.ageBand;
    final pool = FunPools.songs(band);
    final song = pool[app.game.pickFresh('song$band', pool.length, _rnd)];
    final id = app.game.mainFriend;
    _singing = true;
    try {
      _react(Mood.dance, 120000);
      for (final line in song.lines) {
        if (!alive()) return;
        if (id != null) duo.perform(Dances.pick(id, _rnd));
        await _line(line, pitch: 1.7, rate: 0.7);
      }
      if (!alive()) return;
      _laugh();
      app.game.touch(joyAdd: 10, smartsAdd: 3);
      await _line('Yay! That was fun!', pitch: 1.8);
    } finally {
      _singing = false;
    }
  });

  /// The guide on stage was touched: whatever routine is running ends. Returns true when that was
  /// a song, so the tap only stops the singing and the guide does not start chatting over it.
  bool _touchStage() {
    final was = _singing;
    _cancelRoutine();
    if (was) {
      _singing = false;
      app.voice.stop();
      if (mounted) setState(() => moodOverride = null);
    }
    return was;
  }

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
    // (holding the phone up to talk can shake it; with the 🎤 on the guide only repeats words)
    if (app.game.sleeping || micOn) return;
    _cancelRoutine();
    _react(Mood.dizzy, 3500);
    app.voice.say('Whoa! Everything is spinning!', pitch: 1.9);
  }

  /// Swipe up: Mimo jumps (the cat animates itself; this adds the voice).
  void _onJump() {
    if (app.game.sleeping) return;
    _cancelRoutine();
    app.voice.say(
      jumpLines[_rnd.nextInt(jumpLines.length)],
      pitch: 1.9,
      rate: 0.9,
    );
  }

  /// Swipe down: Mimo flops on the ground.
  void _onFlop() {
    if (app.game.sleeping) return;
    _cancelRoutine();
    app.voice.say(
      flopLines[_rnd.nextInt(flopLines.length)],
      pitch: 1.5,
      rate: 0.85,
    );
  }

  int _lastFaceTapMs = 0;
  int _lastFaceLine = -1;

  /// A tap on the face: Mimo reacts at once and answers with a short friendly line. Taps while the
  /// reaction is still running are ignored.
  void _onFaceTap() {
    if (app.game.sleeping) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastFaceTapMs < 2400 || app.voice.speaking) return;
    _lastFaceTapMs = now;
    _cancelRoutine();
    _react(Mood.angry, 2400);
    var i = _rnd.nextInt(faceTapLines.length);
    if (i == _lastFaceLine) i = (i + 1) % faceTapLines.length;
    _lastFaceLine = i;
    app.voice.say(faceTapLines[i], pitch: 1.3, rate: 0.9);
  }

  /// A quick swipe across the face: he is hurt and stays sad until he is fed.
  void _onSlap() {
    final g = app.game;
    if (g.sleeping) return;
    _cancelRoutine();
    g.slap();
    _react(Mood.sad, 5000);
    app.voice.say(
      Content.pick([
        'Oops! Please be gentle with me.',
        'Boop! That tickled a little. Gentle taps, please!',
        'Oh! Let us be kind and gentle, friend.',
      ]),
      pitch: 1.3,
      rate: 0.8,
    );
  }

  // ---------------- navigation ----------------

  Future<void> _open(Widget screen) async {
    final wasHurt = app.game.hurt;
    _stopVoiceMode();
    unawaited(_sense.pause()); // the camera is off while another screen is open
    app.game.setSleeping(false);
    _cancelRoutine();
    await openScreen(context, app, screen);
    if (!mounted) return;
    if (wasHurt && !app.game.hurt) {
      // he was fed: forgiven and happy again
      _react(Mood.happy, 4000);
      app.voice.say('Yum! Thank you! I am happy again!', pitch: 1.8);
    }
    _resumeSenses();
  }

  // ---------------- voice mode ----------------

  /// Ends the microphone session (the 🎤 button goes back to off). The microphone is only ever on
  /// during one of these sessions, which starts when the button is tapped.
  void _stopVoiceMode() {
    micOn = false;
    if (_talk.on) unawaited(_talk.stop());
  }

  /// The 🎤 echo: records the child and plays the same sound back in the guide's voice. No words
  /// are recognised, so it works in any language without a speech pack.
  late final TalkBack _talk = TalkBack(
    busy: () => app.voice.speaking && !_lipSyncing,
  );

  /// True while the guide's mouth is moving to a talk-back playback (not real speech).
  bool _lipSyncing = false;

  void _onTalk() {
    if (!mounted) return;
    final playing = _talk.state == TalkState.playing;
    if (playing != _lipSyncing) {
      _lipSyncing = playing;
      app.voice.lipSync(playing);
    }
    setState(() {});
  }

  // ---------------- camera and microphone in the background ----------------

  /// Whether the guide copies your face. Off whenever the app opens: the camera only runs after
  /// the 🤪 button is tapped, and stops when it is tapped again.
  bool mirrorOn = false;

  /// Asks a grown-up (once) to allow the camera and the microphone. True when allowed.
  Future<bool> _askConsent() async {
    final g = app.game;
    if (g.senseConsent == true) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('📷 Let your guide copy your face?'),
        content: const Text(
          'Your guide can use the front camera to copy your smile, your sad face and your funny faces, '
          'and the microphone to repeat what you say in funny voices.\n\n'
          'It all stays on this phone: nothing is recorded, saved or sent. Please ask a grown-up first. '
          'The camera is only on while the 🤪 button is switched on, and a grown-up can turn it all off '
          'in the Parent Zone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No thanks'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("I'm a grown-up: allow"),
          ),
        ],
      ),
    );
    if (!mounted) return false;
    g.setSenseConsent(ok == true);
    return ok == true;
  }

  /// The 🤪 button: switches face copying on or off.
  Future<void> _toggleMirror() async {
    if (mirrorOn) {
      setState(() => mirrorOn = false);
      unawaited(_sense.pause());
      return;
    }
    if (!await _askConsent() || !mounted) return;
    setState(() => mirrorOn = true);
    await _resumeSenses();
    if (!mounted) return;
    if (_sense.problem != null) {
      setState(() => mirrorOn = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_sense.problem!)));
    } else {
      final guide = Friends.byId(app.game.mainFriend ?? 'owl');
      app.voice.sayStyled(
        'Make a funny face! I will copy you.',
        VoiceStyles.resolve(app.game.voicesFor(guide.id)),
      );
    }
  }

  /// The camera comes back after a lesson only if the 🤪 button was on. Nothing else ever starts
  /// by itself: the microphone only works during a session started with the 🎤 button.
  Future<void> _resumeSenses() async {
    if (!mounted || _paused || !mirrorOn || app.game.senseConsent != true)
      return;
    await _sense.start();
  }

  /// The 🎤 button: a listening mode that stays on. The phone asks for the microphone permission
  /// the first time. Say something and the guide repeats it in a funny voice, then listens again,
  /// until the button is tapped off.
  bool micOn = false;

  Future<void> _toggleMic() async {
    if (micOn) {
      setState(_stopVoiceMode);
      return;
    }
    if (!await _askConsent() || !mounted) return;
    _stopVoiceMode(); // a clean start
    // (the permission question comes first, on its own: it briefly sends the app to the background)
    final allowed = await _talk.allowed();
    if (!mounted) return;
    if (!allowed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please allow the microphone (Settings → Apps → WiggleGo → Permissions).',
          ),
        ),
      );
      return;
    }
    app.voice.stop(); // the guide must not be heard and repeated
    final g = app.game;
    if (g.sleeping)
      g.setSleeping(false); // wakes up quietly, without a "good morning"
    final guide = Friends.byId(g.mainFriend ?? 'owl');
    setState(() => micOn = true);
    _talk.onPlay = (_) {
      if (!mounted) return;
      app.game.echoUsed();
      _react(Mood.happy, 3000);
    };
    final ok = await _talk.start(VoiceStyles.resolve(g.voicesFor(guide.id)));
    if (!mounted) return;
    if (!ok || !micOn) {
      if (_talk.on) unawaited(_talk.stop());
      setState(() => micOn = false);
      if (!ok) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_talk.error)));
      }
    }
    // (nothing is said when the 🎤 goes on: the guide only ever repeats the child's own voice, and
    // speaking now would be recorded and played back)
  }

  /// Reacts when a grown-up flips the switch in the Parent Zone.
  void _syncSenses() {
    if (!mounted) return;
    if (app.game.senseConsent != true &&
        (_sense.running || mirrorOn || micOn)) {
      _stopVoiceMode();
      mirrorOn = false;
      unawaited(_sense.pause());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _paused = false;
      _resumeSenses();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      // the camera and microphone never keep going while the app is out of sight
      _paused = true;
      _cancelRoutine(); // a song or joke in progress must not go on with its next line
      _stopVoiceMode();
      unawaited(_sense.pause());
    }
  }

  /// The guide comments when your face changes, not too often and never over its own voice.
  void _reactToMood(ExprMood mood) {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastMoodSpeechMs < 8000 ||
        app.voice.speaking ||
        // while the 🎤 is on the guide says nothing but the child's own words
        micOn ||
        app.game.sleeping) {
      return;
    }
    final lines = switch (mood) {
      ExprMood.happy => const [
        'Yay! I love your smile!',
        'Hehe, you look so happy!',
        'That is a great smile!',
      ],
      ExprMood.sad => const [
        'Oh no, are you sad? Here comes a big hug.',
        'Aww, it is okay to feel sad. I am here with you.',
      ],
      ExprMood.sleepy => const [
        'Are you sleepy? Yaaawn.',
        'Shh, someone is dozing off.',
      ],
      ExprMood.surprised => const [
        'Whoa! What happened?',
        'Ooh, you look surprised!',
      ],
      ExprMood.angry => const [
        'You look a little cross. Let us take a big breath together. In... and out.',
        'Uh oh, a grumpy face! A big breath will help.',
      ],
      _ => null,
    };
    if (lines == null) return;
    _lastMoodSpeechMs = now;
    final guide = Friends.byId(app.game.mainFriend ?? 'owl');
    app.voice.sayStyled(
      lines[_rnd.nextInt(lines.length)],
      VoiceStyles.resolve(app.game.voicesFor(guide.id)),
    );
  }

  // ---------------- idle behaviour ----------------

  void _scheduleIdle() {
    _idleTimer = Timer(Duration(milliseconds: 15000 + _rnd.nextInt(13000)), () {
      if (!mounted) return;
      final g = app.game;
      // a chosen guide stays quiet until it is tapped
      if (g.mainFriend == null &&
          !micOn &&
          !g.sleeping &&
          moodOverride == null &&
          !app.voice.speaking &&
          !app.ear.listening) {
        switch (_rnd.nextInt(5)) {
          case 0:
            if (g.energy < 60) {
              _react(Mood.yawn, 3200);
              app.voice.say(
                'Yaaaawn... I am a little sleepy.',
                pitch: 1.1,
                rate: 0.7,
              );
            } else {
              _react(Mood.wave, 2800);
              app.voice.say('Hi there! Want to learn something?');
            }
          case 1:
            _react(Mood.wave, 2800);
            app.voice.say('Psst! Try saying: tell me a joke.');
          case 2:
            app.voice.say(
              g.food < 50
                  ? 'My tummy is rumbling! Math questions feed me.'
                  : 'Tap my nose, I dare you!',
            );
          case 3:
            _react(Mood.happy);
            app.voice.say('Meow!', pitch: 1.8);
          default:
            app.voice.say(
              'Did you know you can pet me? Slide your finger over my head!',
            );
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
    if (g.hurt) {
      _react(Mood.sad, 2600);
      app.voice.say(
        'I am sad... feed me and I will smile again.',
        pitch: 1.3,
        rate: 0.8,
      );
      return;
    }
    switch (z) {
      case Zone.head:
        _react(Mood.happy);
        g.touch(joyAdd: 2, smartsAdd: 1);
        app.voice.say(Content.pick(kFacts));
      case Zone.belly:
        _react(Mood.happy);
        g.touch(joyAdd: 3);
        app.voice.say(
          Content.pick([
            'Hehe! That tickles!',
            'Meow ha ha ha!',
            "Stop it, I'm giggling!",
          ]),
          pitch: 1.8,
        );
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
    if (app.game.hurt) {
      _react(Mood.sad, 2600);
      app.voice.say('I am still sad. Please feed me.', pitch: 1.3, rate: 0.8);
      return;
    }
    _cancelRoutine();
    _react(Mood.purr, 4200);
    app.game.touch(joyAdd: 4);
    app.voice.say('Purrrrrr... that feels so nice.', pitch: 0.9, rate: 0.6);
  }

  void _onPet(Zone z) {
    if (app.game.sleeping || app.game.hurt) return;
    petCount++;
    if (moodOverride != Mood.purr) _react(Mood.purr, 3200);
    app.game.touch(joyAdd: 1);
    if (petCount % 4 == 0 && !app.voice.speaking) {
      app.voice.say(
        Content.pick([
          'Purr purr purr.',
          'Mmm, right there!',
          'I love head scratches.',
        ]),
        pitch: 1.0,
        rate: 0.7,
      );
    }
  }

  // ---------------- build ----------------

  @override
  Widget build(BuildContext context) {
    return Live(app, (context) {
      final g = app.game;
      final ear = app.ear;
      final baseMood = g.sleeping
          ? Mood.sleep
          : ((g.hurt || g.food < 25 || g.joy < 20) ? Mood.sad : Mood.normal);
      final listening =
          _talk.state == TalkState.waiting || _talk.state == TalkState.hearing;
      final mood =
          moodOverride ??
          (((ear.listening || listening) && !g.sleeping)
              ? Mood.listen
              : baseMood);

      // the 🎤 works silently; a short note says what it is doing
      final heard = switch (_talk.state) {
        TalkState.waiting => '🎙️ Say something!',
        TalkState.hearing => '🎙️ Listening...',
        _ => '',
      };
      final said = app.voice.bubble;

      return Scaffold(
        body: Stack(
          children: [
            // The room fills the whole screen. The floor sits just above the button bar.
            const Positioned.fill(
              child: RoomBackdrop(floorY: 0.56, rugY: 0.79),
            ),
            SafeArea(
              child: Column(
                children: [
                  _topBar(g),
                  Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (g.mainFriend != null)
                          // The chosen guide alone, bigger than the screen. Tap to chat, long press to dance.
                          SoloStage(
                            app,
                            Friends.byId(g.mainFriend!),
                            duo,
                            expression: _sense.expression,
                            onTouch: _touchStage,
                          )
                        else ...[
                          // Before a guide is chosen: Ollie and Pip, with Mimo as the little pet in front.
                          DuoStage(
                            app,
                            duo,
                            onOpen: _open,
                            expression: _sense.expression,
                          ),
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: SizedBox(
                              width: 62,
                              child: ValueListenableBuilder<Expression>(
                                valueListenable: _sense.expression,
                                builder: (context, face, _) => MimoHere(
                                  app,
                                  moodOverride ?? _faceMood(face) ?? mood,
                                  reactKey: reactKey,
                                  earLevel: micOn ? _talk.level : ear.rms,
                                  onTap: _onTap,
                                  onDoubleTap: _onDoubleTap,
                                  onLongPress: _onLongPress,
                                  onPet: _onPet,
                                  onShake: _shake,
                                  onSlap: _onSlap,
                                  onJump: _onJump,
                                  onFlop: _onFlop,
                                  onFaceTap: _onFaceTap,
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (mirrorOn)
                          Positioned(
                            top: 4,
                            left: 4,
                            child: _MirrorBadge(_sense),
                          ),
                        // what was just said, floating above the characters
                        Positioned(
                          top: 4,
                          left: 56,
                          right: 56,
                          child: IgnorePointer(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (heard.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      heard,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        shadows: [
                                          Shadow(
                                            color: Color(0xCC000000),
                                            blurRadius: 4,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                // (debug builds) what the microphone and the voice are doing, since
                                // some phones hide every log line
                                if (kDebugMode && micOn)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      '🐞 mic ${_talk.state.name} · level ${(_talk.level * 100).round()}% · '
                                      'voice ${app.voice.speaking ? 'speaking' : 'quiet'}'
                                      '${app.voice.silent ? ' · SILENT' : ''}'
                                      '${app.voice.missing != null ? ' · no ${app.voice.missing} voice' : ''}'
                                      '${app.voice.lastError.isEmpty ? '' : ' · tts error ${app.voice.lastError}'}'
                                      '${_talk.error.isEmpty ? '' : '\n${_talk.error}'}',
                                      key: const ValueKey('mic-debug'),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.yellowAccent,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        shadows: [
                                          Shadow(
                                            color: Color(0xFF000000),
                                            blurRadius: 3,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                if (said.isNotEmpty) SpeechCloud(said),
                                // explains why nothing is heard when the phone has no working voice
                                if (app.voice.silent ||
                                    app.voice.missing != null)
                                  VoiceWarning(app),
                              ],
                            ),
                          ),
                        ),
                        // round buttons down both sides: care, rewards and fun
                        if (g.mainFriend != null) ...[
                          // (the Shop, Trophies and Sleep buttons were removed; the rest is split in two columns)
                          _sideRail([
                            _tileSide('Friends', const Color(0xFF8E52E8)),
                            _tileSide('Pet Care', const Color(0xFF26A69A)),
                            _tileSide('Lucky Spin', const Color(0xFFFF9800)),
                            _tileSide('Closet', const Color(0xFFEC407A)),
                          ], left: true),
                          _sideRail([
                            _sideButton(
                              '🎉',
                              const Color(0xFFFFB300),
                              _showFun,
                            ),
                            _mirrorButton(),
                            _micButton(),
                          ], left: false),
                        ] else
                          _sideRail([
                            _sideButton(
                              '💃',
                              const Color(0xFFFF7AC8),
                              _showMoves,
                            ),
                            _sideButton(
                              '🎉',
                              const Color(0xFFFFB300),
                              _showFun,
                            ),
                            _micButton(),
                          ], left: false),
                        // Sound switched off (in the Parent Zone): the guide would only show its words.
                        // One tap turns it back on.
                        if (!g.sound)
                          Positioned(
                            left: 72,
                            right: 72,
                            bottom: 8,
                            child: GestureDetector(
                              key: const ValueKey('sound-off'),
                              onTap: () {
                                g.update(() => g.sound = true);
                                app.voice.say('Sound is on. Hello!');
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF3CD),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: kOrange, width: 2),
                                ),
                                child: const Text(
                                  '🔇 Sound is off. Tap here to turn it on',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: kInk,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  _bottomBar(),
                  const AdBanner(),
                ],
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
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }

  // ---------------- game-style controls ----------------

  /// Level badge on the left, coins and meters in the middle, settings on the right.
  Widget _topBar(GameState g) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LevelBadge(g.level, g.xpInLevel / 100),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  // coins and XP side by side; on a narrow phone (or once the XP runs into the
                  // thousands) the pair shrinks to fit instead of running off the edge
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CoinPill(g.coins, () => _open(ShopScreen(app))),
                        const SizedBox(width: 6),
                        _pill('⭐ ${g.xp} XP'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                MiniStats(g.food, g.energy, g.joy, g.smarts),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            children: [
              GlossyButton(
                '⚙️',
                () => _open(ParentScreen(app)),
                size: 42,
                color: const Color(0xFF8E52E8),
              ),
              const SizedBox(height: 6),
              _pill('🔥 ${g.streak}'),
              const SizedBox(height: 4),
              _pill(
                g.goalClaimed ? '🎯 ✓' : '🎯 ${g.todayCorrect}/${g.dailyGoal}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pill(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: const Color(0x80000000),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  static const _tileColors = [
    Color(0xFF5ED13A),
    Color(0xFF26C6DA),
    Color(0xFFFF9800),
    Color(0xFFAB5CF0),
    Color(0xFFFF6FA8),
    Color(0xFF42A5F5),
  ];

  /// The buttons of the bottom bar, each with the color of the friend it belongs to (or null).
  ///
  /// Once a guide has been chosen, the guide's own icons come first, then the everyday buttons,
  /// then the icons of the other friends who are unlocked. Subjects of locked friends stay hidden
  /// until they unlock.
  List<(_Tile, Color?)> _barItems() {
    final g = app.game;
    final main = g.mainFriend;
    if (main == null) return [for (final t in _tiles) (t, null)];
    // The bar is static: the guide's five topics and its dances, always in the same six places.
    // Everything else lives on the left and right of the screen (see _sideRail).
    final guide = Friends.byId(main);
    return [
      for (final s in guide.skills)
        (
          _Tile(skillEmoji(s), skillLabel(s), (a) => skillScreen(s, a)),
          guide.color,
        ),
      // every character has dances of its own
      (_tiles.firstWhere((t) => t.label == 'Dance'), guide.color),
    ];
  }

  void _tapTile(_Tile t) {
    if (t.label == 'Pet Care') {
      showCareSheet(context, app);
    } else if (t.label == 'Lucky Spin') {
      showSpinSheet(context, app);
    } else if (t.label == 'Dance') {
      _showMoves();
    } else if (t.screen != null) {
      _open(t.screen!(app));
    } else {
      _goToSleep();
    }
  }

  /// The little red number or "!" on a button that has something waiting.
  int _freshFor(String label) => label == 'Friends'
      ? app.game.newFriends
      : label == 'Pet Care'
      ? app.game.careReady
      : (label == 'Lucky Spin' && app.game.freeSpinReady ? 1 : 0);

  Widget _badge(String label, {double size = 18, double fontSize = 10}) =>
      Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFFF1744),
          border: Border.all(color: Colors.white, width: 1.5),
        ),
        child: Text(
          label == 'Lucky Spin' ? '!' : '${_freshFor(label)}',
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
          ),
        ),
      );

  /// One round button of a side column. [label] names a tile, or is null for a custom button.
  Widget _sideButton(
    String emoji,
    Color color,
    VoidCallback onTap, {
    String? label,
  }) {
    final button = GlossyButton(emoji, onTap, size: 48, color: color);
    if (label == null || _freshFor(label) == 0) return button;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        Positioned(right: -2, top: -2, child: _badge(label)),
      ],
    );
  }

  /// The 🤪 button: tap it and the guide copies your face; tap again to stop. Green with a tick
  /// while it is on.
  /// What Mimo looks like when he copies your face, or null when there is nothing to copy.
  Mood? _faceMood(Expression face) {
    if (!mirrorOn || app.game.sleeping) return null;
    return switch (face.mood) {
      ExprMood.happy => Mood.happy,
      ExprMood.sad => Mood.sad,
      ExprMood.angry => Mood.angry,
      ExprMood.sleepy => Mood.yawn,
      ExprMood.surprised => Mood.surprised,
      _ => null,
    };
  }

  Widget _mirrorButton() => Stack(
    clipBehavior: Clip.none,
    children: [
      GlossyButton(
        '🤪',
        _toggleMirror,
        size: 48,
        color: mirrorOn ? const Color(0xFF43A047) : const Color(0xFFFF7AC8),
      ),
      if (mirrorOn)
        Positioned(
          right: -2,
          top: -2,
          child: Container(
            key: const ValueKey('mirror-on'),
            width: 18,
            height: 18,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF2E7D32),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: const Text(
              '✓',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
    ],
  );

  /// The 🎤 button: tap it and the guide repeats what you say; tap again to stop. Green with a
  /// tick while it is on.
  Widget _micButton() => Stack(
    clipBehavior: Clip.none,
    children: [
      GlossyButton(
        '🎤',
        _toggleMic,
        size: 48,
        color: micOn ? const Color(0xFF43A047) : const Color(0xFF29B6F6),
      ),
      if (micOn)
        Positioned(
          right: -2,
          top: -2,
          child: Container(
            key: const ValueKey('mic-on'),
            width: 18,
            height: 18,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF2E7D32),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: const Text(
              '✓',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
    ],
  );

  Widget _tileSide(String label, Color color) {
    final t = _tiles.firstWhere((t) => t.label == label);
    return _sideButton(t.emoji, color, () => _tapTile(t), label: label);
  }

  /// A column of round buttons down one side of the screen.
  Widget _sideRail(List<Widget> buttons, {required bool left}) => Positioned(
    left: left ? 8 : null,
    right: left ? null : 8,
    top: 100,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < buttons.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          buttons[i],
        ],
      ],
    ),
  );

  /// A row of big candy buttons, one for every activity.
  Widget _bottomBar() {
    final items = _barItems();
    return Container(
      height: 108,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00000000), Color(0x59000000)],
        ),
      ),
      child: app.game.mainFriend != null
          // A guide's six buttons never scroll: they share the width and always sit in the same place.
          ? Padding(
              padding: const EdgeInsets.fromLTRB(6, 14, 6, 4),
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _barButton(items[i], i),
                        ),
                      ),
                    ),
                ],
              ),
            )
          : ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) => _barButton(items[i], i),
            ),
    );
  }

  Widget _barButton((_Tile, Color?) item, int i) {
    final t = item.$1;
    final button = GlossyButton(
      t.emoji,
      () => _tapTile(t),
      label: t.label,
      color: item.$2 ?? _tileColors[i % _tileColors.length],
    );
    final fresh = _freshFor(t.label);
    if (fresh == 0) return button;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        Positioned(
          right: -2,
          top: -4,
          child: Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFFF1744),
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Text(
              t.label == 'Lucky Spin' ? '!' : '$fresh',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _sheet(String title, Widget Function(BuildContext) body) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: kInk,
                ),
              ),
              const SizedBox(height: 10),
              body(ctx),
            ],
          ),
        ),
      ),
    );
  }

  /// A guide's own dances: backflips, side flips, a dab and more. Every character has six of its
  /// own and none of them is shared.
  void _showDances(Friend guide) {
    final dances = Dances.of(guide.id);
    _sheet("💃 ${guide.name}'s dances", (ctx) {
      void go(Dance d) {
        Navigator.of(ctx).pop();
        duo.perform(d);
        app.voice.sayStyled(
          'Watch me do the ${d.name}!',
          VoiceStyles.resolve(app.game.voicesFor(guide.id)),
        );
        app.game.touch(joyAdd: 3);
      }

      return Column(
        children: [
          for (final d in dances)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: Colors.white,
                elevation: 2,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => go(d),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: guide.color.withValues(alpha: 0.25),
                          ),
                          child: Text(
                            d.emoji,
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                d.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: kInk,
                                ),
                              ),
                              Text(
                                d.about,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF6D4C41),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.play_circle_fill,
                          color: guide.color,
                          size: 32,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          BigButton(
            '🎲 Surprise me',
            () => go(Dances.pick(guide.id)),
            color: guide.color,
          ),
        ],
      );
    });
  }

  /// The guide's dances, or the general moves before a guide has been chosen.
  void _showMoves() {
    if (app.game.sleeping) return;
    final id = app.game.mainFriend;
    if (id != null) {
      _showDances(Friends.byId(id));
      return;
    }
    _sheet('💃 Dance moves', (ctx) {
      void go(Move m) {
        Navigator.of(ctx).pop();
        duo.perform(m);
      }

      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final m in Moves.all)
            MChip('${m.emoji} ${m.name}', onTap: () => go(m)),
          MChip(
            '🎲 Surprise me',
            bg: kMint,
            onTap: () {
              Navigator.of(ctx).pop();
              duo.perform(Moves.pick());
              _dance();
            },
          ),
        ],
      );
    });
  }

  /// Jokes, songs and riddles.
  void _showFun() {
    if (app.game.sleeping) return;
    _sheet('🎉 Let us have fun', (ctx) {
      Widget item(String text, Color c, VoidCallback run) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: SizedBox(
          width: double.infinity,
          child: BigButton(text, () {
            Navigator.of(ctx).pop();
            run();
          }, color: c),
        ),
      );
      return Column(
        children: [
          item('😂 Tell me a joke', kOrange, _tellJoke),
          item('🎵 Sing a song', const Color(0xFFAB5CF0), _sing),
          item('🧩 Riddle time', kTeal, _tellRiddle),
        ],
      );
    });
  }
}

/// While face copying is on: a little live picture of the front camera and what it sees, so you
/// can tell it is working (and where to put your face).
class _MirrorBadge extends StatelessWidget {
  final AmbientSense sense;
  const _MirrorBadge(this.sense);

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ValueListenableBuilder<Expression>(
        valueListenable: sense.expression,
        builder: (context, e, _) {
          final cal = sense.calibration;
          final text = !sense.running
              ? '📷 Starting...'
              : !e.face
              ? '🙈 Show me your face'
              : switch (e.mood) {
                  ExprMood.happy => '😊 Happy',
                  ExprMood.sad => '😢 Sad',
                  ExprMood.angry => '😠 Grumpy',
                  ExprMood.sleepy => '😴 Sleepy',
                  ExprMood.surprised => '😮 Surprised',
                  _ =>
                    cal < 1
                        ? '👀 Learning your face ${(cal * 100).round()}%'
                        : '🙂 Calm',
                };
          final preview = sense.preview();
          return Container(
            key: const ValueKey('mirror-badge'),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xCC000000),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (preview != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 66,
                      height: 88,
                      child: FittedBox(
                        fit: BoxFit.cover,
                        clipBehavior: Clip.hardEdge,
                        child: SizedBox(width: 66, height: 88, child: preview),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 3, 4, 1),
                  child: Text(
                    text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
