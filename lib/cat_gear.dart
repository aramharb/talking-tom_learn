import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Drawing helper in "cat units": the cat is 100 units wide with [top] units of headroom for hats.
class Pen {
  final Canvas canvas;
  final double u;
  static const top = 10.0;
  Pen(this.canvas, this.u);

  Offset o(num x, num y) => Offset(x * u, (y + top) * u);
  Rect rect(num x, num y, num w, num h) => Rect.fromLTWH(x * u, (y + top) * u, w * u, h * u);
  Paint fill(Color c) => Paint()..color = c;
  Paint line(Color c, num w) => Paint()
    ..color = c
    ..strokeWidth = w * u
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;

  /// Tiny SVG-like path parser: absolute M, L, Q, C and Z commands in cat units.
  Path svg(String d) {
    final path = Path();
    final t = d.replaceAllMapped(RegExp(r'([MLCQZ])'), (m) => ' ${m[1]} ').trim().split(RegExp(r'[\s,]+'));
    var i = 0;
    Offset pt() {
      final x = double.parse(t[i++]);
      final y = double.parse(t[i++]);
      return o(x, y);
    }

    while (i < t.length) {
      final c = t[i++];
      switch (c) {
        case 'M':
          final a = pt();
          path.moveTo(a.dx, a.dy);
        case 'L':
          final a = pt();
          path.lineTo(a.dx, a.dy);
        case 'Q':
          final a = pt();
          final b = pt();
          path.quadraticBezierTo(a.dx, a.dy, b.dx, b.dy);
        case 'C':
          final a = pt();
          final b = pt();
          final e = pt();
          path.cubicTo(a.dx, a.dy, b.dx, b.dy, e.dx, e.dy);
        case 'Z':
          path.close();
      }
    }
    return path;
  }

  Path poly(List<List<num>> p) {
    final path = Path()..moveTo(o(p[0][0], p[0][1]).dx, o(p[0][0], p[0][1]).dy);
    for (var i = 1; i < p.length; i++) {
      final a = o(p[i][0], p[i][1]);
      path.lineTo(a.dx, a.dy);
    }
    return path..close();
  }

  Path curve(num x1, num y1, num cx, num cy, num x2, num y2) => svg('M $x1 $y1 Q $cx $cy $x2 $y2');

  void stroke(Path path, Color c, num w) => canvas.drawPath(path, line(c, w));
  void seg(num x1, num y1, num x2, num y2, Color c, num w) => canvas.drawLine(o(x1, y1), o(x2, y2), line(c, w));
  void oval(Color c, num x, num y, num w, num h) => canvas.drawOval(rect(x, y, w, h), fill(c));
  void dot(Color c, num r, num x, num y) => canvas.drawCircle(o(x, y), r * u, fill(c));
  void ring(Color c, num r, num x, num y, num w) => canvas.drawCircle(o(x, y), r * u, line(c, w));
  void rrect(Color c, num x, num y, num w, num h, num r) =>
      canvas.drawRRect(RRect.fromRectAndRadius(rect(x, y, w, h), Radius.circular(r * u)), fill(c));
  void arc(Color c, num x, num y, num w, num h, double start, double sweep, {bool close = true}) =>
      canvas.drawArc(rect(x, y, w, h), start, sweep, close, fill(c));

  // Flutter needs explicit stops for anything but 2 colors, so spread them evenly when omitted.
  static List<double>? _stops(List<Color> colors, List<double>? stops) =>
      stops ?? (colors.length == 2 ? null : [for (var i = 0; i < colors.length; i++) i / (colors.length - 1)]);

  ui.Gradient radial(num cx, num cy, num r, List<Color> colors, [List<double>? stops]) =>
      ui.Gradient.radial(o(cx, cy), r * u, colors, _stops(colors, stops));
  ui.Gradient linear(num x1, num y1, num x2, num y2, List<Color> colors, [List<double>? stops]) =>
      ui.Gradient.linear(o(x1, y1), o(x2, y2), colors, _stops(colors, stops));

