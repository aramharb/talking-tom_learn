import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ambient.dart' show mirrorInto;
import 'expression.dart';

import 'friend_screens.dart';
import 'friends.dart';
import 'toon.dart';
import 'voices.dart';
import 'widgets.dart';

// ===================================================================================
// Two friends on stage (any two you have unlocked) that dance together.
// ===================================================================================

/// Where the two characters stand, as fractions of the stage width.
const _centers = [0.29, 0.71];

/// A body pose. Arm angles are in degrees measured from "hanging down", growing outward and then up:
/// 0 = down, 90 = straight out to the side, 180 = straight up. [lE]/[rE] bend the forearm further.
/// [bob] moves the upper body down (positive) or up (negative); [dx] slides the whole character.
///
/// Three full-body turns, in degrees, make flips possible:
///  * [flip]: rolling sideways in the picture, like a cartwheel or a barrel roll
///  * [tumble]: end over end, like a front or back flip
///  * [spin]: turning on the spot, like a pirouette
/// A move that turns all the way round ends on a multiple of 360 (see [Move]).
class Pose {
  final double lA,
      lE,
      rA,
      rE,
      lean,
      head,
      bob,
      legL,
      legR,
      spread,
      dx,
      flip,
      tumble,
      spin;
  const Pose({
    this.lA = 8,
    this.lE = 8,
    this.rA = 8,
    this.rE = 8,
    this.lean = 0,
    this.head = 0,
    this.bob = 0,
    this.legL = 0,
    this.legR = 0,
    this.spread = 0,
    this.dx = 0,
    this.flip = 0,
    this.tumble = 0,
    this.spin = 0,
  });

  /// The same pose seen in a mirror (left and right swapped).
  Pose mirrored() => Pose(
    lA: rA,
    lE: rE,
    rA: lA,
    rE: lE,
    lean: -lean,
    head: -head,
    bob: bob,
    legL: legR,
    legR: legL,
    spread: spread,
    dx: -dx,
    flip: -flip,
    tumble: tumble,
    spin: -spin,
  );

  /// The same pose with different full-body turns.
  Pose withTurns(double flip, double tumble, double spin) => Pose(
    lA: lA,
    lE: lE,
    rA: rA,
    rE: rE,
    lean: lean,
    head: head,
    bob: bob,
    legL: legL,
    legR: legR,
    spread: spread,
    dx: dx,
    flip: flip,
    tumble: tumble,
    spin: spin,
  );

  /// The same pose with different legs.
  Pose withLegs(double legL, double legR) => Pose(
    lA: lA,
    lE: lE,
    rA: rA,
    rE: rE,
    lean: lean,
    head: head,
    bob: bob,
    legL: legL,
    legR: legR,
    spread: spread,
    dx: dx,
    flip: flip,
    tumble: tumble,
    spin: spin,
  );

  /// A smooth curve through four poses (Catmull-Rom), at [t] between [p1] and [p2]. Unlike a plain
  /// blend it keeps moving through each key instead of stopping on it, which looks like real
  /// dancing. Turns are left at 0: callers set them separately.
  static Pose spline(Pose p0, Pose p1, Pose p2, Pose p3, double t) {
    final t2 = t * t, t3 = t2 * t;
    double c(double a, double b, double cc, double d) =>
        0.5 *
        (2 * b +
            (-a + cc) * t +
            (2 * a - 5 * b + 4 * cc - d) * t2 +
            (-a + 3 * b - 3 * cc + d) * t3);
    return Pose(
      lA: c(p0.lA, p1.lA, p2.lA, p3.lA),
      lE: c(p0.lE, p1.lE, p2.lE, p3.lE),
      rA: c(p0.rA, p1.rA, p2.rA, p3.rA),
      rE: c(p0.rE, p1.rE, p2.rE, p3.rE),
      lean: c(p0.lean, p1.lean, p2.lean, p3.lean),
      head: c(p0.head, p1.head, p2.head, p3.head),
      bob: c(p0.bob, p1.bob, p2.bob, p3.bob),
      legL: c(p0.legL, p1.legL, p2.legL, p3.legL),
      legR: c(p0.legR, p1.legR, p2.legR, p3.legR),
      spread: c(p0.spread, p1.spread, p2.spread, p3.spread),
      dx: c(p0.dx, p1.dx, p2.dx, p3.dx),
    );
  }

