import 'dart:math';

import 'package:flutter/material.dart';

import 'cat_gear.dart';
import 'mimo_cat.dart' show Mood;

class Particle {
  final String emoji;
  final double x, y, vx;
  final int born;
  Particle(this.emoji, this.x, this.y, this.vx, this.born);
}

/// Draws a shaded, furry grey tabby that stands on two legs. Everything is vector, no image assets.
class CatPainter extends CustomPainter {
  final Mood mood;
  final bool talking;
  final Color fur;
  final String hat, glass, neck, body, face;
  final double earLevel;
  final Animation<double> breathe, tail, mouth, dance, bounce;
  final ValueNotifier<bool> blink;
  final ValueNotifier<Offset> look;
  final ValueNotifier<int> fx;
  final List<Particle> parts;

  CatPainter({
    required this.mood,
    required this.talking,
    required this.fur,
    required this.hat,
    required this.glass,
    required this.neck,
    required this.body,
    required this.face,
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
  bool shouldRepaint(CatPainter old) =>
      old.mood != mood || old.talking != talking || old.fur != fur || old.hat != hat || old.glass != glass ||
      old.neck != neck || old.body != body || old.face != face || old.earLevel != earLevel;

  /// Short hair strokes clipped to [clip] so flat shapes look furry.
  void _fuzz(Pen p, Path clip, Rect area, Color c, int n, int seed, {double len = 2.6, double angle = pi / 2}) {
    // Hundreds of tiny strokes are invisible when the cat is small (he is a little pet on the home
    // screen), so skip them there to keep every frame cheap.
    if (p.u * 100 < 160) return;
    final r = Random(seed);
    final paint = Paint()
      ..strokeWidth = 0.45 * p.u
      ..strokeCap = StrokeCap.round;
    p.canvas.save();
    p.canvas.clipPath(clip);
    for (var i = 0; i < n; i++) {
      final x = area.left + r.nextDouble() * area.width;
      final y = area.top + r.nextDouble() * area.height;
      final a = angle + (r.nextDouble() - 0.5) * 1.0;
      paint.color = c.withValues(alpha: 0.10 + r.nextDouble() * 0.2);
      p.canvas.drawLine(Offset(x, y), Offset(x + cos(a) * len * p.u, y + sin(a) * len * p.u), paint);
    }
    p.canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 100;
    final p = Pen(canvas, u);

    const dark = Color(0xFF241713);
    final furD = Color.lerp(fur, Colors.black, 0.42)!;
    final furM = Color.lerp(fur, Colors.black, 0.18)!;
    final furL = Color.lerp(fur, Colors.white, 0.22)!;
    final light = Color.lerp(fur, Colors.white, 0.78)!;
    final stripe = furD.withValues(alpha: 0.62);

    final sleeping = mood == Mood.sleep;
    final happy = mood == Mood.happy || mood == Mood.purr || mood == Mood.dance;
    final armsUp = mood == Mood.happy || mood == Mood.dance || mood == Mood.wave;
    final squint = mood == Mood.yawn || mood == Mood.sneeze;
    final sad = mood == Mood.sad;
    final angry = mood == Mood.angry;
    final surprised = mood == Mood.surprised;
    final t = tail.value * 2 - 1;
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

    // ---- ground shadow
    p.oval(const Color(0x1E000000), 14, 108, 72, 12);
    p.oval(const Color(0x2E000000), 22, 110, 56, 8);

    // ---- tail: thick, striped, curling up behind the body
    final tailPath = p.curve(66, 104, 99, 100 + t * 6, 90 + t * 7, 66);
    p.stroke(tailPath, furD, 10.4);
    p.stroke(tailPath, fur, 8.6);
    p.stroke(tailPath, furL.withValues(alpha: 0.5), 3);
    for (final m in tailPath.computeMetrics()) {
      for (var i = 1; i < 7; i++) {
        final tg = m.getTangentForOffset(m.length * i / 7.5);
        if (tg == null) continue;
        final n = Offset(-tg.vector.dy, tg.vector.dx);
        final d = n / n.distance * 4.1 * u;
        canvas.drawLine(tg.position - d, tg.position + d, p.line(stripe, 1.7));
      }
      final tip = m.getTangentForOffset(m.length);
      if (tip != null) canvas.drawCircle(tip.position, 4.3 * u, p.fill(furD));
    }

    if (body.isNotEmpty) Wardrobe.bodyBack(p, body);

    // ---- torso (pear shaped, slimmer than the head)
    final torso = p.svg('M35 72 C26 84 23 100 29 110 L71 110 C77 100 74 84 65 72 Z');
    canvas.save();
    canvas.translate(50 * u, (112 + Pen.top) * u);
    canvas.scale(1, 1 + breathe.value * 0.022);
    canvas.translate(-50 * u, -(112 + Pen.top) * u);
    canvas.drawPath(
      torso,
      Paint()..shader = p.linear(23, 80, 77, 80, [furD, fur, furL, fur, furD], const [0, 0.28, 0.5, 0.72, 1]),
    );
    final belly = Path()..addOval(p.rect(34, 78, 32, 33));
    canvas.drawPath(belly, Paint()..shader = p.radial(50, 92, 20, [light, Color.lerp(light, fur, 0.55)!], const [0.35, 1]));
    canvas.save();
    canvas.clipPath(torso);
    for (var i = 0; i < 5; i++) {
      final y = 76.0 + i * 7.5;
      p.stroke(p.curve(22, y, 28, y + 3, 35, y + 1.5), stripe, 2.3);
      p.stroke(p.curve(78, y, 72, y + 3, 65, y + 1.5), stripe, 2.3);
    }
    canvas.restore();
    _fuzz(p, torso, p.rect(22, 72, 56, 40), furD, 160, 11);
    _fuzz(p, torso, p.rect(22, 72, 56, 40), furL, 120, 12);
    if (body.isNotEmpty) Wardrobe.bodyFront(p, body, torso);
    canvas.restore();

    // ---- feet
    for (final fx0 in [24.0, 54.0]) {
      final foot = Path()..addOval(p.rect(fx0, 103, 22, 11));
      canvas.drawPath(foot, Paint()..shader = p.radial(fx0 + 11, 106, 13, [furL, fur, furD], const [0, 0.55, 1]));
      for (var k = 0; k < 3; k++) {
        p.seg(fx0 + 6 + k * 5, 110, fx0 + 6.4 + k * 5, 113, furD.withValues(alpha: 0.7), 0.9);
      }
    }

    // ---- arms
    void arm(double sx, double sy, double ex, double ey) {
      p.seg(sx, sy, ex, ey, furD, 9);
      p.seg(sx, sy, ex, ey, fur, 7.4);
      p.seg(sx - (sx > 50 ? 1.2 : -1.2), sy, ex, ey - 0, furL.withValues(alpha: 0.35), 2.6);
      p.dot(light, 4.6, ex, ey);
      p.ring(furD.withValues(alpha: 0.5), 4.6, ex, ey, 0.6);
      p.seg(ex - 1.5, ey + 1.5, ex - 1.5, ey + 4, furD.withValues(alpha: 0.6), 0.7);
      p.seg(ex + 1.5, ey + 1.5, ex + 1.5, ey + 4, furD.withValues(alpha: 0.6), 0.7);
      for (final k in [0.35, 0.6]) {
        final x = sx + (ex - sx) * k, y = sy + (ey - sy) * k;
        p.seg(x - 3.4, y, x + 3.4, y + 0.6, stripe, 1.4);
      }
    }

    if (mood == Mood.dance) {
      arm(30, 80, 14, 62 + t * 5);
    } else {
      arm(30, 80, 21, 100);
    }
    if (armsUp) {
      arm(70, 80, 86, 60 - t * 4);
    } else {
      arm(70, 80, 79, 100);
    }

    // ---- head
    final bounceUp = max(0.0, sin(bounce.value * pi * 4)) * (1 - bounce.value);
    final dy = bounceUp * -4 * u + (sleeping ? 3 * u : 0) + (mood == Mood.sneeze ? mo * -3 * u : 0);
    final dx = mood == Mood.purr ? (mo - 0.5) * 1.4 * u : 0.0;
    canvas.save();
    canvas.translate(dx, dy);

    // ears (outer fur, inner pink with white fluff)
    final ew = mood == Mood.listen ? (earLevel + mo * 0.5) * 4 : 0.0;
    for (final left in [true, false]) {
      final s = left ? 1.0 : -1.0;
      double x(double v) => left ? v : 100 - v;
      final outer = p.svg('M ${x(21)} 42 Q ${x(14)} 18 ${x(20 - ew * s)} 4 Q ${x(35)} 9 ${x(48)} 26 Z');
      canvas.drawPath(outer, Paint()..shader = p.linear(x(20), 4, x(34), 34, [furD, fur]));
      canvas.drawPath(outer, p.line(furD, 1.0));
      final inner = p.svg('M ${x(26)} 36 Q ${x(21)} 20 ${x(24 - ew * s)} 11 Q ${x(35)} 16 ${x(43)} 28 Z');
      canvas.drawPath(inner, Paint()..shader = p.linear(x(24), 12, x(36), 34, [const Color(0xFFD98494), const Color(0xFFF6C3CE)]));
      for (var k = 0; k < 4; k++) {
        p.seg(x(30 + k * 3), 33 - k * 2, x(34 + k * 2.4), 27 - k * 1.2, Colors.white.withValues(alpha: 0.7), 0.8);
      }
    }

    // cheek tufts
    final tuftFill = Paint()..shader = p.radial(50, 55, 42, [fur, furM]);
    canvas.drawPath(p.svg('M20 50 L8 57 L16 59 L9 67 L24 65 Z'), tuftFill);
    canvas.drawPath(p.svg('M80 50 L92 57 L84 59 L91 67 L76 65 Z'), tuftFill);

    // head shape with soft lighting
    final head = Path()..addOval(p.rect(17, 20, 66, 56));
    canvas.drawPath(
      head,
      Paint()..shader = p.radial(46, 36, 46, [furL, fur, furM, furD.withValues(alpha: 0.9)], const [0, 0.5, 0.85, 1]),
    );
    _fuzz(p, head, p.rect(17, 20, 66, 56), furD, 220, 21, len: 2.2);
    _fuzz(p, head, p.rect(17, 20, 66, 56), furL, 160, 22, len: 2.2);

    // tabby forehead and cheek stripes
    p.stroke(p.curve(50, 21, 50, 26, 50, 33), stripe, 2.3);
    p.stroke(p.curve(43, 22, 44, 27, 46.5, 31), stripe, 1.9);
    p.stroke(p.curve(57, 22, 56, 27, 53.5, 31), stripe, 1.9);
    p.stroke(p.curve(36, 25, 38, 28, 41, 30), stripe, 1.5);
    p.stroke(p.curve(64, 25, 62, 28, 59, 30), stripe, 1.5);
    for (final y in [45.0, 51.0, 57.0]) {
      p.stroke(p.curve(17.5, y, 23, y + 0.8, 28, y), stripe, 1.6);
      p.stroke(p.curve(82.5, y, 77, y + 0.8, 72, y), stripe, 1.6);
    }

    // muzzle and chin (lighter fur)
    final muzzle = Path()..addOval(p.rect(34, 52, 32, 23));
    canvas.drawPath(muzzle, Paint()..shader = p.radial(50, 60, 18, [light, Color.lerp(light, fur, 0.5)!], const [0.4, 1]));
    for (final d in [[40.5, 58.5], [43, 61.5], [39, 62], [59.5, 58.5], [57, 61.5], [61, 62]]) {
      p.dot(furD.withValues(alpha: 0.55), 0.5, d[0], d[1]);
    }

    if (happy) {
      p.dot(const Color(0x55FF4081), 5, 27, 58);
      p.dot(const Color(0x55FF4081), 5, 73, 58);
    }

    // ---- eyes: big glossy green eyes
    final closed = blinking || sleeping;
    for (final cx in [37.0, 63.0]) {
      if (sleeping || blinking || squint) {
        p.stroke(p.curve(cx - 7, 46, cx, 50.5, cx + 7, 46), dark, 2.2);
        for (var k = -1; k <= 1; k++) {
          p.seg(cx + k * 4, 48.6, cx + k * 5, 51.2, dark, 0.8);
        }
      } else if (happy) {
        p.stroke(p.curve(cx - 7, 49, cx, 39.5, cx + 7, 49), dark, 2.6);
      } else {
        p.dot(furD.withValues(alpha: 0.35), 10.8, cx, 46.4);
        canvas.drawCircle(
          p.o(cx, 46),
          9.2 * u,
          Paint()..shader = p.radial(cx - 1, 43, 11, const [Colors.white, Color(0xFFE3EBE3), Color(0xFFB8C4B8)], const [0, 0.7, 1]),
        );
        if (mood == Mood.dizzy) {
          p.ring(dark, 7, cx, 46, 1.2);
          p.ring(dark, 4, cx, 46, 1.2);
          p.dot(dark, 1, cx, 46);
        } else {
          var lx = lk.dx * 3.0, ly = lk.dy * 3.0;
          if (mood == Mood.think) {
            lx = 3;
            ly = -3;
          }
          if (sad) ly += 1.5;
          final ix = cx + lx, iy = 46 + ly;
          canvas.drawCircle(
            p.o(ix, iy),
            6.1 * u,
            Paint()..shader = p.radial(ix, iy - 1, 6.4, const [Color(0xFFC6F25C), Color(0xFF63A82A), Color(0xFF1E5E1A)], const [0, 0.62, 1]),
          );
          p.ring(const Color(0xFF184D14), 6.1, ix, iy, 0.7);
          p.oval(const Color(0xFF050505), ix - 2.2, iy - 3.5, 4.4, 7, );
          p.dot(Colors.white, 1.9, ix - 2.3, iy - 2.8);
          p.dot(const Color(0xAAFFFFFF), 0.9, ix + 2.2, iy + 2.2);
        }
        // upper lid shadow and liner
        canvas.drawArc(Rect.fromCircle(center: p.o(cx, 46), radius: 9.3 * u), pi * 1.04, pi * 0.92, false, p.line(furD, 2.0));
        canvas.drawArc(Rect.fromCircle(center: p.o(cx, 46), radius: 9.3 * u), pi * 0.15, pi * 0.7, false, p.line(furD.withValues(alpha: 0.4), 0.9));
      }
    }
    if (angry && !closed) {
      // brows slanting down to the nose, and a red anger mark
      p.seg(27, 33, 44, 39.5, dark, 2.8);
      p.seg(73, 33, 56, 39.5, dark, 2.8);
      for (var i = 0; i < 4; i++) {
        final a = i * pi / 2;
        p.seg(80 + cos(a) * 2, 22 + sin(a) * 2, 80 + cos(a) * 5, 22 + sin(a) * 5, const Color(0xFFE53935), 1.8);
      }
    }
    if (surprised && !closed) {
      p.stroke(p.curve(29, 33, 37, 28, 45, 33), dark, 1.8);
      p.stroke(p.curve(55, 33, 63, 28, 71, 33), dark, 1.8);
    }
    if (sad && !closed) {
      p.seg(29, 37, 44, 32, furD, 2);
      p.seg(71, 37, 56, 32, furD, 2);
      p.dot(const Color(0xCC4FC3F7), 1.8, 30, 58);
    }

    if (glass.isNotEmpty) Wardrobe.glass(p, glass);

    // ---- nose
    final nose = p.svg('M45.2 52.6 Q50 50.6 54.8 52.6 Q54.2 56.6 50 58.8 Q45.8 56.6 45.2 52.6 Z');
    canvas.drawPath(nose, Paint()..shader = p.radial(48.5, 53, 7, const [Color(0xFFFAC9D6), Color(0xFFE5708F)]));
    canvas.drawPath(nose, p.line(const Color(0xFFB04A66), 0.5));
    p.oval(const Color(0x99FFFFFF), 46.6, 52.4, 3.6, 1.3);

    // ---- mouth
    final open = talking || mood == Mood.eat;
    if (mood == Mood.yawn) {
      p.oval(const Color(0xFF4A151F), 41, 60, 18, 13 + mo * 3);
      p.oval(const Color(0xFFE57373), 44, 68 + mo * 3, 12, 4);
    } else if (mood == Mood.sneeze) {
      p.oval(const Color(0xFF4A151F), 44, 61, 12, 9);
    } else if (open) {
      final h = 3 + mo * 8;
      p.oval(const Color(0xFF4A151F), 43.5, 60, 13, h);
      p.oval(const Color(0xFFE57373), 46, 60 + h - 3.8, 8, 3.8);
      p.canvas.drawPath(p.poly([[45, 60.2], [47.4, 60.2], [46.2, 62.2]]), p.fill(Colors.white));
      p.canvas.drawPath(p.poly([[52.6, 60.2], [55, 60.2], [53.8, 62.2]]), p.fill(Colors.white));
    } else if (surprised) {
      p.oval(const Color(0xFF4A151F), 45.5, 60, 9, 10);
    } else if (sad || angry) {
      p.stroke(p.curve(43, 66, 50, 60.5, 57, 66), dark, angry ? 2.2 : 1.7);
    } else if (sleeping) {
      p.seg(47, 62, 53, 62, dark, 1.5);
    } else {
      p.seg(50, 58.8, 50, 61, dark, 1.2);
      p.stroke(p.curve(50, 61, 46, 65, 41.5, 61.6), dark, 1.5);
      p.stroke(p.curve(50, 61, 54, 65, 58.5, 61.6), dark, 1.5);
    }

    if (face.isNotEmpty) Wardrobe.face(p, face, talking: open);

    // ---- whiskers
    final wk = const Color(0xFF2B2B2B).withValues(alpha: 0.55);
    for (var i = 0; i < 3; i++) {
      p.stroke(p.curve(37, 59 + i * 2.4, 22, 54 + i * 6, 3, 55 + i * 8.5 - (i == 0 ? 3 : 0)), wk, 0.65);
      p.stroke(p.curve(63, 59 + i * 2.4, 78, 54 + i * 6, 97, 55 + i * 8.5 - (i == 0 ? 3 : 0)), wk, 0.65);
    }

    if (hat.isNotEmpty) Wardrobe.hat(p, hat);
    canvas.restore(); // head

    if (neck.isNotEmpty) Wardrobe.neck(p, neck);
    canvas.restore(); // dance transform

    // ---- floating hearts and sparkles
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final pt in parts) {
      final age = ((now - pt.born) / 1300).clamp(0.0, 1.0);
      if (age >= 1) continue;
      final tp = TextPainter(
        text: TextSpan(text: pt.emoji, style: TextStyle(fontSize: 9 * u)),
        textDirection: TextDirection.ltr,
      )..layout();
      final pos = Offset(pt.x * size.width + pt.vx * age * 10 * u - tp.width / 2, pt.y * size.height - age * 30 * u);
      canvas.saveLayer(pos & tp.size, Paint()..color = Color.fromRGBO(0, 0, 0, 1 - age));
      tp.paint(canvas, pos);
      canvas.restore();
    }
  }
}