  void text(String s, num cx, num cy, num size, Color c, {bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(fontSize: size * u, color: c, fontWeight: bold ? FontWeight.w900 : FontWeight.normal, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, o(cx, cy) - Offset(tp.width / 2, tp.height / 2));
  }

  Path star(num cx, num cy, num big, num small) {
    final pts = <List<num>>[];
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? big : small;
      final a = -pi / 2 + i * pi / 5;
      pts.add([cx + cos(a) * r, cy + sin(a) * r]);
    }
    return poly(pts);
  }
}

/// One entry in the closet.
class Gear {
  final String id, slot, name, emoji;
  const Gear(this.id, this.slot, this.name, this.emoji);
}

/// The whole wardrobe. Everything here is free to wear.
class Wardrobe {
  static const slots = [
    ['hat', '🎩 Hats'],
    ['glass', '🕶️ Eyes'],
    ['face', '👃 Face'],
    ['neck', '🎀 Neck'],
    ['body', '👕 Outfits'],
    ['fur', '🎨 Fur'],
  ];

  static const items = [
    Gear('cap', 'hat', 'Red Cap', '🧢'),
    Gear('party', 'hat', 'Party Hat', '🎉'),
    Gear('grad', 'hat', 'Graduation Cap', '🎓'),
    Gear('crown', 'hat', 'Golden Crown', '👑'),
    Gear('chef', 'hat', 'Chef Hat', '👨‍🍳'),
    Gear('cowboy', 'hat', 'Cowboy Hat', '🤠'),
    Gear('wizard', 'hat', 'Wizard Hat', '🧙'),
    Gear('tophat', 'hat', 'Top Hat', '🎩'),
    Gear('cone', 'hat', 'Traffic Cone', '🚧'),
    Gear('prop', 'hat', 'Propeller Beanie', '🚁'),
    Gear('bunny', 'hat', 'Bunny Ears', '🐰'),
    Gear('viking', 'hat', 'Viking Helmet', '⚔️'),
    Gear('santa', 'hat', 'Santa Hat', '🎅'),
    Gear('pizza', 'hat', 'Pizza Slice', '🍕'),
    Gear('flower', 'hat', 'Daisy', '🌼'),
    Gear('unicorn', 'hat', 'Unicorn Horn', '🦄'),
    Gear('pirate', 'hat', 'Pirate Hat', '🏴‍☠️'),
    Gear('round', 'glass', 'Smart Glasses', '🤓'),
    Gear('sun', 'glass', 'Sunglasses', '😎'),
    Gear('heart', 'glass', 'Heart Glasses', '😍'),
    Gear('star', 'glass', 'Star Shades', '🤩'),
    Gear('3d', 'glass', '3D Glasses', '🎬'),
    Gear('monocle', 'glass', 'Fancy Monocle', '🧐'),
    Gear('goggles', 'glass', 'Ski Goggles', '🥽'),
    Gear('patch', 'glass', 'Pirate Eyepatch', '🦜'),
    Gear('stache', 'face', 'Big Mustache', '🥸'),
    Gear('clown', 'face', 'Clown Nose', '🤡'),
    Gear('fangs', 'face', 'Vampire Fangs', '🧛'),
    Gear('beard', 'face', 'Goatee', '🧔'),
    Gear('tongue', 'face', 'Silly Tongue', '😛'),
    Gear('bow', 'neck', 'Red Bow', '🎀'),
    Gear('tie', 'neck', 'Blue Tie', '👔'),
    Gear('scarf', 'neck', 'Winter Scarf', '🧣'),
    Gear('chain', 'neck', 'Gold Chain', '💰'),
    Gear('lei', 'neck', 'Flower Lei', '🌺'),
    Gear('collar', 'neck', 'Bell Collar', '🔔'),
    Gear('bib', 'neck', 'Baby Bib', '🍼'),
    Gear('medal', 'neck', 'Gold Medal', '🥇'),
    Gear('tux', 'body', 'Fancy Tuxedo', '🤵'),
    Gear('hoodie', 'body', 'Purple Hoodie', '🧥'),
    Gear('hawaii', 'body', 'Hawaiian Shirt', '🌴'),
    Gear('hero', 'body', 'Super Cape', '🦸'),
    Gear('tutu', 'body', 'Ballet Tutu', '🩰'),
    Gear('sailor', 'body', 'Sailor Shirt', '⚓'),
    Gear('hotdog', 'body', 'Hot Dog Costume', '🌭'),
    Gear('ring', 'body', 'Swim Ring', '🛟'),
    Gear('diaper', 'body', 'Baby Diaper', '👶'),
  ];