  /// This pose, but with the head and forearms taken from [lag], a moment behind: loose parts
  /// follow the body instead of moving in lock step with it. [bobAdd] and [headAdd] add a groove.
  Pose following(Pose lag, {double bobAdd = 0, double headAdd = 0}) => Pose(
    lA: lA,
    lE: lag.lE,
    rA: rA,
    rE: lag.rE,
    lean: lean,
    head: lag.head + headAdd,
    bob: bob + bobAdd,
    legL: legL,
    legR: legR,
    spread: spread,
    dx: dx,
    flip: flip,
    tumble: tumble,
    spin: spin,
  );

  static Pose lerp(Pose a, Pose b, double t) {
    double l(double x, double y) => x + (y - x) * t;
    return Pose(
      lA: l(a.lA, b.lA),
      lE: l(a.lE, b.lE),
      rA: l(a.rA, b.rA),
      rE: l(a.rE, b.rE),
      lean: l(a.lean, b.lean),
      head: l(a.head, b.head),
      bob: l(a.bob, b.bob),
      legL: l(a.legL, b.legL),
      legR: l(a.legR, b.legR),
      spread: l(a.spread, b.spread),
      dx: l(a.dx, b.dx),
      flip: l(a.flip, b.flip),
      tumble: l(a.tumble, b.tumble),
      spin: l(a.spin, b.spin),
    );
  }
}

/// A dance move: [keys] are played one per [beat] milliseconds, [loops] times.
class Move {
  final String id, name, emoji;
  final int beat, loops;
  final List<Pose> keys;

  /// The second character does the mirror image of the move.
  final bool mirrorSecond;
  final List<String> fx;
  const Move(
    this.id,
    this.name,
    this.emoji,
    this.beat,
    this.loops,
    this.keys, {
    this.mirrorSecond = true,
    this.fx = const [],
  });
  int get totalMs => beat * keys.length * loops;
}

class Moves {
  static const idle = Pose();

  // ---- reactions to touch (see SoloStage); they are not part of [all] ----

  /// Swipe up: crouch, spring into the air with the arms up and the knees tucked, land.
  static const jump = Move('jump', 'Jump', '🦘', 170, 1, [
    Pose(bob: 7, lA: 30, rA: 30),
    Pose(bob: -30, lA: 170, rA: 170, legL: 9, legR: 9),
    Pose(bob: -34, lA: 178, rA: 178, legL: 10, legR: 10),
    Pose(bob: 6, lA: 40, rA: 40),
    Pose(),
  ], mirrorSecond: false);

  /// Swipe down: stumble, fall over and lie sprawled on the ground with the arms flung out, then
  /// get up again.
  static const flop = Move('flop', 'Flop', '🥴', 200, 1, [
    Pose(lean: -8, lA: 60, rA: 60),
    Pose(lean: 40, bob: 4, lA: 120, rA: 120),
    Pose(lean: 82, bob: 8, lA: 110, rA: 150, spread: 10, head: 18),
    Pose(lean: 82, bob: 8, lA: 100, rA: 160, spread: 12, head: 22),
    Pose(lean: 82, bob: 8, lA: 100, rA: 160, spread: 12, head: 22),
    Pose(lean: 40, bob: 4, lA: 60, rA: 60),
    Pose(),
  ], mirrorSecond: false);

  /// A tap on the face: the head snaps sideways, one way and then the other, as if slapped.
  static const slap = Move('slap', 'Oops', '💫', 110, 1, [
    Pose(head: 38, lean: 7, bob: 1),
    Pose(head: -22, lean: -3),
    Pose(head: 14, lean: 2),
    Pose(head: -6, lA: 20, rA: 20, bob: 1),
    Pose(lA: 20, rA: 20),
    Pose(),
  ], mirrorSecond: false);

