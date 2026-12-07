import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'cat_gear.dart';

// ===================================================================================
// Layered characters. Each drawing was cut into its named parts and baked into one small
// cropped PNG per part (see tool/bake_characters_test.dart). At runtime the parts are decoded
// once and drawn by one painter, which moves, rotates, scales and fades each part around its
// joint. That gives blinking, looking around, flapping wings, waving arms, floating symbols,
// talking and dancing from one static drawing, with very little work per frame.
// ===================================================================================

enum Toon { owl, hedgehog, turtle, penguin, octopus, crow, cat, panda }

/// What a character is doing right now. Distances are in drawing units (the art is 1000 x 1000).
class ToonState {
  /// Degrees to rotate each arm, wing or tentacle around its shoulder. Positive = clockwise on screen.
  double armL = 0, armR = 0;
  double lean = 0; // body tilt (degrees) around the feet
  double head = 0; // head tilt (degrees) around the neck
  double bob = 0; // body moves down (positive) or up (negative)

  /// Full-body turns in degrees: rolling sideways like a cartwheel ([flip]), end over end like a
  /// front or back flip ([tumble]) and turning on the spot ([spin]).
  double flip = 0, tumble = 0, spin = 0;
  double dx = 0; // body slides sideways
  double look = 0, lookY = 0; // where the pupils point
  double blink = 0; // 0 = eyes open, 1 = closed
  double talk = 0; // 0..1 mouth or beak opening
  double sway = 0; // degrees of tassel or scarf swing
  double breathe = 0; // -1..1
  double time = 0; // seconds, drives the endless little animations (floating symbols, bubbles...)

  /// Facial expression, 0..1. Mirror mode fills these in from the camera.
  /// Smiling squints the eyes and widens the mouth. Sad droops the lids, looks down, turns a
  /// smiling mouth into a frown and makes tears fall.
  double smile = 0, sad = 0;

  /// Angry: eyebrows slant down over the eyes, the eyes narrow and the mouth tightens.
  double angry = 0;

  /// How high each leg is lifted (0 = standing; about 8 is a big knee lift or kick) and how far
  /// the legs are apart. They swing from the hip: see [ToonSpecs] `_legs`.
  double legL = 0, legR = 0, spread = 0;
}

extension ToonIdle on ToonState {
  /// A character just standing there: breathing, blinking, looking around and (if the drawing
  /// has a raised arm) waving. Used for lists and the painting screen.
  static ToonState of(Toon t, int nowMs, {bool talking = false}) {
    final spec = ToonSpecs.of(t);
    final s = ToonState();
    s.time = nowMs / 1000.0;
    if (spec.wave) s.armR = -(sin(nowMs / 260) * 9) * 0.9;
    s.look = sin(nowMs / 1800) * 10;
    s.lookY = sin(nowMs / 2300) * 3;
    final b = nowMs % 4400;
    s.blink = b < 160 ? sin(pi * b / 160) : 0;
    s.talk = talking ? (sin(nowMs / 85) + 1) / 2 : 0;
    s.sway = sin(nowMs / 420) * 5;
    s.breathe = sin(nowMs / 700);
    s.bob = sin(nowMs / 700) * 4;
    return s;
  }
}

typedef OwnTransform = Matrix4 Function(ToonState s, double k);

/// One drawn part: which baked picture, how it moves, and what it is clipped to.
class LayerSpec {
  final String image; // baked file name without the toon prefix and ".png"
  final bool head; // follows the head tilt
  final OwnTransform?
  via; // a parent part this one is attached to (e.g. the arm that holds it)
  final OwnTransform? own;
  final Offset? clipCenter; // clip to a circle (eyes, globe), in drawing units
  final double clipR;
  final double Function(ToonState s)?
  alpha; // fades the part (bubbles, sound waves, stars)

  /// Parts that exist twice (an arm behind the body and an arm in front of the head) take turns.
  final bool Function(ToonState s)? showWhen;
  const LayerSpec(
    this.image, {
    this.head = false,
    this.via,
    this.own,
    this.clipCenter,
    this.clipR = 0,
    this.alpha,
    this.showWhen,
  });
}

class ToonSpec {
  final List<LayerSpec> layers;
  final Offset feet, neck;
  final double shadowY;

  /// Where the arms are in the drawing, as dance-pose angles (0 = hanging down, 180 = straight up).
  final double restL, restR;