  // ------------------------------------------------------------------ hats
  static void hat(Pen p, String id) {
    switch (id) {
      case 'cap':
        p.arc(const Color(0xFFE53935), 25, 6, 50, 34, pi, pi);
        p.rrect(const Color(0xFFB71C1C), 44, 21.5, 38, 5, 2.5);
        p.dot(const Color(0xFFB71C1C), 2, 50, 6.5);
      case 'grad':
        p.canvas.drawPath(p.poly([[34, 17], [66, 17], [64, 28], [36, 28]]), p.fill(const Color(0xFF37474F)));
        p.canvas.drawPath(p.poly([[50, 3], [84, 14], [50, 25], [16, 14]]), p.fill(const Color(0xFF212121)));
        p.seg(78, 15, 81, 30, const Color(0xFFFFC107), 1.5);
        p.dot(const Color(0xFFFFC107), 2.4, 81, 31);
      case 'party':
        p.canvas.drawPath(p.poly([[50, -6], [33, 26], [67, 26]]), p.fill(const Color(0xFFAB47BC)));
        p.seg(44, 8, 56, 14, const Color(0xFFFFEB3B), 2);
        p.seg(39, 18, 61, 24, const Color(0xFFFFEB3B), 2);
        p.dot(const Color(0xFFFFEB3B), 3.6, 50, -6);
      case 'crown':
        p.canvas.drawPath(p.poly([[31, 25], [29, 6], [41, 16], [50, 3], [59, 16], [71, 6], [69, 25]]), p.fill(const Color(0xFFFFC107)));
        p.rrect(const Color(0xFFFFA000), 31, 21, 38, 4, 1);
        p.dot(const Color(0xFFE53935), 2, 50, 18);
        p.dot(const Color(0xFF2196F3), 1.6, 38, 20);
        p.dot(const Color(0xFF4CAF50), 1.6, 62, 20);
      case 'chef':
        for (final d in [[35, 12], [50, 7], [65, 12]]) {
          p.dot(const Color(0xFFCFD8DC), 9.4, d[0], d[1]);
        }
        for (final d in [[35, 12], [50, 7], [65, 12]]) {
          p.dot(Colors.white, 8.6, d[0], d[1]);
        }
        p.rrect(Colors.white, 33, 12, 34, 13, 2);
        p.rrect(const Color(0xFFECEFF1), 33, 22, 34, 4, 1);
      case 'cowboy':
        p.canvas.drawPath(p.svg('M10 22 Q16 30 50 28 Q84 30 90 22 Q80 16 50 18 Q20 16 10 22 Z'), p.fill(const Color(0xFF6D4C41)));
        p.canvas.drawPath(p.svg('M32 20 Q30 2 40 4 Q50 9 60 4 Q70 2 68 20 Z'), p.fill(const Color(0xFF8D6E63)));
        p.rrect(const Color(0xFF3E2723), 32, 15, 36, 4, 1);
        p.dot(const Color(0xFFFFC107), 2, 50, 17);
      case 'wizard':
        p.canvas.drawPath(p.svg('M50 -16 Q54 6 72 24 L28 24 Q44 8 50 -16 Z'), p.fill(const Color(0xFF5E35B1)));
        p.oval(const Color(0xFF4527A0), 20, 19, 60, 9);
        p.canvas.drawPath(p.star(46, 8, 3.2, 1.4), p.fill(const Color(0xFFFFEB3B)));
        p.canvas.drawPath(p.star(56, 17, 2.6, 1.1), p.fill(const Color(0xFFFFEB3B)));
      case 'tophat':
        p.oval(const Color(0xFF212121), 24, 18, 52, 9);
        p.rrect(const Color(0xFF2B2B2B), 34, -8, 32, 28, 3);
        p.rrect(const Color(0xFFC62828), 34, 13, 32, 5, 0.5);
      case 'cone':
        p.oval(const Color(0xFFE65100), 30, 21, 40, 7);
        p.canvas.drawPath(p.poly([[50, -10], [35, 24], [65, 24]]), p.fill(const Color(0xFFFF6D00)));
        p.canvas.drawPath(p.poly([[45.4, 0], [54.6, 0], [57.4, 8], [42.6, 8]]), p.fill(Colors.white));
        p.canvas.drawPath(p.poly([[41.5, 12], [58.5, 12], [61, 18], [39, 18]]), p.fill(Colors.white));
      case 'prop':
        p.arc(const Color(0xFF1E88E5), 27, 6, 46, 38, pi, pi);
        p.arc(const Color(0xFFE53935), 27, 6, 46, 38, pi * 1.35, pi * 0.3);
        p.arc(const Color(0xFFFFEB3B), 27, 6, 46, 38, pi * 1.65, pi * 0.3);
        p.seg(50, 6, 50, 2, const Color(0xFF607D8B), 1.4);
        final a = cos(DateTime.now().millisecondsSinceEpoch / 55.0);
        p.seg(50 - 15 * a, 2, 50 + 15 * a, 2, const Color(0xFFE53935), 2.6);
        p.dot(const Color(0xFF455A64), 1.8, 50, 2);
      case 'bunny':
        for (final x in [27.0, 59.0]) {
          p.oval(const Color(0xFFE0E0E0), x - 0.8, -26, 15.6, 40);
          p.oval(Colors.white, x, -25, 14, 38);
          p.oval(const Color(0xFFF8BBD0), x + 3, -18, 8, 28);
        }
      case 'viking':
        p.canvas.drawPath(p.svg('M27 20 C26 -4 74 -4 73 20 Z'), p.fill(const Color(0xFF90A4AE)));
        p.rrect(const Color(0xFF607D8B), 26, 19, 48, 5, 1);
        p.seg(50, 3, 50, 19, const Color(0xFF78909C), 2);
        p.canvas.drawPath(p.svg('M28 20 Q12 22 8 4 Q18 16 28 12 Z'), p.fill(const Color(0xFFFFF3D6)));
        p.canvas.drawPath(p.svg('M72 20 Q88 22 92 4 Q82 16 72 12 Z'), p.fill(const Color(0xFFFFF3D6)));
      case 'santa':
        p.canvas.drawPath(p.svg('M29 24 Q30 0 62 -4 Q76 8 71 24 Z'), p.fill(const Color(0xFFD32F2F)));
        p.rrect(Colors.white, 27, 19, 46, 8, 4);
        p.dot(Colors.white, 5, 63, -4);
      case 'pizza':
        p.canvas.drawPath(p.poly([[50, -10], [29, 23], [71, 23]]), p.fill(const Color(0xFFFFCA28)));
        p.canvas.drawPath(p.poly([[50, -10], [37, 11], [63, 11]]), p.fill(const Color(0x33E65100)));
        p.rrect(const Color(0xFFD7A25E), 28, 22, 44, 5, 2.5);
        p.dot(const Color(0xFFC62828), 3.2, 50, 8);
        p.dot(const Color(0xFFC62828), 3.2, 43, 17);
        p.dot(const Color(0xFFC62828), 3.2, 58, 17);
        p.dot(const Color(0xFF2E7D32), 1, 50, 14);
      case 'flower':
        for (var i = 0; i < 6; i++) {
          final a = i * pi / 3;
          p.dot(Colors.white, 4, 68 + cos(a) * 5.4, 22 + sin(a) * 5.4);
        }
        p.dot(const Color(0xFFFFC107), 3.4, 68, 22);
      case 'unicorn':
        p.canvas.drawPath(
          p.poly([[50, -14], [45, 22], [55, 22]]),
          Paint()..shader = p.linear(50, -14, 50, 22, const [Color(0xFFFFF59D), Color(0xFFF48FB1)]),
        );
        for (final y in [-2.0, 5.0, 12.0]) {
          p.seg(47.6 + (y + 2) * 0.1, y + 3, 52.4 - (y + 2) * 0.1, y, Colors.white, 1);
        }
        p.dot(const Color(0xFFF48FB1), 3.2, 36, 21);
        p.dot(const Color(0xFF81D4FA), 3.2, 64, 21);
      case 'pirate':
        p.canvas.drawPath(p.svg('M12 24 Q20 -4 50 -6 Q80 -4 88 24 Q50 14 12 24 Z'), p.fill(const Color(0xFF212121)));
        p.dot(Colors.white, 4.2, 50, 8);
        p.dot(const Color(0xFF212121), 1, 48.6, 7.5);
        p.dot(const Color(0xFF212121), 1, 51.4, 7.5);
        p.seg(43, 13, 57, 19, Colors.white, 1.3);
        p.seg(57, 13, 43, 19, Colors.white, 1.3);
    }
  }