  static const _dabL = Pose(
    lA: 112,
    lE: 118,
    rA: 152,
    rE: 0,
    head: -16,
    lean: -5,
    bob: 1,
  );
  static final _dabR = _dabL.mirrored();
  static const _flossA = Pose(lA: 250, lE: 0, rA: 80, rE: 0, lean: -7, bob: 1);
  static final _flossB = _flossA.mirrored();
  static const _griddy = Pose(
    lA: 105,
    lE: 12,
    rA: 105,
    rE: 12,
    bob: 7,
    legR: 6,
    spread: 8,
    lean: -4,
  );
  static final _griddyM = _griddy.mirrored();
  static const _shuffleA = Pose(
    lA: 40,
    lE: 95,
    rA: 20,
    rE: 40,
    legL: 7,
    lean: 3,
    bob: 1,
  );
  static final _shuffleB = _shuffleA.mirrored();
  static const _pointA = Pose(
    rA: 142,
    rE: 0,
    lA: 52,
    lE: -85,
    lean: 7,
    head: 8,
  );
  static final _pointB = _pointA.mirrored();
  static const _renegA = Pose(
    rA: 165,
    rE: 25,
    lA: 70,
    lE: 100,
    lean: 4,
    bob: 2,
    head: 5,
  );
  static final _renegB = _renegA.mirrored();

  static final all = <Move>[
    Move(
      'dab',
      'Dab',
      '😎',
      300,
      2,
      [idle, _dabL, _dabL, idle, _dabR, _dabR],
      fx: ['😎', '🔥'],
    ),
    Move(
      'floss',
      'Floss',
      '🪥',
      250,
      3,
      [_flossA, _flossB, _flossA, _flossB],
      fx: ['✨', '🎵'],
    ),
    Move(
      'wave',
      'Hello',
      '👋',
      230,
      4,
      const [Pose(rA: 150, rE: 28, head: 6), Pose(rA: 150, rE: -28, head: 6)],
      mirrorSecond: false,
      fx: ['👋', '😄'],
    ),
    Move(
      'heart',
      'Heart hands',
      '🫶',
      450,
      3,
      const [
        Pose(lA: 150, lE: 78, rA: 150, rE: 78, head: 5),
        Pose(lA: 150, lE: 78, rA: 150, rE: 78, head: -5, bob: 2),
      ],
      mirrorSecond: false,
      fx: ['❤️', '💖'],
    ),
    Move(
      'griddy',
      'Griddy',
      '🕺',
      210,
      5,
      [_griddy, _griddyM],
      fx: ['🔥', '⭐'],
    ),
    Move(
      'shuffle',
      'Shuffle',
      '👟',
      190,
      8,
      [_shuffleA, _shuffleB],
      fx: ['🎶'],
    ),
    Move(
      'saysoo',
      'Say So',
      '👉',
      380,
      4,
      [_pointA, _pointB],
      fx: ['💃', '🎤'],
    ),
    Move(
      'peace',
      'Peace',
      '✌️',
      480,
      3,
      const [
        Pose(rA: 150, rE: 70, head: -14, lean: -4),
        Pose(rA: 150, rE: 70, head: -9, lean: -2, bob: 1.5),
      ],
      fx: ['✌️', '📸'],
    ),
    Move(
      'hands',
      'Hands up',
      '🙌',
      240,
      6,
      const [
        Pose(lA: 168, rA: 168, lE: 0, rE: 0, bob: -3),
        Pose(lA: 168, rA: 168, lE: 0, rE: 0, bob: 4, spread: 4),
      ],
      mirrorSecond: false,
      fx: ['🎉', '🔥'],
    ),
    Move(
      'moon',
      'Moonwalk',
      '🌙',
      260,
      2,
      const [
        Pose(lA: 40, lE: 30, rA: 25, rE: 40, legL: 7, dx: 0, lean: -3),
        Pose(lA: 25, lE: 40, rA: 40, rE: 30, legR: 7, dx: -6, lean: -3),
        Pose(lA: 40, lE: 30, rA: 25, rE: 40, legL: 7, dx: -12, lean: -3),
        Pose(lA: 25, lE: 40, rA: 40, rE: 30, legR: 7, dx: -6, lean: -3),
        Pose(lA: 40, lE: 30, rA: 25, rE: 40, legL: 7, dx: 0, lean: -3),
        Pose(lA: 25, lE: 40, rA: 40, rE: 30, legR: 7, dx: 6, lean: -3),
        Pose(lA: 40, lE: 30, rA: 25, rE: 40, legL: 7, dx: 12, lean: -3),
        Pose(lA: 25, lE: 40, rA: 40, rE: 30, legR: 7, dx: 6, lean: -3),
      ],
      fx: ['🌙', '✨'],
    ),
    Move(
      'reneg',
      'Renegade',
      '🔥',
      230,
      6,
      [_renegA, _renegB],
      fx: ['🔥', '✨'],
    ),
  ];