  /// The right arm is already raised in the drawing, so at rest it waves.
  final bool wave;
  const ToonSpec(
    this.layers,
    this.feet,
    this.neck,
    this.shadowY, {
    this.restL = 8,
    this.restR = 8,
    this.wave = false,
  });
}

Matrix4 _move(double x, double y, double k) =>
    Matrix4.translationValues(x * k, y * k, 0);

Matrix4 _rotAbout(double px, double py, double deg, double k) =>
    _move(px, py, k) * Matrix4.rotationZ(deg * pi / 180) * _move(-px, -py, k);

Matrix4 _scaleAbout(double px, double py, double sx, double sy, double k) =>
    _move(px, py, k) * Matrix4.diagonal3Values(sx, sy, 1) * _move(-px, -py, k);

/// 0..1..0 once per [period] seconds, like an ease-in-out CSS keyframe with a 50% peak.
double _tri(ToonState s, double period, [double phase = 0]) =>
    (1 - cos(2 * pi * (s.time / period + phase))) / 2;

/// 0..1 sawtooth, once per [period] seconds.
double _saw(ToonState s, double period, [double phase = 0]) {
  final v = (s.time / period + phase) % 1.0;
  return v < 0 ? v + 1 : v;
}

OwnTransform _swing(
  double px,
  double py,
  double from,
  double to,
  double period, [
  double phase = 0,
]) =>
    (s, k) => _rotAbout(px, py, from + (to - from) * _tri(s, period, phase), k);

OwnTransform _arm(
  double px,
  double py, {
  bool right = false,
  double extra = 0,
}) =>
    (s, k) => _rotAbout(px, py, (right ? s.armR : s.armL) + extra, k);

OwnTransform _both(OwnTransform a, OwnTransform b) =>
    (s, k) => a(s, k) * b(s, k);

/// The eyes: the white of the eye, then the pupil and the sliding lid, both clipped to the eye.
List<LayerSpec> _eyes(
  Offset l,
  Offset r,
  double radius,
  double hidden, {
  double look = 1,
}) => [
  for (final e in [('left', l), ('right', r)]) ...[
    LayerSpec('eye_${e.$1}', head: true),
    LayerSpec(
      'pupil_${e.$1}',
      head: true,
      clipCenter: e.$2,
      clipR: radius,
      own: (s, k) => _move(s.look * look, (s.lookY + 9 * s.sad) * look, k),
    ),
    LayerSpec(
      'lid_${e.$1}',
      head: true,
      clipCenter: e.$2,
      clipR: radius,
      // blinking, plus half-closed eyes when smiling widely or feeling sad
      own: (s, k) => _move(
        0,
        -hidden *
            (1 - max(s.blink, 0.3 * s.smile + 0.5 * s.sad + 0.35 * s.angry)),
        k,
      ),
    ),
  ],
];

OwnTransform _talk(double px, double py, double grow) =>
    (s, k) =>
        _scaleAbout(px, py, 1 + grow * 0.2 * s.talk, 1 + grow * s.talk, k);

/// A drawn mouth. It opens when talking, grows wider when smiling and, turned upside down about
/// its own middle, becomes a frown when sad.
OwnTransform _mouth(double px, double py, double grow) =>
    (s, k) => _scaleAbout(
      px,
      py,
      1 + grow * 0.2 * s.talk + 0.12 * s.smile - 0.15 * s.angry,
      (1 + grow * s.talk) * (1 - 2 * max(s.sad, 0.55 * s.angry)),
      k,
    );

/// The order of every list is the drawing order (back to front).
class ToonSpecs {
  // Every character stands on one baby skeleton (see tool/street_cast.dart): shoulders at
  // (404, 628) and (596, 628), neck at (500, 590), hips at (451, 850) and (549, 850), feet on the
  // ground at y = 958.
  static const _feet = Offset(500, 958);
  static const _neck = Offset(500, 590);

  /// The two legs (drawn behind the body, whose shorts cover the hips). Each swings from the hip:
  /// lifting a leg shortens it (the knee comes up) and swings the foot out to the side, and
  /// standing with the legs apart swings both outward.
  static List<LayerSpec> _legs() => [
    LayerSpec('leg_left', own: _leg(451, 850, right: false, reach: 0.35)),
    LayerSpec('leg_right', own: _leg(549, 850, right: true, reach: 0.35)),
  ];

