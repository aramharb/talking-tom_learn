import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'cat_painter.dart';

enum Mood { normal, happy, sad, sleep, eat, think, dizzy, listen, dance, yawn, sneeze, purr, wave, angry, surprised }

enum Zone { head, belly, feet, ears, nose, tail }

/// Mimo the teacher cat: a shaded grey tabby drawn with a CustomPainter (see cat_painter.dart).
/// Coordinates are in "units" where the cat is 100 units wide.
class MimoCat extends StatefulWidget {
  final Mood mood;
  final bool talking;
  final Color fur;
  final String hat, glass, neck, body, face;
  final int reactKey;
  final double earLevel;
  final void Function(Zone) onTap;
  final VoidCallback onDoubleTap;
  final void Function(Zone) onLongPress;
  final void Function(Zone) onPet;
  final VoidCallback onShake;
  final VoidCallback onSlap;

  /// A fast swipe up (the cat jumps), a fast swipe down (it flops on the ground) and a tap on the
  /// face (it gets angry, as if slapped). The cat animates itself; these let the screen add sound.
  final VoidCallback onJump;
  final VoidCallback onFlop;
  final VoidCallback onFaceTap;

  const MimoCat({
    super.key,
    required this.mood,
    required this.talking,
    required this.fur,
    this.hat = '',
    this.glass = '',
    this.neck = '',
    this.body = '',
    this.face = '',
    this.reactKey = 0,
    this.earLevel = 0,
    this.onTap = _noZone,
    this.onDoubleTap = _noop,
    this.onLongPress = _noZone,
    this.onPet = _noZone,
    this.onShake = _noop,
    this.onSlap = _noop,
    this.onJump = _noop,
    this.onFlop = _noop,
    this.onFaceTap = _noop,
  });

  static void _noZone(Zone z) {}
  static void _noop() {}

  @override
  State<MimoCat> createState() => _MimoCatState();
}