  static final _rnd = Random();
  static Move pick() => all[_rnd.nextInt(all.length)];
}

/// Tells the stage which move to play and which character just got poked.
class DuoController extends ChangeNotifier {
  Move? move;
  int startMs = 0;
  int reactWho = -1, reactMs = 0;
  Timer? _end;

  static int now() => DateTime.now().millisecondsSinceEpoch;

  void perform(Move m) {
    move = m;
    startMs = now();
    _end?.cancel();
    _end = Timer(Duration(milliseconds: m.totalMs + 400), () {
      move = null;
      notifyListeners();
    });
    notifyListeners();
  }

  void react(int who) {
    reactWho = who;
    reactMs = now();
  }

  /// How soon after one touch gesture (jump, flop, slap) the next one is accepted. Without it,
  /// poking the character over and over would restart the animation every frame.
  static const gestureCooldownMs = 700;
  int _lastGestureMs = -gestureCooldownMs;
  int _angryFrom = 0, _angryUntil = 0;

  /// Plays a touch gesture, cutting short whatever dance or move was playing (the character then
  /// goes back to standing still when it is over). Ignored, returning false, during the cool-down
  /// after the previous gesture. [at] is the time in milliseconds (for tests).
  bool gesture(Move m, {bool angry = false, int? at}) {
    final t = at ?? now();
    if (t - _lastGestureMs < gestureCooldownMs) return false;
    _lastGestureMs = t;
    perform(m);
    if (angry) {
      _angryFrom = t;
      _angryUntil = t + 2400;
    }
    return true;
  }

  /// 0..1: how cross the character looks right now. It rises at once and fades away at the end.
  double angerAt(int t) {
    final left = _angryUntil - t;
    if (left <= 0) return 0;
    return min((left / 600).clamp(0.0, 1.0), ((t - _angryFrom) / 120).clamp(0.0, 1.0));
  }

  /// The pose character [who] (0 = left, 1 = right) should strike at time [now]. [spec] says where
  /// that character's arms are in the drawing, which is its resting pose (some already wave).
  Pose poseAt(int who, int now, ToonSpec spec) {
    final p = _poseCore(who, now, spec);
    // A dancer's legs follow what the body does, so every dance has footwork without each move
    // having to spell it out (a move can still add legs of its own):
    //  * sliding sideways is walking: the feet take turns,
    //  * jumping tucks the knees,
    //  * leaning shifts the weight onto one leg and the other lifts a little.
    final before = _poseCore(who, now - 70, spec);
    final speed = ((p.dx - before.dx).abs() / 70 * 1000 / 25).clamp(0.0, 1.0);
    final step = sin(now / 140 + who * 1.7);
    var l = max(0.0, p.legL),
        r = max(0.0, p.legR); // splines can overshoot below 0
    if (speed > 0.04) {
      l += max(0.0, step) * 6.5 * speed;
      r += max(0.0, -step) * 6.5 * speed;
    }
    final air = max(0.0, -p.bob - 2) * 0.2;
    l += air;
    r += air;
    if (p.lean.abs() > 5) {
      final lift = min(p.lean.abs() * 0.18, 4.0);
      if (p.lean > 0) {
        l += lift;
      } else {
        r += lift;
      }
    }
    return p.withLegs(min(l, 12.0), min(r, 12.0));
  }