  static OwnTransform _leg(
    double hx,
    double hy, {
    required bool right,
    double reach = 1, // short legs lift less, or the foot vanishes into the shorts
  }) =>
      (s, k) {
        final lift = (right ? s.legR : s.legL).clamp(0.0, 14.0) * reach;
        final out = (lift * 2.6 + s.spread * 2.2) * (right ? -1 : 1);
        return _move(0, -lift * 3.0, k) *
            _move(hx, hy, k) *
            Matrix4.rotationZ(out * pi / 180) *
            Matrix4.diagonal3Values(1, 1 - lift * 0.032, 1) *
            _move(-hx, -hy, k);
      };
  /// A short arm or wing: past a sideways spread it rises more slowly, so even fully raised it
  /// stays beside the big head instead of covering the face.
  static OwnTransform _shortArm(double px, double py, {bool right = false}) =>
      (s, k) {
        final up = right ? -1.0 : 1.0; // which turning direction raises this arm
        final raise = (right ? s.armR : s.armL) * up;
        final shown = raise > 60 ? 60 + (raise - 60) * 0.4 : raise;
        return _rotAbout(px, py, shown * up, k);
      };
  static OwnTransform _armL() => _shortArm(404, 628);
  static OwnTransform _armR() => _shortArm(596, 628, right: true);

  static final owl = ToonSpec(
    [
      ..._legs(),
      const LayerSpec('tufts', head: true),
      const LayerSpec('body'),
      // the abacus clipped to the sweater: its colored beads slide to and fro
      const LayerSpec('abacus'),
      for (var n = 1; n <= 4; n++)
        LayerSpec(
          'beads_$n',
          own: (s, k) => _move((n.isOdd ? 14 : -14) * _tri(s, 3), 0, k),
        ),
      const LayerSpec('head', head: true),
      ..._eyes(const Offset(418, 404), const Offset(582, 404), 62, 136),
      const LayerSpec('glasses', head: true),
      LayerSpec('beak', head: true, own: _talk(500, 480, 0.2)),
      const LayerSpec('cheeks', head: true),
      const LayerSpec('brows', head: true),
      const LayerSpec('cap', head: true),
      LayerSpec(
        'tassel',
        head: true,
        own: (s, k) => _rotAbout(500, 154, s.sway, k),
      ),
      LayerSpec('wing_left', own: _armL()),
      LayerSpec('wing_right', own: _armR()),
      // math symbols float around the owl
      for (var i = 1; i <= 5; i++)
        LayerSpec(
          'symbol_$i',
          own: (s, k) => _move(
            0,
            -14 * _tri(s, 3, [0.0, 0.1, 0.37, 0.63, 0.23, 0.8][i]),
            k,
          ),
        ),
    ],
    _feet,
    _neck,
    962,
  );

  static final hedgehog = ToonSpec(
    [
      const LayerSpec('quills_back'),
      ..._legs(),
      const LayerSpec('pencil', head: true),
      const LayerSpec('ears', head: true),
      const LayerSpec('body'),
      const LayerSpec('scarf'),
      LayerSpec('scarf_tail', own: (s, k) => _rotAbout(566, 626, s.sway, k)),
      const LayerSpec('quills_front', head: true),
      const LayerSpec('head', head: true),
      ..._eyes(const Offset(418, 404), const Offset(582, 404), 54, 120),
      const LayerSpec('snout', head: true),
      LayerSpec('mouth', head: true, own: _mouth(500, 505, 0.3)),
      const LayerSpec('cheeks', head: true),
      LayerSpec('arm_left', own: _armL()),
      LayerSpec('arm_right', own: _armR()),
    ],
    _feet,
    _neck,
    962,
  );

  static final turtle = ToonSpec(
    [
      const LayerSpec('shell'),
      const LayerSpec('motifs'),
      ..._legs(),
      const LayerSpec('body'),
      const LayerSpec('straps'),
      const LayerSpec('head', head: true),
      ..._eyes(const Offset(418, 404), const Offset(582, 404), 58, 128),
      LayerSpec('mouth', head: true, own: _mouth(500, 502, 0.3)),
      const LayerSpec('cheeks', head: true),
      LayerSpec('hat', head: true, own: _swing(500, 262, 0, -3, 3)),
      // the map is held in the left hand, so it moves with that arm
      LayerSpec('scroll', via: _armL()),
      LayerSpec('arm_left', own: _armL()),
      LayerSpec('arm_right', own: _armR()),
      // the continents slide across the globe in the right hand, clipped to the globe
      LayerSpec(
        'continents',
        via: _armR(),
        clipCenter: const Offset(660, 762),
        clipR: 44,
        own: (s, k) => _move(-136 * _saw(s, 7), 0, k),
      ),
    ],
    _feet,
    _neck,
    962,
  );