  // --------------------------------------------------------------- glasses
  static void glass(Pen p, String id) {
    switch (id) {
      case 'round':
        for (final cx in [37, 63]) {
          p.dot(const Color(0x2290CAF9), 11, cx, 46);
          p.ring(const Color(0xFF37474F), 11, cx, 46, 1.7);
          p.seg(cx - 6, 41, cx - 3, 38.5, const Color(0x88FFFFFF), 1.2);
        }
        p.seg(48, 46, 52, 46, const Color(0xFF37474F), 1.7);
      case 'sun':
        for (final cx in [37, 63]) {
          p.canvas.drawRRect(
            RRect.fromRectAndRadius(p.rect(cx - 12, 38, 24, 17), Radius.circular(7 * p.u)),
            Paint()..shader = p.linear(cx, 38, cx, 55, const [Color(0xFF424242), Color(0xFF0B0B0B)]),
          );
          p.seg(cx - 7, 41, cx - 3, 41, const Color(0x77FFFFFF), 1.5);
        }
        p.seg(48, 44, 52, 44, const Color(0xFF212121), 2);
      case 'heart':
        for (final cx in [37.0, 63.0]) {
          p.dot(const Color(0xFFE91E63), 5.3, cx - 4.7, 43);
          p.dot(const Color(0xFFE91E63), 5.3, cx + 4.7, 43);
          p.canvas.drawPath(p.poly([[cx - 9.6, 45], [cx + 9.6, 45], [cx, 57.5]]), p.fill(const Color(0xFFE91E63)));
          p.dot(const Color(0x88FFFFFF), 1.4, cx - 5.5, 41.5);
        }
        p.seg(46, 44, 54, 44, const Color(0xFFAD1457), 1.8);
      case 'star':
        for (final cx in [37.0, 63.0]) {
          p.canvas.drawPath(p.star(cx, 46, 13, 6), p.fill(const Color(0xDDFFC107)));
          p.canvas.drawPath(p.star(cx, 46, 13, 6), p.line(const Color(0xFFFF8F00), 1.2));
        }
      case '3d':
        for (final e in [[37.0, const Color(0xAAF44336)], [63.0, const Color(0xAA00BCD4)]]) {
          final cx = e[0] as double;
          final rr = RRect.fromRectAndRadius(p.rect(cx - 11.5, 38, 23, 17), Radius.circular(2 * p.u));
          p.canvas.drawRRect(rr, p.fill(e[1] as Color));
          p.canvas.drawRRect(rr, p.line(const Color(0xFFFFFFFF), 2.4));
          p.canvas.drawRRect(rr, p.line(const Color(0xFF212121), 0.8));
        }
        p.seg(48.5, 45, 51.5, 45, Colors.white, 2);
      case 'monocle':
        p.dot(const Color(0x2290CAF9), 11, 63, 46);
        p.ring(const Color(0xFFFFC107), 11, 63, 46, 1.6);
        p.stroke(p.curve(73, 52, 80, 72, 70, 90), const Color(0xFFFFC107), 0.8);
      case 'goggles':
        p.seg(14, 46, 86, 46, const Color(0xFF1565C0), 4.6);
        p.canvas.drawRRect(
          RRect.fromRectAndRadius(p.rect(21, 36, 58, 21), Radius.circular(10 * p.u)),
          p.fill(const Color(0x7729B6F6)),
        );
        p.canvas.drawRRect(
          RRect.fromRectAndRadius(p.rect(21, 36, 58, 21), Radius.circular(10 * p.u)),
          p.line(const Color(0xFFFF6F00), 2.4),
        );
        p.seg(30, 40, 38, 40, const Color(0x99FFFFFF), 1.4);
      case 'patch':
        p.seg(20, 32, 55, 40, const Color(0xFF212121), 1.6);
        p.seg(71, 40, 82, 34, const Color(0xFF212121), 1.6);
        p.canvas.drawOval(p.rect(53, 36, 21, 20), p.fill(const Color(0xFF1A1A1A)));
        p.seg(58, 40, 62, 38, const Color(0x44FFFFFF), 1.2);
    }
  }