  Pose _poseCore(int who, int now, ToonSpec spec) {
    final rest = Pose(
      lA: spec.restL,
      rA: spec.restR + (spec.wave ? sin(now / 260) * 9 : 0),
      bob: sin(now / 700 + who) * 0.7,
      head: sin(now / 1300 + who * 2) * 1.5,
    );
    var pose = rest;
    final m = move;
    if (m != null) {
      final elapsed = now - startMs - (who == 1 ? m.beat * 0.5 : 0);
      final total = m.totalMs;
      if (elapsed > 0 && elapsed < total) {
        final pos = elapsed / m.beat;
        final p0 = _sample(m, pos);
        // The head and forearms trail the body by a fraction of a beat, and the body sinks a little
        // on every beat, like a dancer grooving to the music. Not while flipping: a flip is clean.
        final f = pos - pos.floor();
        final turning = _turning(m, pos.floor());
        final groove = turning ? 0.0 : 1.0;
        var p = p0.following(
          _sample(m, pos - 0.2),
          bobAdd: groove * 1.1 * (1 + cos(2 * pi * f)) / 2,
          headAdd: groove * 2.2 * sin(2 * pi * f),
        );
        if (who == 1 && m.mirrorSecond) p = p.mirrored();
        // ease in and out of the move so nobody snaps back to standing
        final edge = min(min(elapsed, total - elapsed) / (m.beat * 1.5), 1.0);
        final k = edge * edge * (3 - 2 * edge);
        // the arms and body fade in and out, but a turn is never blended (that would stop a flip half way)
        pose = Pose.lerp(rest, p, k).withTurns(p.flip, p.tumble, p.spin);
      }
    }
    if (reactWho == who) {
      final f = (now - reactMs) / 650;
      if (f >= 0 && f < 1) {
        final s = sin(pi * f);
        pose = Pose.lerp(
          pose,
          Pose(
            bob: -6,
            head: 7,
            rA: 140,
            rE: 20 * sin(f * pi * 6),
            lA: pose.lA,
            lE: pose.lE,
          ),
          s * 0.8,
        );
      }
    }
    return pose;
  }

  /// Key [j] of a move, wrapping round (the move loops).
  static Pose _key(Move m, int j) =>
      m.keys[((j % m.keys.length) + m.keys.length) % m.keys.length];

  /// Whether the body turns (flips, rolls, twirls) between key [i] and the next.
  static bool _turning(Move m, int i) {
    final a = _key(m, i), b = _key(m, i + 1);
    return a.flip != b.flip || a.tumble != b.tumble || a.spin != b.spin;
  }

  /// The pose [pos] beats into a move: a smooth curve through the keys for the limbs, and an
  /// eased turn for flips (which speeds up and slows down like a real jump).
  static Pose _sample(Move m, double pos) {
    final i = pos.floor();
    final f = pos - i;
    final a = _key(m, i), b = _key(m, i + 1);
    final p = Pose.spline(_key(m, i - 1), a, b, _key(m, i + 2), f);
    // A flip or twirl that ends on a full turn must not unwind when the move loops back to its
    // first pose: 360 degrees looks exactly like 0, so the turn simply holds until the loop starts.
    if (((i % m.keys.length) + m.keys.length) % m.keys.length ==
        m.keys.length - 1) {
      return p.withTurns(a.flip, a.tumble, a.spin);
    }
    final e = f * f * (3 - 2 * f);
    double t(double x, double y) => x + (y - x) * e;
    return p.withTurns(
      t(a.flip, b.flip),
      t(a.tumble, b.tumble),
      t(a.spin, b.spin),
    );
  }