  static final penguin = ToonSpec(
    [
      ..._legs(),
      const LayerSpec('body'),
      const LayerSpec('head', head: true),
      const LayerSpec('goggles', head: true),
      ..._eyes(const Offset(418, 404), const Offset(582, 404), 58, 128),
      const LayerSpec('brows', head: true),
      LayerSpec('beak', head: true, own: _talk(500, 482, 0.2)),
      const LayerSpec('cheeks', head: true),
      const LayerSpec('bowtie'),
      LayerSpec('flipper_left', own: _armL()),
      LayerSpec('flipper_right', own: _armR()),
      // bubbles rise out of the flask, which the right flipper holds
      for (var i = 0; i < 3; i++)
        LayerSpec(
          'bubble_${i + 1}',
          via: _armR(),
          own: (s, k) => _move(0, -44 * _saw(s, 2, [0.0, 0.35, 0.65][i]), k),
          alpha: (s) => 0.9 * (1 - _saw(s, 2, [0.0, 0.35, 0.65][i])),
        ),
    ],
    _feet,
    _neck,
    962,
  );

  static final octopus = ToonSpec(
    [
      // six tentacles; the left one holds the palette and the right one the brush
      LayerSpec('tentacle_3', own: _swing(472, 660, -4, 5, 3.4, 0)),
      LayerSpec('tentacle_4', own: _swing(528, 660, -4, 5, 2.9, -0.5)),
      LayerSpec('tentacle_2', own: _swing(430, 650, -4, 5, 2.7, -0.2)),
      LayerSpec('tentacle_5', own: _swing(570, 650, -4, 5, 3.2, -0.6)),
      LayerSpec(
        'tentacle_1',
        own: _both(_arm(404, 640), _swing(404, 640, -4, 5, 3.1)),
      ),
      LayerSpec('tentacle_6', own: _arm(596, 640, right: true)),
      const LayerSpec('base'),
      const LayerSpec('head', head: true),
      ..._eyes(const Offset(418, 420), const Offset(582, 420), 60, 132),
      const LayerSpec('brows', head: true),
      LayerSpec('mouth', head: true, own: _mouth(500, 512, 0.35)),
      const LayerSpec('cheeks', head: true),
      LayerSpec('beret', head: true, own: _swing(500, 228, 0, -3, 3.4)),
    ],
    _feet,
    _neck,
    962,
    restL: 125,
    restR: 130,
    wave: true,
  );

  static final crow = ToonSpec(
    [
      const LayerSpec('tail'),
      ..._legs(),
      const LayerSpec('body'),
      const LayerSpec('head_tufts', head: true),
      const LayerSpec('head', head: true),
      ..._eyes(const Offset(418, 404), const Offset(582, 404), 58, 128),
      const LayerSpec('brows', head: true),
      LayerSpec('beak', head: true, own: _talk(500, 482, 0.2)),
      const LayerSpec('cheeks', head: true),
      const LayerSpec('scarf'),
      LayerSpec(
        'thought',
        own: (s, k) => _scaleAbout(
          172,
          162,
          1 + 0.08 * _tri(s, 2.8),
          1 + 0.08 * _tri(s, 2.8),
          k,
        ),
      ),
      LayerSpec('wing_left', own: _armL()),
      // the face-down card hangs from the left wing and swings gently
      LayerSpec('card_left', via: _armL(), own: _swing(368, 798, -4, 5, 3)),
      LayerSpec('wing_right', own: _armR()),
    ],
    _feet,
    _neck,
    962,
  );

