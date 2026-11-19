import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'camera_source.dart';
import 'expression.dart';
import 'friends.dart';
import 'funny_echo.dart';
import 'home.dart' show learningTilesFor;
import 'hud.dart';
import 'room.dart';
import 'toon.dart';
import 'voices.dart';
import 'widgets.dart';

/// Mirror mode: the two friends on stage copy your face through the front camera (smile and they
/// smile and cheer, look sad and they droop and cry, close your eyes and they doze off), and they
/// repeat whatever you say in a different funny voice every time.
class MirrorScreen extends StatefulWidget {
  final AppCtx app;

  /// Replaceable so tests do not need a real camera.
  final ExpressionSource Function()? sourceFactory;

  /// True when this is the app's home screen: the camera starts by itself, there is no back
  /// button, and one character stands in the middle copying every face you make.
  final bool home;
  const MirrorScreen(
    this.app, {
    super.key,
    this.sourceFactory,
    this.home = false,
  });
  @override
  State<MirrorScreen> createState() => _MirrorScreenState();
}

class _MirrorScreenState extends State<MirrorScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  AppCtx get app => widget.app;
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();
  final ValueNotifier<Expression> _expr = ValueNotifier(Expression.none);
  final FunnyEcho _echo = FunnyEcho();
  final Random _rnd = Random();

  ExpressionSource? _source;
  StreamSubscription<Expression>? _sub;
  bool _starting = false;
  String? _problem;

  // what the friends say
  int _speaker = 0;
  String _heard = '';
  String _voiceName = '';
  bool _chat = false; // keep listening and repeating
  int _lastReactMs = 0;
  ExprMood _lastMood = ExprMood.noFace;

  bool get _cameraOn => _source != null && _problem == null && !_starting;
  List<Friend> get _team => widget.home
      ? [Friends.byId(app.game.mainFriend ?? app.game.team.first)]
      : [for (final id in app.game.team) Friends.byId(id)];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.home)
      WidgetsBinding.instance.addPostFrameCallback((_) => _startCamera());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _chat = false;
    _sub?.cancel();
    _source?.stop();
    app.ear.stop();
    app.voice.stop();
    _clock.dispose();
    _expr.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // the camera must never keep running in the background
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _stopCamera();
    } else if (state == AppLifecycleState.resumed &&
        widget.home &&
        _source == null &&
        !_starting) {
      _startCamera();
    }
  }

  // ------------------------------------------------------------------ camera

  Future<void> _askAndStart() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('📷 Use the camera?'),
        content: const Text(
          'Mirror mode uses the front camera so your friends can copy your smile and your sad face.\n\n'
          'Pictures are never saved or sent anywhere. Please ask a grown-up first.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("I'm a grown-up: allow"),
          ),
        ],
      ),
    );
    if (ok == true && mounted) _startCamera();
  }

  Future<void> _startCamera() async {
    if (!mounted || _starting || _source != null) return;
    setState(() {
      _starting = true;
      _problem = null;
    });
    final source = (widget.sourceFactory ?? CameraExpressionSource.new)();
    final problem = await source.start();
    if (!mounted) {
      await source.stop();
      return;
    }
    if (problem != null) {
      setState(() {
        _starting = false;
        _problem = problem;
      });
      return;
    }
    _source = source;
    _sub = source.expressions.listen(_onExpression);
    setState(() => _starting = false);
  }

  Future<void> _stopCamera() async {
    // Update the screen first so the button reacts at once, then shut the camera down.
    final sub = _sub, source = _source;
    _sub = null;
    _source = null;
    _expr.value = Expression.none;
    _lastMood = ExprMood.noFace;
    if (mounted) setState(() {});
    unawaited(sub?.cancel());
    await source?.stop();
  }

  void _onExpression(Expression e) {
    _expr.value = e;
    final mood = e.mood;
    if (mood == _lastMood) return;
    _lastMood = mood;
    _reactToMood(mood);
  }

  /// A friend comments when your face changes, but not too often and never over someone talking.
  void _reactToMood(ExprMood mood) {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastReactMs < 5000 || app.voice.speaking) return;
    final line = switch (mood) {
      ExprMood.happy => const [
        'Yay! I love your smile!',
        'Hehe, you look so happy!',
        'That is a great smile!',
      ],
      ExprMood.sad => const [
        'Oh no, are you sad? Here comes a big hug.',
        'Aww, do not cry. We are here.',
      ],
      ExprMood.sleepy => const [
        'Are you sleepy? Yaaawn.',
        'Shh, someone is dozing off.',
      ],
      ExprMood.surprised => const [
        'Whoa! What happened?',
        'Ooh, you look surprised!',
      ],
      _ => null,
    };
    if (line == null) return;
    _lastReactMs = now;
    _speaker = _rnd.nextInt(_team.length);
    final f = _team[_speaker];
    app.voice.sayStyled(
      line[_rnd.nextInt(line.length)],
      VoiceStyles.resolve(app.game.voicesFor(f.id)),
    );
  }

  // -------------------------------------------------------------------- echo

  /// Listen, repeat in a funny voice, and listen again while "chat" is on.
  void _toggleChat() {
    if (_chat) {
      setState(() => _chat = false);
      app.ear.stop();
      return;
    }
    setState(() => _chat = true);
    _listen();
  }

  void _listen() {
    if (!_chat || !mounted) return;
    app.ear.start('en_US', _onHeard).then((_) {
      // If nothing was recognised (or an error happened) try again in a moment.
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (_chat && mounted && !app.ear.listening && !app.voice.speaking)
          _listen();
      });
    });
  }

  Future<void> _onHeard(String text) async {
    if (!mounted) return;
    app.game.echoUsed();
    _speaker = (_speaker + 1) % _team.length;
    setState(() => _heard = text);
    await _echo.say(
      app.voice,
      text,
      alive: () => mounted && _chat,
      onPick: (v) {
        if (mounted) setState(() => _voiceName = '${v.emoji} ${v.name}');
      },
    );
    if (_chat && mounted) _listen();
  }

  // ------------------------------------------------------------------ drawing

  ToonState _stateOf(int who) {
    final friend = _team[who];
    final now = DateTime.now().millisecondsSinceEpoch;
    final e = _expr.value;
    final talking = app.voice.speaking && _speaker == who;
    final s = ToonIdle.of(friend.toon, now + who * 1700, talking: talking);
    s.smile = e.smile;
    s.sad = e.sad;
    s.blink = max(
      s.blink,
      e.eyesClosed * 0.95,
    ); // they blink and doze when you do
    s.talk = max(
      s.talk,
      max(e.mouthOpen * 0.9, e.smile * 0.4),
    ); // open mouth, happy laugh
    s.head += e.tilt * 0.8; // tilt your head, they tilt theirs
    if (e.smile > 0.3) {
      // a happy bounce with arms cheering
      s.bob -= e.smile * 10 * sin(now / 140).abs();
      final cheer = e.smile * 45 * (0.6 + 0.4 * sin(now / 180));
      s.armL += cheer;
      s.armR -= cheer;
      s.head += sin(now / 260) * 4 * e.smile;
    }
    if (e.sad > 0.3) {
      // head hangs, shoulders drop and the body trembles a little
      s.head += 7 * e.sad;
      s.bob += 10 * e.sad;
      s.lean += sin(now / 70) * 1.2 * e.sad;
      s.look = 0;
    }
    if (e.eyesClosed > 0.7) s.head += 5;
    return s;
  }

  /// What the camera sees, in a few words, for the little chip at the top.
  String _moodShort(Expression e) {
    if (!_cameraOn) return '';
    if (_source!.calibration < 1) return '🧘 Learning…';
    return switch (e.mood) {
      ExprMood.noFace => '🔍 No face',
      ExprMood.neutral => '😐 Calm',
      ExprMood.happy => '😄 Happy!',
      ExprMood.sad => '😢 Sad',
      ExprMood.angry => '😠 Angry',
      ExprMood.sleepy => '😴 Sleepy',
      ExprMood.surprised => '😮 Wow!',
    };
  }

  /// The same, with a hint about what to try, for the bottom panel.
  String _moodText(Expression e) {
    if (!_cameraOn) return '';
    if (_source!.calibration < 1) return '🧘 Learning your face… keep it calm';
    return switch (e.mood) {
      ExprMood.noFace => '🔍 Show me your face',
      ExprMood.neutral => '😐 Calm face. Try a big smile!',
      ExprMood.happy => '😄 Happy!',
      ExprMood.sad => '😢 Sad face',
      ExprMood.angry => '😠 Angry face',
      ExprMood.sleepy => '😴 Sleepy',
      ExprMood.surprised => '😮 Wow!',
    };
  }

  @override
  Widget build(BuildContext context) {
    final team = _team;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: RoomBackdrop(floorY: 0.58, rugY: 0.82)),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
                  child: Row(
                    children: [
                      if (!widget.home) ...[
                        GlossyButton(
                          '←',
                          () => Navigator.of(context).maybePop(),
                          size: 44,
                          color: const Color(0xFF8E52E8),
                        ),
                        const SizedBox(width: 10),
                      ],
                      const Expanded(
                        child: Text(
                          '📷 Mirror mode',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            shadows: [
                              Shadow(color: Color(0xCC000000), blurRadius: 4),
                            ],
                          ),
                        ),
                      ),
                      ValueListenableBuilder(
                        valueListenable: _expr,
                        builder: (_, e, _) => _cameraOn
                            ? MChip(_moodShort(e), bg: const Color(0xFFFFF59D))
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final w = c.maxWidth, h = c.maxHeight;
                      final solo = team.length == 1;
                      final side = solo
                          ? min(h * 0.98, w * 0.96)
                          : min(h * 0.95, w * 0.66);
                      final lefts = solo
                          ? [w / 2 - side / 2]
                          : [w * 0.29 - side / 2, w * 0.71 - side / 2];
                      return Stack(
                        children: [
                          for (var i = 0; i < team.length; i++)
                            Positioned(
                              left: lefts[i],
                              bottom: h * 0.01,
                              width: side,
                              height: side,
                              child: ToonCharacter(
                                toon: team[i].toon,
                                size: side,
                                clock: _clock,
                                stateOf: () => _stateOf(i),
                              ),
                            ),
                          Positioned.fill(
                            child: IgnorePointer(
                              child: _Floaters(_clock, _expr, w, h, side),
                            ),
                          ),
                          if (_heard.isNotEmpty)
                            Positioned(
                              top: 4,
                              left: 24,
                              right: 24,
                              child: SpeechCloud(
                                _voiceName.isEmpty
                                    ? '“$_heard”'
                                    : '“$_heard”\n$_voiceName',
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                if (widget.home) _learningBar(team.first),
                _controls(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Only this character's learning subjects (for the owl: math, counting and clock).
  Widget _learningBar(Friend f) {
    final tiles = learningTilesFor(f);
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
        itemCount: tiles.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final t = tiles[i];
          return GlossyButton(
            t.emoji,
            () async {
              await _stopCamera(); // the camera rests while a lesson is open
              if (!mounted) return;
              await Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => t.screen(app)));
              if (mounted && widget.home) _startCamera();
            },
            label: t.label,
            color: t.color,
          );
        },
      ),
    );
  }

  Widget _controls() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00000000), Color(0x99000000)],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // the live camera, as a small round window
          if (_cameraOn && _source!.preview() != null)
            Container(
              width: 74,
              height: 74,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: ClipOval(child: _source!.preview()),
            ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_starting)
                  const Text(
                    'Starting the camera…',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else if (_problem != null)
                  Text(
                    _problem!,
                    style: const TextStyle(
                      color: Color(0xFFFFCDD2),
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else if (!_cameraOn)
                  const Text(
                    'Turn on the camera and your friends will copy your smile!',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else
                  ValueListenableBuilder(
                    valueListenable: _expr,
                    builder: (_, e, _) => Text(
                      _moodText(e),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  _chat
                      ? 'Say something! They will repeat it in a silly voice.'
                      : 'Tap the microphone and say a word.',
                  style: const TextStyle(
                    color: Color(0xFFE1BEE7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GlossyButton(
            _cameraOn ? '📷' : '🎥',
            _cameraOn
                ? _stopCamera
                : (_starting
                      ? () {}
                      : (widget.home ? _startCamera : _askAndStart)),
            size: 54,
            color: const Color(0xFF26C6DA),
            active: _cameraOn,
          ),
          const SizedBox(width: 10),
          GlossyButton(
            '🎙️',
            _toggleChat,
            size: 54,
            color: const Color(0xFF42A5F5),
            active: _chat,
          ),
        ],
      ),
    );
  }
}

/// Hearts and sparkles when you smile, and little z's when you doze off.
class _Floaters extends StatelessWidget {
  final Listenable clock;
  final ValueNotifier<Expression> expr;
  final double w, h, side;
  const _Floaters(this.clock, this.expr, this.w, this.h, this.side);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: clock,
      builder: (_, _) {
        final e = expr.value;
        final happy = e.smile > 0.55;
        final sleepy = e.eyesClosed > 0.75 && !happy;
        if (!happy && !sleepy) return const SizedBox.shrink();
        final t = DateTime.now().millisecondsSinceEpoch / 1000.0;
        const happyEmoji = ['❤️', '✨', '💖', '⭐', '✨', '💗'];
        return Stack(
          children: [
            for (var i = 0; i < 6; i++)
              () {
                final phase = (t * 0.7 + i / 6) % 1.0;
                final x =
                    w * (0.12 + 0.76 * ((i * 0.37) % 1.0)) +
                    sin(phase * 6 + i) * 10;
                final y = h * 0.55 - phase * h * 0.5;
                return Positioned(
                  left: x,
                  top: y,
                  child: Opacity(
                    opacity: (1 - phase).clamp(0.0, 1.0),
                    child: Text(
                      sleepy ? '💤' : happyEmoji[i],
                      style: TextStyle(fontSize: side * 0.1),
                    ),
                  ),
                );
              }(),
          ],
        );
      },
    );
  }
}