  @override
  void dispose() {
    _end?.cancel();
    super.dispose();
  }
}

/// Turns a dance [Pose] into joint angles for a character drawn as [spec].
ToonState toonStateFor(
  int who,
  Pose po,
  ToonSpec spec,
  int now, {
  required bool talking,
}) {
  final s = ToonState();
  // how far each arm has turned away from where it is in the drawing
  s.armL = ((po.lA - spec.restL) * 0.9 + (po.lE - 8) * 0.15).clamp(
    -125.0,
    178.0,
  );
  s.armR = -((po.rA - spec.restR) * 0.9 + (po.rE - 8) * 0.15).clamp(
    -125.0,
    178.0,
  );
  s.time = now / 1000.0;
  s.lean = po.lean;
  s.head = po.head;
  s.flip = po.flip;
  s.tumble = po.tumble;
  s.spin = po.spin;
  s.legL = po.legL;
  s.legR = po.legR;
  s.spread = po.spread;
  s.bob = (po.bob - (po.legL + po.legR) * 0.35) * 6.25;
  s.dx = po.dx * 6;
  s.look = sin(now / 1800 + who * 2) * 10;
  s.lookY = sin(now / 2300 + who) * 3;
  final t = (now + who * 1700) % 4400;
  s.blink = t < 160 ? sin(pi * t / 160) : 0;
  s.talk = talking ? (sin(now / 85) + 1) / 2 : 0;
  s.sway = sin(now / 420 + who) * 5 + po.lean * 0.6;
  s.breathe = sin(now / 700 + who);
  return s;
}

/// The two friends side by side. Tap one to chat, long press for a dance together.
class DuoStage extends StatefulWidget {
  final AppCtx app;
  final DuoController controller;

  /// Called with a screen to open when a friend's skill is chosen.
  final void Function(Widget screen)? onOpen;

  /// Your face from the camera, when face copying is on: both friends copy it.
  final ValueListenable<Expression>? expression;
  const DuoStage(
    this.app,
    this.controller, {
    super.key,
    this.onOpen,
    this.expression,
  });
  @override
  State<DuoStage> createState() => _DuoStageState();
}