  static final cat = ToonSpec(
    [
      // sound waves that pulse out of the open mouth
      for (var i = 0; i < 3; i++)
        LayerSpec(
          'echo_${i + 1}',
          own: (s, k) {
            final p = _saw(s, 2.4, i * 0.2083);
            return _scaleAbout(500, 404, 0.9 + 0.17 * p, 0.9 + 0.17 * p, k);
          },
          alpha: (s) {
            final p = _saw(s, 2.4, i * 0.2083);
            return (p < 0.3 ? p / 0.3 : 1 - (p - 0.3) / 0.7).clamp(0.0, 1.0);
          },
        ),
      LayerSpec('stars', alpha: (s) => 1 - 0.55 * _tri(s, 2.2)),
      LayerSpec(
        'tail',
        own: (s, k) => _rotAbout(600, 800, -5 + 12 * _tri(s, 2.8), k),
      ),
      ..._legs(),
      const LayerSpec('body'),
      const LayerSpec('collar'),
      const LayerSpec('ears', head: true),
      const LayerSpec('head', head: true),
      ..._eyes(const Offset(418, 404), const Offset(582, 404), 60, 132),
      const LayerSpec('nose', head: true),
      LayerSpec('mouth', head: true, own: _mouth(500, 510, 0.3)),
      const LayerSpec('whiskers', head: true),
      const LayerSpec('cheeks', head: true),
      // the storybook is held in the left paw
      LayerSpec('book', via: _armL()),
      LayerSpec('arm_left', own: _armL()),
      LayerSpec('arm_right', own: _armR()),
    ],
    _feet,
    _neck,
    962,
  );

  /// Bao the football panda. The football is part of the drawing and always at his feet: it
  /// bounces and rolls a little all the time, and moves with him in every dance.
  static final panda = ToonSpec(
    [
      ..._legs(),
      LayerSpec(
        'ball',
        own: (s, k) => _move(6 * sin(s.time * 2.4), -16 * _tri(s, 1.2), k),
      ),
      const LayerSpec('body'),
      const LayerSpec('ears', head: true),
      const LayerSpec('head', head: true),
      ..._eyes(const Offset(418, 404), const Offset(582, 404), 56, 124),
      const LayerSpec('nose', head: true),
      LayerSpec('mouth', head: true, own: _mouth(500, 520, 0.3)),
      const LayerSpec('cheeks', head: true),
      LayerSpec('arm_left', own: _armL()),
      LayerSpec('arm_right', own: _armR()),
    ],
    _feet,
    _neck,
    962,
  );

  static ToonSpec of(Toon t) => switch (t) {
    Toon.owl => owl,
    Toon.hedgehog => hedgehog,
    Toon.turtle => turtle,
    Toon.penguin => penguin,
    Toon.octopus => octopus,
    Toon.crow => crow,
    Toon.cat => cat,
    Toon.panda => panda,
  };
}

/// Where a character's head and body are, so the closet's outfits (hats, glasses, face things,
/// neckwear and clothes, all drawn for the cat) can be fitted on any character.
///
/// (hx, hy) is where the middle of the outfit's head goes and [w] is the head's width, all in
/// drawing units. The eyes of the outfit line up with the character's eyes. [bodyDy] nudges the
/// clothes down, and [body] says whether there is a torso to dress.
class GearFit {
  final double hx, hy, w, bodyDy;
  final bool body;
  /// Width the clothes are scaled by, when the head is too big to size the torso with.
  final double? bodyW;
  const GearFit(
    this.hx,
    this.hy,
    this.w, {
    this.bodyDy = 0,
    this.body = true,
    this.bodyW,
  });
}

class GearFits {
  // every baby head is the same size, and the clothes' torso starts just under it
  static const _baby = GearFit(500, 418, 500, bodyDy: 44, bodyW: 352);
  static const owl = _baby;
  static const hedgehog = _baby;
  static const turtle = _baby;
  static const penguin = _baby;
  static const octopus = GearFit(500, 434, 500, body: false);
  static const crow = _baby;
  static const cat = _baby;
  static const panda = _baby;

  static GearFit of(Toon t) => switch (t) {
    Toon.owl => owl,
    Toon.hedgehog => hedgehog,
    Toon.turtle => turtle,
    Toon.penguin => penguin,
    Toon.octopus => octopus,
    Toon.crow => crow,
    Toon.cat => cat,
    Toon.panda => panda,
  };

  /// Whether this character can wear things in [slot] (octopuses have no torso, and the closet's
  /// fur colors only make sense for Mimo).
  static bool canWear(Toon t, String slot) =>
      slot != 'fur' && (slot != 'body' || of(t).body);

  /// Parts of the drawing an outfit replaces: the owl's cap when a hat goes on, its glasses when
  /// other glasses go on, the scarf or collar when other neckwear goes on.
  static const hiddenByHat = {'cap', 'tassel', 'hat', 'beret', 'goggles'};
  static const hiddenByGlasses = {'glasses'};
  static const hiddenByNeck = {'scarf', 'scarf_tail', 'bowtie', 'collar'};
}

