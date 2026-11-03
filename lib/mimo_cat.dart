import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum Mood { normal, happy, sad, sleep, eat, think, dizzy, listen, dance, yawn, sneeze, purr, wave }

enum Zone { head, belly, feet, ears, nose, tail }

class _Particle {
  final String emoji;
  final double x, y, vx;
  final int born;
  _Particle(this.emoji, this.x, this.y, this.vx, this.born);
}

/// Mimo the teacher cat, drawn entirely with a CustomPainter so the app needs no image assets.
/// Coordinates are in "units" where the cat is 100 units wide.
class MimoCat extends StatefulWidget {
  final Mood mood;
  final bool talking;
  final Color fur;
  final String hat, glass, neck;
  final int reactKey;
  final double earLevel;
  final void Function(Zone) onTap;
  final VoidCallback onDoubleTap;
  final void Function(Zone) onLongPress;
  final void Function(Zone) onPet;
  final VoidCallback onShake;

  const MimoCat({
    super.key,
    required this.mood,
    required this.talking,
    required this.fur,
    this.hat = '',
    this.glass = '',
    this.neck = '',
    this.reactKey = 0,
    this.earLevel = 0,
    this.onTap = _noZone,
    this.onDoubleTap = _noop,
    this.onLongPress = _noZone,
    this.onPet = _noZone,
    this.onShake = _noop,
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

  final ValueNotifier<bool> _blink = ValueNotifier(false);
  final ValueNotifier<Offset> _look = ValueNotifier(Offset.zero);
  final ValueNotifier<int> _fx = ValueNotifier(0); // bump to repaint when particles change
  final List<_Particle> _parts = [];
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
    super.dispose();
  }

  void _burst(String emoji, int n, double nx, double ny) {
    final t = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < n; i++) {
      _parts.add(_Particle(emoji, (nx + _rnd.nextDouble() * 0.2 - 0.1).clamp(0.05, 0.95), ny,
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

  void _panUpdate(DragUpdateDetails d) {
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
          onPanStart: (_) {
            _acc = 0;
            _lastDx = 0;
            _reversals = 0;
          },
          onPanUpdate: _panUpdate,
          child: Stack(children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _CatPainter(
                  mood: widget.mood,
                  talking: widget.talking,
                  fur: widget.fur,
                  hat: widget.hat,
                  glass: widget.glass,
                  neck: widget.neck,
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
        );
      }),
    );
  }
}

class _CatPainter extends CustomPainter {
  final Mood mood;
  final bool talking;
  final Color fur;
  final String hat, glass, neck;
  final double earLevel;
  final Animation<double> breathe, tail, mouth, dance, bounce;
  final ValueNotifier<bool> blink;
  final ValueNotifier<Offset> look;
  final ValueNotifier<int> fx;
  final List<_Particle> parts;

  _CatPainter({
    required this.mood,
    required this.talking,
    required this.fur,
    required this.hat,
    required this.glass,
    required this.neck,
    required this.earLevel,
    required this.breathe,
    required this.tail,
    required this.mouth,
    required this.dance,
    required this.bounce,
    required this.blink,
    required this.look,
    required this.fx,
    required this.parts,
  }) : super(repaint: Listenable.merge([breathe, tail, mouth, dance, bounce, blink, look, fx]));

  @override
  bool shouldRepaint(_CatPainter old) =>
      old.mood != mood || old.talking != talking || old.fur != fur || old.hat != hat ||
      old.glass != glass || old.neck != neck || old.earLevel != earLevel;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 100;
    const top = 10.0; // headroom for hats

    Offset o(num x, num y) => Offset(x * u, (y + top) * u);
    Rect rect(num x, num y, num w, num h) => Rect.fromLTWH(x * u, (y + top) * u, w * u, h * u);
    Paint fill(Color c) => Paint()..color = c;
    Paint line(Color c, num w) => Paint()
      ..color = c
      ..strokeWidth = w * u
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    Path poly(List<List<num>> p) {
      final path = Path()..moveTo(p[0][0] * u, (p[0][1] + top) * u);
      for (var i = 1; i < p.length; i++) {
        path.lineTo(p[i][0] * u, (p[i][1] + top) * u);
      }
      return path..close();
    }

    Path curve(num x1, num y1, num cx, num cy, num x2, num y2) => Path()
      ..moveTo(x1 * u, (y1 + top) * u)
      ..quadraticBezierTo(cx * u, (cy + top) * u, x2 * u, (y2 + top) * u);
    void stroke(Path p, Color c, num w) => canvas.drawPath(p, line(c, w));
    void seg(num x1, num y1, num x2, num y2, Color c, num w) => canvas.drawLine(o(x1, y1), o(x2, y2), line(c, w));
    void oval(Color c, num x, num y, num w, num h) => canvas.drawOval(rect(x, y, w, h), fill(c));
    void dot(Color c, num r, num x, num y) => canvas.drawCircle(o(x, y), r * u, fill(c));
    void ring(Color c, num r, num x, num y, num w) => canvas.drawCircle(o(x, y), r * u, line(c, w));

    final dark = const Color(0xFF3E2723);
    final furD = Color.lerp(fur, Colors.black, 0.2)!;
    final light = Color.lerp(fur, Colors.white, 0.7)!;
    const pink = Color(0xFFF48FB1);
    final sleeping = mood == Mood.sleep;
    final happy = mood == Mood.happy || mood == Mood.purr || mood == Mood.dance;
    final armsUp = mood == Mood.happy || mood == Mood.dance || mood == Mood.wave;
    final squint = mood == Mood.yawn || mood == Mood.sneeze;
    final sad = mood == Mood.sad;
    final t = tail.value * 2 - 1; // -1..1
    final mo = mouth.value;
    final lk = look.value;
    final blinking = blink.value;
    final sway = (dance.value - 0.5) * 2;

    canvas.save();
    if (mood == Mood.dance) {
      canvas.translate(size.width / 2, size.height * 0.9);
      canvas.rotate(sway * 7 * pi / 180);
      canvas.translate(-size.width / 2, -size.height * 0.9 - sway.abs() * 3 * u);
    }

    // ground shadow
    oval(const Color(0x22000000), 20, 111, 60, 7);

    // tail
    stroke(curve(68, 100, 98, 98 + t * 7, 90 + t * 6, 70), fur, 8);

    // body
    final bodyH = 46.0 * (1 + breathe.value * 0.025);
    oval(fur, 23, 112 - bodyH, 54, bodyH);
    oval(light, 35, 112 - bodyH * 0.62, 30, bodyH * 0.58);

    // feet
    oval(furD, 26, 104, 20, 9);
    oval(furD, 54, 104, 20, 9);

    // arms
    if (mood == Mood.dance) {
      seg(29, 82, 14, 62 + t * 5, fur, 8);
    } else {
      seg(29, 82, 19, 98, fur, 8);
    }
    if (armsUp) {
      seg(71, 82, 86, 60 - t * 4, fur, 8);
    } else {
      seg(71, 82, 81, 98, fur, 8);
    }

    // ---- head ----
    final bounceUp = max(0.0, sin(bounce.value * pi * 4)) * (1 - bounce.value);
    final dy = bounceUp * -4 * u + (sleeping ? 3 * u : 0) + (mood == Mood.sneeze ? mo * -3 * u : 0);
    final dx = mood == Mood.purr ? (mo - 0.5) * 1.4 * u : 0.0;
    canvas.save();
    canvas.translate(dx, dy);

    // ears
    final ew = mood == Mood.listen ? (earLevel + mo * 0.5) * 4 : 0.0;
    canvas.drawPath(poly([[21, 38], [20 - ew, 5], [45, 24]]), fill(fur));
    canvas.drawPath(poly([[25, 33], [24 - ew, 12], [40, 25]]), fill(pink));
    canvas.drawPath(poly([[79, 38], [80 + ew, 5], [55, 24]]), fill(fur));
    canvas.drawPath(poly([[75, 33], [76 + ew, 12], [60, 25]]), fill(pink));

    oval(fur, 17, 20, 66, 56);
    for (final sx in [43, 50, 57]) {
      seg(sx, 21.5, sx, 28, furD, 1.8);
    }
    oval(light, 35, 52, 30, 21);

    if (happy) {
      dot(const Color(0x66FF4081), 5, 27, 57);
      dot(const Color(0x66FF4081), 5, 73, 57);
    }

    // eyes
    final closed = blinking || sleeping;
    for (final cx in [37.0, 63.0]) {
      if (sleeping || blinking || squint) {
        stroke(curve(cx - 6, 46, cx, 50, cx + 6, 46), dark, 2.2);
      } else if (happy) {
        stroke(curve(cx - 6, 49, cx, 40, cx + 6, 49), dark, 2.4);
      } else if (mood == Mood.dizzy) {
        dot(Colors.white, 9, cx, 46);
        ring(dark, 7, cx, 46, 1.3);
        ring(dark, 3.8, cx, 46, 1.3);
        dot(dark, 1, cx, 46);
      } else {
        dot(Colors.white, 9, cx, 46);
        ring(furD, 9, cx, 46, 1.2);
        var lx = lk.dx * 3.2;
        var ly = lk.dy * 3.2;
        if (mood == Mood.think) {
          lx = 3;
          ly = -3;
        }
        if (sad) ly += 1.5;
        dot(dark, 4.8, cx + lx, 46 + ly);
        dot(Colors.white, 1.6, cx + lx - 1.6, 46 + ly - 1.8);
      }
    }
    if (sad && !closed) {
      seg(30, 38, 44, 33, dark, 1.8);
      seg(70, 38, 56, 33, dark, 1.8);
      dot(const Color(0xFF4FC3F7), 1.8, 30, 57);
    }

    // glasses
    if (glass == 'round') {
      for (final cx in [37, 63]) {
        dot(const Color(0x2290CAF9), 11, cx, 46);
        ring(const Color(0xFF37474F), 11, cx, 46, 1.7);
      }
      seg(48, 46, 52, 46, const Color(0xFF37474F), 1.7);
    } else if (glass == 'sun') {
      for (final cx in [37, 63]) {
        canvas.drawRRect(RRect.fromRectAndRadius(rect(cx - 12, 38, 24, 17), Radius.circular(7 * u)), fill(const Color(0xF0212121)));
        seg(cx - 7, 41, cx - 3, 41, const Color(0x66FFFFFF), 1.5);
      }
      seg(48, 44, 52, 44, const Color(0xFF212121), 2);
    }

    // nose
    canvas.drawPath(poly([[46, 52.5], [54, 52.5], [50, 57]]), fill(pink));

    // mouth
    final open = talking || mood == Mood.eat;
    if (mood == Mood.yawn) {
      oval(const Color(0xFF5D1F2A), 41, 58, 18, 13 + mo * 3);
      oval(const Color(0xFFEF9A9A), 44, 66 + mo * 3, 12, 4);
    } else if (mood == Mood.sneeze) {
      oval(const Color(0xFF5D1F2A), 44, 59, 12, 9);
    } else if (open) {
      final h = 3 + mo * 8;
      oval(const Color(0xFF5D1F2A), 44, 59, 12, h);
      oval(const Color(0xFFEF9A9A), 46, 59 + h - 3.5, 8, 3.5);
    } else if (sad) {
      stroke(curve(43, 64, 50, 58.5, 57, 64), dark, 1.8);
    } else if (sleeping) {
      seg(47, 61, 53, 61, dark, 1.6);
    } else {
      seg(50, 57, 50, 59, dark, 1.5);
      stroke(curve(50, 59, 46, 64, 41.5, 60.5), dark, 1.7);
      stroke(curve(50, 59, 54, 64, 58.5, 60.5), dark, 1.7);
    }

    // whiskers
    const wk = Color(0x99455A64);
    for (final w in [[-4, -2], [-5, 3], [-4, 8]]) {
      seg(33, 58 + w[1] * 0.5, 10 + w[0], 56 + w[1], wk, 1.1);
      seg(67, 58 + w[1] * 0.5, 90 - w[0], 56 + w[1], wk, 1.1);
    }

    // hats
    switch (hat) {
      case 'cap':
        canvas.drawArc(rect(25, 6, 50, 34), pi, pi, true, fill(const Color(0xFFE53935)));
        canvas.drawRRect(RRect.fromRectAndRadius(rect(44, 21.5, 38, 5), Radius.circular(2.5 * u)), fill(const Color(0xFFB71C1C)));
      case 'grad':
        canvas.drawPath(poly([[34, 17], [66, 17], [64, 28], [36, 28]]), fill(const Color(0xFF37474F)));
        canvas.drawPath(poly([[50, 3], [84, 14], [50, 25], [16, 14]]), fill(const Color(0xFF212121)));
        seg(78, 15, 81, 30, const Color(0xFFFFC107), 1.5);
        dot(const Color(0xFFFFC107), 2.4, 81, 31);
      case 'party':
        canvas.drawPath(poly([[50, -6], [33, 26], [67, 26]]), fill(const Color(0xFFAB47BC)));
        seg(44, 8, 56, 14, const Color(0xFFFFEB3B), 2);
        seg(39, 18, 61, 24, const Color(0xFFFFEB3B), 2);
        dot(const Color(0xFFFFEB3B), 3.6, 50, -6);
      case 'crown':
        canvas.drawPath(poly([[31, 25], [29, 6], [41, 16], [50, 3], [59, 16], [71, 6], [69, 25]]), fill(const Color(0xFFFFC107)));
        dot(const Color(0xFFE53935), 2, 50, 18);
        dot(const Color(0xFF2196F3), 1.6, 38, 20);
        dot(const Color(0xFF4CAF50), 1.6, 62, 20);
    }
    canvas.restore(); // head

    // neckwear
    if (neck == 'bow') {
      canvas.drawPath(poly([[50, 80], [37, 72], [37, 88]]), fill(const Color(0xFFE53935)));
      canvas.drawPath(poly([[50, 80], [63, 72], [63, 88]]), fill(const Color(0xFFE53935)));
      dot(const Color(0xFFB71C1C), 3.4, 50, 80);
    } else if (neck == 'tie') {
      canvas.drawPath(poly([[46, 77], [54, 77], [53, 83], [57, 98], [50, 103], [43, 98], [47, 83]]), fill(const Color(0xFF1E88E5)));
      canvas.drawPath(poly([[45, 76], [55, 76], [50, 80]]), fill(const Color(0xFF1565C0)));
    }
    canvas.restore(); // dance transform

    // floating hearts and sparkles
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final p in parts) {
      final age = ((now - p.born) / 1300).clamp(0.0, 1.0);
      if (age >= 1) continue;
      final tp = TextPainter(
        text: TextSpan(text: p.emoji, style: TextStyle(fontSize: 9 * u)),
        textDirection: TextDirection.ltr,
      )..layout();
      final pos = Offset(p.x * size.width + p.vx * age * 10 * u - tp.width / 2, p.y * size.height - age * 30 * u);
      canvas.saveLayer(pos & tp.size, Paint()..color = Color.fromRGBO(0, 0, 0, 1 - age));
      tp.paint(canvas, pos);
      canvas.restore();
    }
  }
}