class _DuoStageState extends State<DuoStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();
  final Random _rnd = Random();
  int _speaker = -1;

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  List<Friend> get _team => [
    for (final id in widget.app.game.team) Friends.byId(id),
  ];

  ToonState _stateOf(int who) {
    final now = DuoController.now();
    final spec = ToonSpecs.of(_team[who].toon);
    final s = toonStateFor(
      who,
      widget.controller.poseAt(who, now, spec),
      spec,
      now,
      talking: widget.app.voice.speaking && _speaker == who,
    );
    final face = widget.expression?.value;
    if (face != null) mirrorInto(s, face, now);
    return s;
  }

  void _tap(TapUpDetails d, double width) {
    final who = d.localPosition.dx < width / 2 ? 0 : 1;
    HapticFeedback.selectionClick();
    widget.controller.react(who);
    _speaker = who;
    final lines = _team[who].lines;
    // Two lines back to back, so the voice mix is easy to hear.
    final a = lines[_rnd.nextInt(lines.length)];
    var b = lines[_rnd.nextInt(lines.length)];
    if (b == a) b = lines[(lines.indexOf(a) + 1) % lines.length];
    _sayAs(who, '$a $b');
  }

  void _sayAs(int who, String text) => widget.app.voice.sayStyled(
    text,
    VoiceStyles.resolve(widget.app.game.voicesFor(_team[who].id)),
  );

  void _both() {
    HapticFeedback.mediumImpact();
    final m = Moves.pick();
    widget.controller.perform(m);
    _speaker = 0;
    _sayAs(0, "Let's do the ${m.name}, ${_team[1].name}!");
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth, h = c.maxHeight;
        // big characters, standing close together. Each drawing has about 8% empty margin,
        // so the two squares can overlap and the characters still do not hide each other.
        final side = min(h * 0.97, w * 0.66);
        final bottom = h * 0.012;
        final lefts = [w * _centers[0] - side / 2, w * _centers[1] - side / 2];
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _tap(d, w),
          onLongPress: _both,
          child: Stack(
            children: [
              Positioned(
                left: lefts[0],
                bottom: bottom,
                width: side,
                height: side,
                child: ToonCharacter(
                  toon: _team[0].toon,
                  size: side,
                  clock: _clock,
                  stateOf: () => _stateOf(0),
                ),
              ),
              Positioned(
                left: lefts[1],
                bottom: bottom,
                width: side,
                height: side,
                child: ToonCharacter(
                  toon: _team[1].toon,
                  size: side,
                  clock: _clock,
                  stateOf: () => _stateOf(1),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _FxPainter(
                      _clock,
                      widget.controller,
                      w,
                      h,
                      side,
                      bottom,
                    ),
                  ),
                ),
              ),
              // Voice badge on each friend near top corner
              for (final who in [0, 1])
                Positioned(
                  left: lefts[who] + side * (who == 0 ? 0.06 : 0.8),
                  top: h - bottom - side * 0.9,
                  child: _VoiceBadge(
                    _team[who].name,
                    widget.app.game.voicesFor(_team[who].id).length,
                    () => showVoiceSheet(
                      context,
                      widget.app,
                      _team[who],
                      onSpeak: () => _speaker = who,
                    ),
                  ),
                ),
              // Ability icons directly below each character based on their abilities (Math, Science, Stories, etc.)
              for (final who in [0, 1])
                Positioned(
                  left: max(0.0, lefts[who] - side * 0.05),
                  width: side * 1.1,
                  bottom: bottom + 4,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        for (final s in _team[who].skills)
                          CharacterSkillChip(
                            skill: s,
                            characterName: _team[who].name,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              _speaker = who;
                              _sayAs(
                                who,
                                "Let's do some ${skillLabel(s).toLowerCase()} together!",
                              );
                              final screen = skillScreen(s, widget.app);
                              if (widget.onOpen != null) {
                                widget.onOpen!(screen);
                              } else {
                                openScreen(context, widget.app, screen);
                              }
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ListenableBuilder(
                  listenable: widget.controller,
                  builder: (_, _) {
                    final m = widget.controller.move;
                    if (m == null) return const SizedBox.shrink();
                    return Center(
                      child: MChip(
                        '${m.emoji} ${m.name}!',
                        bg: const Color(0xFFFFF59D),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Emoji that float up above both characters while a move is playing.
class _FxPainter extends CustomPainter {
  final DuoController ctl;
  final double w, h, side, bottom;
  _FxPainter(Listenable clock, this.ctl, this.w, this.h, this.side, this.bottom)
    : super(repaint: clock);

  @override
  bool shouldRepaint(_FxPainter old) =>
      old.w != w || old.h != h || old.side != side;

  @override
  void paint(Canvas canvas, Size size) {
    final m = ctl.move;
    if (m == null || m.fx.isEmpty) return;
    final t = (DuoController.now() - ctl.startMs) / 1000.0;
    if (t * 1000 >= m.totalMs) return;
    final top = h - bottom - side;
    for (var who = 0; who < 2; who++) {
      final cx = w * _centers[who];
      for (var i = 0; i < 3; i++) {
        final ph = (t * 0.9 + i / 3 + who * 0.17) % 1.0;
        final tp = TextPainter(
          text: TextSpan(
            text: m.fx[(i + who) % m.fx.length],
            style: TextStyle(fontSize: side * 0.09),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final x =
            cx +
            (i - 1) * side * 0.2 +
            sin(ph * 6 + i) * side * 0.02 -
            tp.width / 2;
        final y = top + side * 0.18 - ph * side * 0.22;
        canvas.saveLayer(
          Offset(x, y) & tp.size,
          Paint()..color = Color.fromRGBO(0, 0, 0, 1 - ph),
        );
        tp.paint(canvas, Offset(x, y));
        canvas.restore();
      }
    }
  }
}

/// Round microphone badge. The number is how many voices the character mixes.
class _VoiceBadge extends StatelessWidget {
  final String name;
  final int voices;
  final VoidCallback onTap;
  const _VoiceBadge(this.name, this.voices, this.onTap);
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: "$name's voices",
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF3B2A7A),
                    width: 2.5,
                  ),
                  gradient: const RadialGradient(
                    center: Alignment(-0.3, -0.5),
                    colors: [Color(0xFFC79BFF), Color(0xFF7B3FD6)],
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x59000000),
                      blurRadius: 5,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: const Text('🎙️', style: TextStyle(fontSize: 17)),
              ),
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  width: 18,
                  height: 18,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFFB300),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Text(
                    '$voices',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF3E2723),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pick which voices a friend may use. With more than one, the voice changes sentence to sentence.
Future<void> showVoiceSheet(
  BuildContext context,
  AppCtx app,
  Friend friend, {
  VoidCallback? onSpeak,
}) {
  final name = friend.name;
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: kCream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => Live(app, (_) {
      final chosen = app.game.voicesFor(friend.id);
      void setVoices(List<String> next) => app.game.setVoices(friend.id, next);

      void toggle(VoiceStyle s) {
        if (!app.game.ownsVoice(s.id)) {
          showDialog(
            context: context,
            builder: (c) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text('🎙️ Unlock ${s.name} Voice?'),
              content: Text('Unlock the ${s.name} voice for ${s.price} coins?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(c),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(c);
                    if (app.game.buyVoice(s)) {
                      onSpeak?.call();
                      app.voice.sayStyled("Hi, this is my ${s.name} voice!", [
                        s,
                      ]);
                    } else {
                      app.voice.say(
                        "You need ${s.price} coins to unlock this voice!",
                      );
                    }
                  },
                  child: Text('Unlock (${s.price}🪙)'),
                ),
              ],
            ),
          );
          return;
        }

        final next = [...chosen];
        if (next.contains(s.id)) {
          if (next.length == 1) return; // always keep at least one voice
          next.remove(s.id);
        } else {
          next.add(s.id);
          onSpeak?.call();
          app.voice.sayStyled("Hi, this is my ${s.name} voice!", [s]);
        }
        setVoices(next);
      }

      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "🎙️ $name's voices",
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: kInk,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                chosen.length > 1
                    ? '$name switches between ${chosen.length} voices while talking.'
                    : 'Pick more than one and $name will mix them up.',
                style: const TextStyle(fontSize: 13, color: kInk),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final s in VoiceStyles.all)
                    FilterChip(
                      label: Text(
                        app.game.ownsVoice(s.id)
                            ? '${s.emoji} ${s.name}'
                            : '${s.emoji} ${s.name} (🔒 ${s.price}🪙)',
                      ),
                      selected: chosen.contains(s.id),
                      onSelected: (_) => toggle(s),
                      selectedColor: kMint,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: BigButton(
                      '🎲 Mix them all',
                      () => setVoices([for (final s in VoiceStyles.all) s.id]),
                      color: kTeal,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BigButton('🔊 Try it', () {
                      onSpeak?.call();
                      app.voice.sayStyled(
                        "Hello there! I can sound like lots of different people. Which one do you like best?",
                        VoiceStyles.resolve(chosen),
                      );
                    }),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }),
  );
}

/// Row of chips under the stage: tap one and both characters do the move.
class DuoMoves extends StatelessWidget {
  final AppCtx app;
  final DuoController controller;
  const DuoMoves(this.app, this.controller, {super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          for (final m in Moves.all)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: MChip(
                '${m.emoji} ${m.name}',
                onTap: () {
                  HapticFeedback.selectionClick();
                  controller.perform(m);
                },
              ),
            ),
        ],
      ),
    );
  }
}