/// A decoded part and where it sits in the 1000 x 1000 drawing.
class ToonImage {
  final ui.Image image;
  final Rect box;
  const ToonImage(this.image, this.box);
}

/// A character's decoded parts, ready to draw.
class ToonRig {
  final Toon toon;
  final ToonSpec spec;
  final Map<String, ToonImage> images;
  ToonRig._(this.toon, this.spec, this.images);

  static const _dir = 'assets/characters/layers';
  static final Map<Toon, Future<ToonRig>> _cache = {};
  static Future<Map<String, dynamic>>? _manifest;

  static Future<ToonRig> load(Toon t) => _cache.putIfAbsent(t, () async {
    final manifest = await (_manifest ??= rootBundle
        .loadString('$_dir/layers.json')
        .then((s) => jsonDecode(s) as Map<String, dynamic>));
    final spec = ToonSpecs.of(t);
    final names = {for (final l in spec.layers) l.image};
    final loaded = await Future.wait([
      for (final n in names)
        () async {
          final key = '${t.name}_$n';
          final data = await rootBundle.load('$_dir/$key.png');
          final codec = await ui.instantiateImageCodec(
            data.buffer.asUint8List(),
          );
          final frame = await codec.getNextFrame();
          final b = (manifest[key] as List)
              .map((v) => (v as num).toDouble())
              .toList();
          return MapEntry(
            n,
            ToonImage(frame.image, Rect.fromLTWH(b[0], b[1], b[2], b[3])),
          );
        }(),
    ]);
    return ToonRig._(t, spec, Map.fromEntries(loaded));
  });
}

class _ToonPainter extends CustomPainter {
  final ToonRig rig;
  final ToonState Function() stateOf;
  final Map<String, String> outfit;
  _ToonPainter(this.rig, this.stateOf, Listenable clock, this.outfit)
    : super(repaint: clock);

  /// Which layers mark the torso, for drawing clothes behind and over it.
  late final int _backIdx = rig.spec.layers.indexWhere(
    (l) => l.image == 'body',
  );
  late final int _frontIdx = () {
    final belly = rig.spec.layers.indexWhere((l) => l.image == 'belly');
    return belly >= 0 ? belly : _backIdx;
  }();

  late final Set<String> _hidden = {
    if (outfit['hat'] != null) ...GearFits.hiddenByHat,
    if (outfit['glass'] != null) ...GearFits.hiddenByGlasses,
    if (outfit['neck'] != null) ...GearFits.hiddenByNeck,
  };

  /// Draws outfit parts, which were made for the cat, scaled and moved onto this character.
  void _fitted(
    Canvas canvas,
    double k,
    double dy,
    void Function(Pen p) draw, {
    double? width,
  }) {
    final fit = GearFits.of(rig.toon);
    canvas.save();
    canvas.translate(fit.hx * k, (fit.hy + dy) * k);
    canvas.scale((width ?? fit.w) / 66 * k);
    canvas.translate(-50, -(48 + Pen.top)); // the cat's head centre
    draw(Pen(canvas, 1));
    canvas.restore();
  }

  static const _catTorso =
      'M 35 72 C 26 84 23 100 29 110 L 71 110 C 77 100 74 84 65 72 Z';

  void _bodyGear(Canvas canvas, double k, {required bool front}) {
    final id = outfit['body'];
    final fit = GearFits.of(rig.toon);
    if (id == null || !fit.body) return;
    _fitted(canvas, k, fit.bodyDy, width: fit.bodyW, (p) {
      if (front) {
        Wardrobe.bodyFront(p, id, p.svg(_catTorso));
      } else {
        Wardrobe.bodyBack(p, id);
      }
    });
  }

  void _headGear(Canvas canvas, double k, ToonState s, Matrix4 headM) {
    if (outfit['hat'] == null &&
        outfit['glass'] == null &&
        outfit['face'] == null &&
        outfit['neck'] == null)
      return;
    canvas.save();
    canvas.transform(headM.storage);
    _fitted(canvas, k, 0, (p) {
      final face = outfit['face'],
          glass = outfit['glass'],
          neck = outfit['neck'],
          hat = outfit['hat'];
      if (face != null) Wardrobe.face(p, face, talking: s.talk > 0.3);
      if (glass != null) Wardrobe.glass(p, glass);
      if (neck != null) Wardrobe.neck(p, neck);
      if (hat != null) Wardrobe.hat(p, hat);
    });
    canvas.restore();
  }