class _MimoCatState extends State<MimoCat> with TickerProviderStateMixin {
  late final AnimationController _breathe =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat(reverse: true);
  late final AnimationController _tail =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  late final AnimationController _mouth =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 170))..repeat(reverse: true);
  late final AnimationController _dance =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 380))..repeat(reverse: true);
  late final AnimationController _bounce =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  /// The touch gestures (jump, flop, slap): one animation at a time, with a short cool-down so
  /// poking the cat over and over cannot restart it every frame.
  late final AnimationController _act =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
  String _actKind = '';
  int _actMs = -1000;
  static const _cooldownMs = 700;

  /// Starts a gesture animation (replacing the one playing). False when it is too soon after the last.
  bool _play(String kind) {
    final t = DateTime.now().millisecondsSinceEpoch;
    if (t - _actMs < _cooldownMs) return false;
    _actMs = t;
    _actKind = kind;
    _act.forward(from: 0);
    return true;
  }

  /// How the cat is moved and turned by the gesture animation at [t] (0 to 1).
  Matrix4 _actTransform(double t) {
    final h = _size.height;
    switch (_actKind) {
      case 'jump':
        return Matrix4.translationValues(0, -sin(pi * t) * h * 0.3, 0);
      case 'flop':
        // tips over onto its side around its feet, lies there, and gets up again
        final k = t < 0.3 ? t / 0.3 : (t < 0.7 ? 1.0 : (1 - t) / 0.3);
        final e = k * k * (3 - 2 * k);
        return Matrix4.translationValues(0, e * h * 0.05, 0)..rotateZ(e * 1.45);
      case 'slap':
        // the head and body snap from side to side and settle
        return Matrix4.rotationZ(sin(t * pi * 5) * 0.28 * (1 - t));
      default:
        return Matrix4.identity();
    }
  }

  final ValueNotifier<bool> _blink = ValueNotifier(false);
  final ValueNotifier<Offset> _look = ValueNotifier(Offset.zero);
  final ValueNotifier<int> _fx = ValueNotifier(0); // bump to repaint when particles change
  final List<Particle> _parts = [];
  final Random _rnd = Random();
  Timer? _blinkTimer, _lookTimer, _pruneTimer;
  Size _size = const Size(100, 126);

  // gesture bookkeeping
  double _acc = 0, _lastDx = 0;
  int _reversals = 0, _windowStart = 0, _lastTapMs = 0;
  Offset _lastTapPos = Offset.zero;

  @override
  void initState() {
    super.initState();
    _scheduleBlink();
  }

  void _scheduleBlink() {
    _blinkTimer = Timer(Duration(milliseconds: 2200 + _rnd.nextInt(2800)), () async {
      if (!mounted) return;
      _blink.value = true;
      await Future.delayed(const Duration(milliseconds: 130));
      if (!mounted) return;
      _blink.value = false;
      _scheduleBlink();
    });
  }

  @override
  void didUpdateWidget(MimoCat old) {
    super.didUpdateWidget(old);
    if (widget.reactKey != old.reactKey && widget.reactKey > 0) _bounce.forward(from: 0);
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _lookTimer?.cancel();
    _pruneTimer?.cancel();
    _breathe.dispose();
    _tail.dispose();
    _mouth.dispose();
    _dance.dispose();
    _bounce.dispose();
    _act.dispose();
    super.dispose();
  }

  void _burst(String emoji, int n, double nx, double ny) {
    final t = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < n; i++) {
      _parts.add(Particle(emoji, (nx + _rnd.nextDouble() * 0.2 - 0.1).clamp(0.05, 0.95), ny,
          _rnd.nextDouble() * 2 - 1, t));
    }
    while (_parts.length > 24) {
      _parts.removeAt(0);
    }
    _fx.value++;
    _pruneTimer ??= Timer.periodic(const Duration(milliseconds: 400), (_) {
      final now = DateTime.now().millisecondsSinceEpoch;
      _parts.removeWhere((p) => now - p.born > 1300);
      if (_parts.isEmpty) {
        _pruneTimer?.cancel();
        _pruneTimer = null;
      }
    });
  }

  void _setLook(double nx, double ny) {
    _look.value = Offset(((nx - 0.5) * 2).clamp(-1.0, 1.0), ((ny - 0.4) * 2).clamp(-1.0, 1.0));
    _lookTimer?.cancel();
    _lookTimer = Timer(const Duration(milliseconds: 1600), () => _look.value = Offset.zero);
  }

  Zone _zoneAt(double nx, double ny) {
    if (ny < 0.27 && (nx < 0.35 || nx > 0.65)) return Zone.ears;
    if ((nx - 0.5).abs() < 0.08 && ny >= 0.44 && ny <= 0.54) return Zone.nose;
    if (ny < 0.66) return Zone.head;
    if (nx > 0.78 && ny >= 0.5 && ny <= 0.86) return Zone.tail;
    if (ny < 0.88) return Zone.belly;
    return Zone.feet;
  }

  double _nx(Offset p) => (p.dx / _size.width).clamp(0.0, 1.0);
  double _ny(Offset p) => (p.dy / _size.height).clamp(0.0, 1.0);

  void _tapUp(TapUpDetails d) {
    final p = d.localPosition;
    final now = DateTime.now().millisecondsSinceEpoch;
    final nx = _nx(p), ny = _ny(p);
    if (now - _lastTapMs < 320 && (p - _lastTapPos).distance < 60) {
      _lastTapMs = 0;
      HapticFeedback.mediumImpact();
      _burst('⭐', 5, nx, ny);
      widget.onDoubleTap();
      return;
    }
    _lastTapMs = now;
    _lastTapPos = p;
    _setLook(nx, ny);
    final z = _zoneAt(nx, ny);
    if (z == Zone.head) {
      // a tap on the face is a slap: the head snaps sideways and the cat gets angry
      if (_play('slap')) {
        HapticFeedback.heavyImpact();
        _burst('💢', 3, nx, ny);
        widget.onFaceTap();
      }
      return;
    }
    HapticFeedback.selectionClick();
    _burst(z == Zone.nose ? '💨' : '✨', 2, nx, ny);
    widget.onTap(z);
  }

  void _longPress(LongPressStartDetails d) {
    final nx = _nx(d.localPosition), ny = _ny(d.localPosition);
    HapticFeedback.mediumImpact();
    _burst('💗', 4, nx, ny);
    widget.onLongPress(_zoneAt(nx, ny));
  }

  Offset _slapFrom = Offset.zero;
  int _slapMs = 0;
  Offset _slapTravel = Offset.zero;

  /// A quick sideways swipe that starts on the face is a slap.
  void _panEnd(DragEndDetails d) {
    final ms = DateTime.now().millisecondsSinceEpoch - _slapMs;
    final dx = _slapTravel.dx.abs(), dy = _slapTravel.dy.abs();
    // a fast, mostly vertical swipe: up makes the cat jump, down makes it flop
    final vy = d.velocity.pixelsPerSecond.dy;
    if (vy.abs() > 600 && dy > 50 && dy > dx * 1.3 && ms < 700) {
      if (_play(vy < 0 ? 'jump' : 'flop')) {
        HapticFeedback.mediumImpact();
        if (vy < 0) {
          widget.onJump();
        } else {
          widget.onFlop();
        }
      }
      return;
    }
    final fast = d.velocity.pixelsPerSecond.dx.abs() > 700;
    final sideways = dx > 28 && dy < dx * 0.9;
    final onFace = _zoneAt(_nx(_slapFrom), _ny(_slapFrom)) == Zone.head ||
        _zoneAt(_nx(_slapFrom + _slapTravel), _ny(_slapFrom + _slapTravel)) == Zone.head;
    if (ms < 700 && fast && sideways && onFace && dx < _size.width * 1.1) {
      final end = _slapFrom + _slapTravel;
      HapticFeedback.heavyImpact();
      _burst('💢', 3, _nx(end), _ny(end));
      widget.onSlap();
    }
  }

  void _panUpdate(DragUpdateDetails d) {
    _slapTravel += d.delta;
    final nx = _nx(d.localPosition), ny = _ny(d.localPosition);
    _setLook(nx, ny);
    _acc += d.delta.dx.abs() + d.delta.dy.abs();
    if (_acc > 240) {
      _acc = 0;
      HapticFeedback.selectionClick();
      _burst('💗', 2, nx, ny);
      widget.onPet(_zoneAt(nx, ny));
    }
    final dx = d.delta.dx;
    if (_lastDx != 0 && dx != 0 && dx.sign != _lastDx.sign && dx.abs() > 3) {
      final t = DateTime.now().millisecondsSinceEpoch;
      if (t - _windowStart > 1200) {
        _windowStart = t;
        _reversals = 0;
      }
      _reversals++;
      if (_reversals >= 7) {
        _reversals = 0;
        HapticFeedback.mediumImpact();
        _burst('💫', 4, nx, ny);
        widget.onShake();
      }
    }
    if (dx != 0) _lastDx = dx;
  }

  @override
  Widget build(BuildContext context) {
    final tag = switch (widget.mood) {
      Mood.sleep => '💤',
      Mood.think => '💭',
      Mood.listen => '👂',
      Mood.happy => '✨',
      Mood.dizzy => '💫',
      Mood.eat => '😋',
      Mood.dance => '🎵',
      Mood.yawn => '🥱',
      Mood.sneeze => '🤧',
      Mood.purr => '💗',
      Mood.wave => '👋',
      Mood.angry => '💢',
      Mood.surprised => '❗',
      _ => '',
    };
    return AspectRatio(
      aspectRatio: 0.79,
      child: LayoutBuilder(builder: (context, c) {
        _size = Size(c.maxWidth, c.maxHeight);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: _tapUp,
          onLongPressStart: _longPress,
          onPanStart: (d) {
            _acc = 0;
            _lastDx = 0;
            _reversals = 0;
            _slapFrom = d.localPosition;
            _slapMs = DateTime.now().millisecondsSinceEpoch;
            _slapTravel = Offset.zero;
          },
          onPanUpdate: _panUpdate,
          onPanEnd: _panEnd,
          child: AnimatedBuilder(
            animation: _act,
            builder: (context, child) => Transform(
              alignment: Alignment.bottomCenter,
              transform: _act.isAnimating ? _actTransform(_act.value) : Matrix4.identity(),
              child: child,
            ),
            child: Stack(children: [
            Positioned.fill(
              child: CustomPaint(
                painter: CatPainter(
                  mood: widget.mood,
                  talking: widget.talking,
                  fur: widget.fur,
                  hat: widget.hat,
                  glass: widget.glass,
                  neck: widget.neck,
                  body: widget.body,
                  face: widget.face,
                  earLevel: widget.earLevel,
                  breathe: _breathe,
                  tail: _tail,
                  mouth: _mouth,
                  dance: _dance,
                  bounce: _bounce,
                  blink: _blink,
                  look: _look,
                  fx: _fx,
                  parts: _parts,
                ),
              ),
            ),
            if (tag.isNotEmpty)
              Positioned(top: 0, right: 0, child: Text(tag, style: const TextStyle(fontSize: 30))),
          ]),
          ),
        );
      }),
    );
  }
}
