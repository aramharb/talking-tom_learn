import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// A cozy painted living room that the characters stand in.
class RoomBackdrop extends StatelessWidget {
  /// Where the wall meets the floor and where the rug sits, as fractions of the height.
  final double floorY, rugY;
  const RoomBackdrop({super.key, this.floorY = 0.68, this.rugY = 0.9});
  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(child: CustomPaint(painter: _RoomPainter(floorY, rugY), size: Size.infinite));
}

class _RoomPainter extends CustomPainter {
  final double floorFrac, rugFrac;
  const _RoomPainter(this.floorFrac, this.rugFrac);

  @override
  bool shouldRepaint(_RoomPainter old) => old.floorFrac != floorFrac || old.rugFrac != rugFrac;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final floorY = h * floorFrac;
    Paint fill(Color c) => Paint()..color = c;

    // ---- wall with soft stripes
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, floorY),
      Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, floorY), const [Color(0xFFFFE6C9), Color(0xFFF8CFA0)]),
    );
    for (var x = 0.0; x < w; x += w / 14) {
      canvas.drawRect(Rect.fromLTWH(x, 0, w / 28, floorY), fill(const Color(0x14FFFFFF)));
    }
    // wainscot
    canvas.drawRect(Rect.fromLTWH(0, floorY * 0.72, w, floorY * 0.28), fill(const Color(0x22A0522D)));
    canvas.drawRect(Rect.fromLTWH(0, floorY * 0.72 - 2, w, 3), fill(const Color(0x66FFF4E0)));

    // ---- floor: planks that converge toward the middle for depth
    canvas.drawRect(
      Rect.fromLTWH(0, floorY, w, h - floorY),
      Paint()..shader = ui.Gradient.linear(Offset(0, floorY), Offset(0, h), const [Color(0xFFD29A66), Color(0xFF8D5A34)]),
    );
    final vanish = Offset(w / 2, floorY - h * 0.5);
    final line = Paint()
      ..color = const Color(0x33422212)
      ..strokeWidth = 1.2;
    for (var i = -8; i <= 8; i++) {
      final bx = w / 2 + i * w * 0.14;
      final t = (floorY - vanish.dy) / (h - vanish.dy);
      final tx = vanish.dx + (bx - vanish.dx) * t;
      canvas.drawLine(Offset(tx, floorY), Offset(bx, h), line);
    }
    for (var i = 1; i < 4; i++) {
      final y = floorY + (h - floorY) * pow(i / 4, 1.6);
      canvas.drawLine(Offset(0, y), Offset(w, y), line);
    }
    canvas.drawRect(Rect.fromLTWH(0, floorY - 5, w, 8), fill(const Color(0xFFFFF4E0)));
    canvas.drawRect(Rect.fromLTWH(0, floorY + 3, w, 3), fill(const Color(0x33000000)));

    // ---- window with a sunny sky, curtains and a beam of light
    final ww = w * 0.27, wx = w * 0.05, wy = h * 0.07, wh = min(h * 0.34, ww * 1.3);
    final glass = Rect.fromLTWH(wx, wy, ww, wh);
    canvas.drawRRect(
      RRect.fromRectAndRadius(glass.inflate(5), const Radius.circular(6)),
      fill(const Color(0xFFFFF8EA)),
    );
    canvas.save();
    canvas.clipRect(glass);
    canvas.drawRect(glass, Paint()..shader = ui.Gradient.linear(glass.topCenter, glass.bottomCenter, const [Color(0xFF7EC8F2), Color(0xFFD7F1FF)]));
    canvas.drawCircle(Offset(wx + ww * 0.72, wy + wh * 0.28), ww * 0.14, fill(const Color(0xFFFFEB7A)));
    canvas.drawCircle(Offset(wx + ww * 0.72, wy + wh * 0.28), ww * 0.22, fill(const Color(0x33FFEB7A)));
    for (final c in [[0.25, 0.42, 0.18], [0.45, 0.5, 0.14]]) {
      final cx = wx + ww * c[0], cy = wy + wh * c[1], r = ww * c[2];
      canvas.drawCircle(Offset(cx, cy), r, fill(Colors.white));
      canvas.drawCircle(Offset(cx + r, cy + r * 0.2), r * 0.8, fill(Colors.white));
      canvas.drawCircle(Offset(cx - r, cy + r * 0.25), r * 0.7, fill(Colors.white));
    }
    canvas.drawRect(Rect.fromLTWH(wx, wy + wh * 0.82, ww, wh * 0.18), fill(const Color(0xFF7BC96F)));
    canvas.restore();
    final frame = Paint()
      ..color = const Color(0xFFFFF8EA)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(wx + ww / 2, wy), Offset(wx + ww / 2, wy + wh), frame);
    canvas.drawLine(Offset(wx, wy + wh / 2), Offset(wx + ww, wy + wh / 2), frame);
    canvas.drawRect(Rect.fromLTWH(wx - 8, wy + wh + 3, ww + 16, 6), fill(const Color(0xFFFFF4E0)));
    // curtains
    for (final left in [true, false]) {
      final x0 = left ? wx - 12 : wx + ww - ww * 0.12;
      final path = Path()
        ..moveTo(x0, wy - 10)
        ..lineTo(x0 + ww * 0.24, wy - 10)
        ..quadraticBezierTo(x0 + ww * (left ? 0.1 : 0.14), wy + wh * 0.5, x0 + ww * 0.2, wy + wh + 2)
        ..lineTo(x0, wy + wh + 2)
        ..close();
      canvas.drawPath(path, Paint()..shader = ui.Gradient.linear(Offset(x0, 0), Offset(x0 + ww * 0.24, 0), const [Color(0xFFD9667F), Color(0xFFF2A0B3), Color(0xFFD9667F)], const [0, 0.5, 1]));
    }
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(wx - 16, wy - 14, ww + 32, 6), const Radius.circular(3)), fill(const Color(0xFF8D6E63)));
    // light beam falling on the floor
    final beam = Path()
      ..moveTo(wx + 6, wy + wh)
      ..lineTo(wx + ww - 6, wy + wh)
      ..lineTo(wx + ww + w * 0.20, h * 0.95)
      ..lineTo(wx + w * 0.02, h * 0.95)
      ..close();
    canvas.drawPath(beam, Paint()..shader = ui.Gradient.linear(Offset(wx, wy + wh), Offset(wx, h), const [Color(0x40FFF3B0), Color(0x00FFF3B0)]));

    // ---- picture frames
    void picture(double x, double y, double pw, double ph, Color sky, Color hill) {
      final r = Rect.fromLTWH(x, y, pw, ph);
      canvas.drawRRect(RRect.fromRectAndRadius(r.inflate(4), const Radius.circular(3)), fill(const Color(0xFF8D5A34)));
      canvas.drawRect(r, fill(sky));
      final p = Path()
        ..moveTo(x, y + ph)
        ..lineTo(x + pw * 0.4, y + ph * 0.4)
        ..lineTo(x + pw * 0.65, y + ph * 0.7)
        ..lineTo(x + pw * 0.82, y + ph * 0.5)
        ..lineTo(x + pw, y + ph)
        ..close();
      canvas.drawPath(p, fill(hill));
    }

    picture(w * 0.62, h * 0.1, w * 0.12, min(h * 0.15, w * 0.16), const Color(0xFFB3E5FC), const Color(0xFF66A86A));
    picture(w * 0.79, h * 0.16, w * 0.1, min(h * 0.12, w * 0.13), const Color(0xFFFFE0B2), const Color(0xFFAD7B5A));

    // ---- plant (bottom right)
    final px = w * 0.9, pb = h * rugFrac;
    final leaf = Paint()..shader = ui.Gradient.linear(Offset(px, pb - h * 0.3), Offset(px, pb), const [Color(0xFF7BC96F), Color(0xFF2E7D32)]);
    for (var i = -3; i <= 3; i++) {
      canvas.save();
      canvas.translate(px, pb - h * 0.08);
      canvas.rotate(i * 0.38);
      canvas.drawOval(Rect.fromCenter(center: Offset(0, -h * 0.1), width: w * 0.045, height: h * 0.22), leaf);
      canvas.restore();
    }
    final pot = Path()
      ..moveTo(px - w * 0.05, pb - h * 0.08)
      ..lineTo(px + w * 0.05, pb - h * 0.08)
      ..lineTo(px + w * 0.035, pb)
      ..lineTo(px - w * 0.035, pb)
      ..close();
    canvas.drawPath(pot, Paint()..shader = ui.Gradient.linear(Offset(px - w * 0.05, 0), Offset(px + w * 0.05, 0), const [Color(0xFFD9825B), Color(0xFFB85C38)]));
    canvas.drawRect(Rect.fromLTWH(px - w * 0.055, pb - h * 0.095, w * 0.11, h * 0.02), fill(const Color(0xFFE8996F)));

    // ---- rug under the characters
    final rug = Rect.fromCenter(center: Offset(w / 2, h * rugFrac), width: w * 0.86, height: h * 0.12);
    canvas.drawOval(rug.shift(const Offset(0, 4)), fill(const Color(0x33000000)));
    canvas.drawOval(rug, Paint()..shader = ui.Gradient.radial(rug.center, rug.width / 2, const [Color(0xFFE57373), Color(0xFFC62828)], const [0.4, 1]));
    canvas.drawOval(rug.deflate(rug.height * 0.16), Paint()
      ..color = const Color(0x55FFF3E0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4);
    canvas.drawOval(rug.deflate(rug.height * 0.34), fill(const Color(0x22FFF3E0)));

    // ---- soft vignette
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..shader = ui.Gradient.radial(Offset(w / 2, h * 0.55), max(w, h) * 0.75, const [Color(0x00000000), Color(0x2A3E1F0A)], const [0.55, 1]),
    );
  }
}