  final Paint _paint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;

  /// Where the eyes are (taken from the pupils' clip circles), used to draw tears.
  late final List<(Offset, double)> _eyeSpots = [
    for (final l in rig.spec.layers)
      if (l.image.startsWith('pupil_') && l.clipCenter != null)
        (l.clipCenter!, l.clipR),
  ];

  void _tears(Canvas canvas, double k, ToonState s, Matrix4 headM) {
    canvas.save();
    canvas.transform(headM.storage);
    final paint = Paint()..isAntiAlias = true;
    final strength = min(1.0, (s.sad - 0.3) / 0.4);
    for (var e = 0; e < _eyeSpots.length; e++) {
      final (c, r) = _eyeSpots[e];
      final side = c.dx < 500 ? -1.0 : 1.0;
      for (var i = 0; i < 2; i++) {
        final t = (s.time * 0.8 + i * 0.5 + e * 0.23) % 1.0;
        final x = (c.dx + side * r * 0.45) * k;
        final y = (c.dy + r * 0.7 + t * r * 2.4) * k;
        final d = r * 0.16 * k;
        final a = (1 - t) * strength;
        paint.color = Color.fromRGBO(79, 195, 247, a * 0.9);
        canvas.drawPath(
          Path()
            ..moveTo(x, y - d * 2.2)
            ..quadraticBezierTo(x + d * 1.3, y - d * 0.3, x, y + d)
            ..quadraticBezierTo(x - d * 1.3, y - d * 0.3, x, y - d * 2.2),
          paint,
        );
        paint.color = Color.fromRGBO(255, 255, 255, a * 0.8);
        canvas.drawCircle(Offset(x - d * 0.3, y - d * 0.1), d * 0.28, paint);
      }
    }
    canvas.restore();
  }

  /// Thick brows that slant down towards the nose, and a little red anger mark.
  void _angryBrows(Canvas canvas, double k, ToonState s, Matrix4 headM) {
    canvas.save();
    canvas.transform(headM.storage);
    final a = min(1.0, (s.angry - 0.2) / 0.4);
    final brow = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = Color.fromRGBO(45, 25, 20, a);
    var top = double.infinity, right = -double.infinity;
    for (final (c, r) in _eyeSpots) {
      final side = c.dx < 500 ? -1.0 : 1.0; // which side of the face
      brow.strokeWidth = r * 0.34 * k;
      final outer = Offset((c.dx + side * r * 1.0) * k, (c.dy - r * 1.35) * k);
      final inner = Offset(
        (c.dx - side * r * 0.85) * k,
        (c.dy - r * (1.35 - 0.6 * a)) * k,
      );
      canvas.drawLine(outer, inner, brow);
      top = min(top, c.dy - r * 1.6);
      right = max(right, c.dx + r);
    }
    if (_eyeSpots.isNotEmpty) {
      // the cartoon anger mark: four little red curves, pulsing
      final r = _eyeSpots.first.$2;
      final c = Offset((right + r * 0.6) * k, (top - r * 0.4) * k);
      final size = r * 0.55 * k * (1 + 0.12 * sin(s.time * 9));
      final mark = Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = size * 0.32
        ..color = Color.fromRGBO(229, 57, 53, a);
      for (var i = 0; i < 4; i++) {
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(i * pi / 2);
        canvas.drawArc(
          Rect.fromCircle(center: Offset(size, size), radius: size * 0.75),
          pi,
          pi / 2,
          false,
          mark,
        );
        canvas.restore();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ToonPainter old) =>
      old.rig != rig || !mapEquals(old.outfit, outfit);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 1000;
    final s = stateOf();
    final spec = rig.spec;

    // soft ground shadow: a flattened radial gradient (cheaper than a blur)
    canvas.save();
    canvas.translate((500 + s.dx) * k, spec.shadowY * k);
    canvas.scale(1, 0.12);
    // the higher the body is off the ground (a jump), the smaller and fainter its shadow
    final air = ((-s.bob) / 220).clamp(0.0, 1.0);
    final shadowR = 300 * k * (1 - 0.35 * air);
    canvas.drawCircle(
      Offset.zero,
      shadowR,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          shadowR,
          [
            Color.fromRGBO(0, 0, 0, 0.4 * (1 - 0.5 * air)),
            const Color(0x00000000),
          ],
          const [0.35, 1],
        ),
    );
    canvas.restore();

    final squash = 1 + s.breathe * 0.012 - s.bob * 0.0016;
    // Turning on the spot narrows the drawing (and shows it mirrored past 90 degrees); flipping end
    // over end squashes it vertically and turns it upside down. A hair of width is kept so it never
    // collapses to a line.
    double turn(double degrees) {
      final c = cos(degrees * pi / 180);
      return c.abs() < 0.07 ? (c < 0 ? -0.07 : 0.07) : c;
    }

    final spinX = s.spin == 0 ? 1.0 : turn(s.spin);
    final tumbleY = s.tumble == 0 ? 1.0 : turn(s.tumble);
    final body =
        _move(s.dx, s.bob, k) *
        _rotAbout(500, 600, s.flip, k) *
        _scaleAbout(500, 600, spinX, tumbleY, k) *
        _rotAbout(spec.feet.dx, spec.feet.dy, s.lean, k) *
        _scaleAbout(spec.feet.dx, spec.feet.dy, 1 / squash, squash, k);
    final headM = _rotAbout(spec.neck.dx, spec.neck.dy, s.head, k);

    canvas.save();
    canvas.transform(body.storage);
    for (var i = 0; i < spec.layers.length; i++) {
      final l = spec.layers[i];
      if (i == _backIdx) _bodyGear(canvas, k, front: false);
      _layer(canvas, k, s, l, headM);
      if (i == _frontIdx) _bodyGear(canvas, k, front: true);
    }
    _headGear(canvas, k, s, headM);
    if (s.sad > 0.3) _tears(canvas, k, s, headM);
    if (s.angry > 0.2) _angryBrows(canvas, k, s, headM);
    canvas.restore();
  }