  // ------------------------------------------------------------------ face
  static void face(Pen p, String id, {required bool talking}) {
    switch (id) {
      case 'stache':
        p.canvas.drawPath(
          p.svg('M50 58.5 C44 54 35 55 31 63 C38 60 44 62 50 61 C56 62 62 60 69 63 C65 55 56 54 50 58.5 Z'),
          p.fill(const Color(0xFF3E2723)),
        );
      case 'clown':
        p.dot(const Color(0xFFD50000), 5.2, 50, 55);
        p.dot(const Color(0xAAFFFFFF), 1.5, 48.2, 53.2);
      case 'fangs':
        p.canvas.drawPath(p.poly([[43.5, 61], [47, 61], [45.2, 67.5]]), p.fill(Colors.white));
        p.canvas.drawPath(p.poly([[53, 61], [56.5, 61], [54.8, 67.5]]), p.fill(Colors.white));
      case 'beard':
        p.canvas.drawPath(p.svg('M39 67 Q50 92 61 67 Q50 72 39 67 Z'), p.fill(const Color(0xFF4E342E)));
      case 'tongue':
        if (!talking) {
          p.canvas.drawPath(p.svg('M45 62 L55 62 Q55 72 50 72 Q45 72 45 62 Z'), p.fill(const Color(0xFFE91E63)));
          p.seg(50, 63, 50, 69, const Color(0xFFAD1457), 0.8);
        }
    }
  }