  void _layer(
    Canvas canvas,
    double k,
    ToonState s,
    LayerSpec l,
    Matrix4 headM,
  ) {
    {
      if (_hidden.contains(l.image)) return;
      if (l.showWhen != null && !l.showWhen!(s)) return;
      final img = rig.images[l.image];
      if (img == null) return;
      final a = l.alpha == null ? 1.0 : l.alpha!(s).clamp(0.0, 1.0);
      if (a <= 0.01) return;
      canvas.save();
      if (l.head) canvas.transform(headM.storage);
      if (l.via != null) canvas.transform(l.via!(s, k).storage);
      if (l.clipCenter != null) {
        canvas.clipPath(
          Path()..addOval(
            Rect.fromCircle(center: l.clipCenter! * k, radius: l.clipR * k),
          ),
        );
      }
      if (l.own != null) canvas.transform(l.own!(s, k).storage);
      _paint.color = Color.fromRGBO(255, 255, 255, a);
      canvas.drawImageRect(
        img.image,
        Rect.fromLTWH(
          0,
          0,
          img.image.width.toDouble(),
          img.image.height.toDouble(),
        ),
        Rect.fromLTWH(
          img.box.left * k,
          img.box.top * k,
          img.box.width * k,
          img.box.height * k,
        ),
        _paint,
      );
      canvas.restore();
    }
  }
}

/// Draws one character and re-reads [stateOf] on every tick of [clock].
class ToonCharacter extends StatefulWidget {
  final Toon toon;
  final double size;
  final Listenable clock;
  final ToonState Function() stateOf;

  /// What the character is wearing, slot -> outfit id (hat, glass, face, neck, body).
  final Map<String, String> outfit;
  const ToonCharacter({
    super.key,
    required this.toon,
    required this.size,
    required this.clock,
    required this.stateOf,
    this.outfit = const {},
  });
  @override
  State<ToonCharacter> createState() => _ToonCharacterState();
}

class _ToonCharacterState extends State<ToonCharacter> {
  ToonRig? _rig;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ToonCharacter old) {
    super.didUpdateWidget(old);
    if (old.toon != widget.toon) _load();
  }

  void _load() {
    final wanted = widget.toon;
    ToonRig.load(wanted).then((r) {
      if (mounted && widget.toon == wanted) setState(() => _rig = r);
    });
  }

  @override
  Widget build(BuildContext context) {
    final rig = _rig;
    if (rig == null || rig.toon != widget.toon)
      return SizedBox.square(dimension: widget.size);
    return SizedBox.square(
      dimension: widget.size,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ToonPainter(
            rig,
            widget.stateOf,
            widget.clock,
            widget.outfit,
          ),
        ),
      ),
    );
  }
}