  // ------------------------------------------------------------------ neck
  static void neck(Pen p, String id) {
    switch (id) {
      case 'bow':
        p.canvas.drawPath(p.poly([[50, 80], [37, 72], [37, 88]]), p.fill(const Color(0xFFE53935)));
        p.canvas.drawPath(p.poly([[50, 80], [63, 72], [63, 88]]), p.fill(const Color(0xFFE53935)));
        p.dot(const Color(0xFFB71C1C), 3.4, 50, 80);
      case 'tie':
        p.canvas.drawPath(p.poly([[46, 77], [54, 77], [53, 83], [57, 98], [50, 103], [43, 98], [47, 83]]), p.fill(const Color(0xFF1E88E5)));
        p.canvas.drawPath(p.poly([[45, 76], [55, 76], [50, 80]]), p.fill(const Color(0xFF1565C0)));
      case 'scarf':
        p.stroke(p.curve(29, 75, 50, 86, 71, 75), const Color(0xFFD32F2F), 7);
        p.stroke(p.curve(29, 75, 50, 86, 71, 75), Colors.white, 1.4);
        p.canvas.drawPath(p.svg('M59 80 L69 78 L72 100 L62 102 Z'), p.fill(const Color(0xFFD32F2F)));
        p.seg(60.5, 90, 70.5, 88.5, Colors.white, 2);
        for (final x in [63.0, 66.0, 69.0]) {
          p.seg(x, 101, x + 0.4, 105, const Color(0xFFB71C1C), 1.2);
        }
      case 'chain':
        p.stroke(p.curve(34, 73, 50, 94, 66, 73), const Color(0xFFFFC107), 1.7);
        p.dot(const Color(0xFFFFC107), 5.2, 50, 90);
        p.ring(const Color(0xFFFF8F00), 5.2, 50, 90, 0.8);
        p.text('\$', 50, 90, 7, const Color(0xFF6D4C00), bold: true);
      case 'lei':
        const cols = [Color(0xFFFF4081), Color(0xFFFFAB40), Colors.white, Color(0xFFE040FB)];
        for (var i = 0; i <= 8; i++) {
          final t = i / 8;
          final x = pow(1 - t, 2) * 31 + 2 * (1 - t) * t * 50 + t * t * 69;
          final y = pow(1 - t, 2) * 73 + 2 * (1 - t) * t * 93 + t * t * 73;
          p.dot(const Color(0xFF2E7D32), 3.7, x, y);
          p.dot(cols[i % 4], 3.1, x, y);
          p.dot(const Color(0xFFFFEB3B), 1, x, y);
        }
      case 'collar':
        p.stroke(p.curve(30, 74, 50, 84, 70, 74), const Color(0xFFE53935), 3.6);
        p.dot(const Color(0xFFFFC107), 4.2, 50, 85.5);
        p.ring(const Color(0xFFFF8F00), 4.2, 50, 85.5, 0.7);
        p.seg(50, 86.5, 50, 89, const Color(0xFF6D4C00), 1.2);
      case 'bib':
        p.canvas.drawPath(p.svg('M35 74 Q50 84 65 74 L69 98 Q50 108 31 98 Z'), p.fill(Colors.white));
        p.canvas.drawPath(p.svg('M35 74 Q50 84 65 74 L69 98 Q50 108 31 98 Z'), p.line(const Color(0xFF64B5F6), 1.4));
        p.text('YUM!', 50, 92, 7, const Color(0xFF1E88E5), bold: true);
      case 'medal':
        p.canvas.drawPath(p.svg('M41 73 L49 90 L53 90 L47 73 Z'), p.fill(const Color(0xFF1976D2)));
        p.canvas.drawPath(p.svg('M59 73 L51 90 L47 90 L53 73 Z'), p.fill(const Color(0xFFD32F2F)));
        p.dot(const Color(0xFFFFC107), 6, 50, 94);
        p.ring(const Color(0xFFFF8F00), 6, 50, 94, 0.9);
        p.text('1', 50, 94, 8, const Color(0xFF6D4C00), bold: true);
    }
  }

  // ------------------------------------------------------- body (behind torso)
  static void bodyBack(Pen p, String id) {
    if (id == 'hero') {
      p.canvas.drawPath(
        p.svg('M33 74 C12 90 8 112 18 118 L82 118 C92 112 88 90 67 74 Z'),
        Paint()..shader = p.linear(50, 74, 50, 118, const [Color(0xFFE53935), Color(0xFF8E0000)]),
      );
    }
  }

  // ------------------------------------------------------ body (over torso)
  static void bodyFront(Pen p, String id, Path torso) {
    final c = p.canvas;
    c.save();
    c.clipPath(torso);
    switch (id) {
      case 'tux':
        c.drawPaint(p.fill(const Color(0xFF1F1F24)));
        c.drawPath(p.svg('M44 72 L56 72 L50 98 Z'), p.fill(Colors.white));
        c.drawPath(p.svg('M44 72 L50 98 L36 84 Z'), p.fill(const Color(0xFF3A3A44)));
        c.drawPath(p.svg('M56 72 L50 98 L64 84 Z'), p.fill(const Color(0xFF3A3A44)));
        p.dot(const Color(0xFF9E9E9E), 1.1, 50, 101);
        p.dot(const Color(0xFF9E9E9E), 1.1, 50, 106);
      case 'hoodie':
        c.drawPaint(Paint()..shader = p.linear(22, 80, 78, 80, const [Color(0xFF5E35B1), Color(0xFF9575CD), Color(0xFF5E35B1)]));
        c.drawPath(p.svg('M36 94 L64 94 L69 108 L31 108 Z'), p.fill(const Color(0x44000000)));
        p.seg(46, 76, 45, 90, Colors.white, 1.3);
        p.seg(54, 76, 55, 90, Colors.white, 1.3);
      case 'hawaii':
        c.drawPaint(p.fill(const Color(0xFF26C6DA)));
        const fl = [[34, 82], [60, 80], [44, 92], [66, 96], [36, 102], [54, 104], [28, 92]];
        for (var i = 0; i < fl.length; i++) {
          p.dot(i.isEven ? const Color(0xFFFF4081) : const Color(0xFFFFEE58), 3.6, fl[i][0], fl[i][1]);
          p.dot(i.isEven ? const Color(0xFFFFEE58) : const Color(0xFFFF4081), 1.2, fl[i][0], fl[i][1]);
        }
        c.drawPath(p.svg('M42 72 L50 86 L58 72 Z'), p.fill(Colors.white));
      case 'hero':
        c.drawPaint(p.fill(const Color(0xFF1565C0)));
        p.dot(const Color(0xFFFFC107), 8.2, 50, 88);
        p.text('⚡', 50, 88, 11, const Color(0xFFD32F2F));
        p.rrect(const Color(0xFFFFC107), 24, 103, 52, 4, 0);
      case 'sailor':
        c.drawPaint(p.fill(Colors.white));
        for (var y = 74.0; y < 112; y += 8) {
          p.rrect(const Color(0xFF1A237E), 20, y, 60, 3.6, 0);
        }
        c.drawPath(p.svg('M40 72 L50 90 L60 72 L62 72 L50 96 L38 72 Z'), p.fill(const Color(0xFFD32F2F)));
      case 'hotdog':
        c.drawPaint(Paint()..shader = p.linear(22, 80, 78, 80, const [Color(0xFFD9A25B), Color(0xFFF2C583), Color(0xFFD9A25B)]));
        p.rrect(const Color(0xFFC1440E), 38, 70, 24, 46, 12);
        p.stroke(p.svg('M41 80 Q45.5 74 50 80 Q54.5 86 59 80'), const Color(0xFFFFEB3B), 2);
        p.stroke(p.svg('M41 92 Q45.5 86 50 92 Q54.5 98 59 92'), const Color(0xFFFFEB3B), 2);
        p.stroke(p.svg('M41 104 Q45.5 98 50 104 Q54.5 110 59 104'), const Color(0xFFFFEB3B), 2);
      case 'diaper':
        c.drawPath(p.svg('M20 98 L80 98 L80 120 L20 120 Z'), p.fill(Colors.white));
        p.seg(20, 99, 80, 99, const Color(0xFF64B5F6), 2);
        p.dot(const Color(0xFFFFC107), 2.2, 36, 101);
        p.seg(36, 101, 36, 108, const Color(0xFF9E9E9E), 0.7);
    }
    c.restore();
    // Items that sit over the torso outline rather than inside it.
    if (id == 'tutu') {
      for (var i = 0; i < 7; i++) {
        p.oval(i.isEven ? const Color(0xFFF8BBD0) : const Color(0xFFF48FB1), 19 + i * 8.0, 97 + (i % 2) * 2, 15, 12);
      }
      p.rrect(const Color(0xFFEC407A), 29, 96, 42, 3.6, 1.4);
    } else if (id == 'ring') {
      final r = p.rect(21, 92, 58, 20);
      p.canvas.drawOval(r, p.line(const Color(0xFFFFC107), 8));
      for (var i = 0; i < 4; i++) {
        p.canvas.drawArc(r, i * pi / 2 + 0.2, 0.6, false, p.line(const Color(0xFFD32F2F), 8));
      }
      p.canvas.drawOval(r, p.line(const Color(0x33FFFFFF), 2.4));
    } else if (id == 'hotdog') {
      p.dot(const Color(0xFFF2C583), 3, 36, 72);
    }
  }
}
