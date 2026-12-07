import 'dart:math';

import 'package:flutter/material.dart';

import 'content.dart';
import 'friend_screens.dart' show FriendPortrait;
import 'friends.dart';
import 'group_banner.dart';
import 'howto.dart';
import 'voices.dart';
import 'widgets.dart';

/// One part of a coloring picture: a closed shape on a 100 x 100 sheet.
class _Part {
  final Path Function() shape;
  const _Part(this.shape);
}

/// A coloring picture: an outline made of parts that can each be filled with any color.
class _Page {
  final String name, emoji;
  final List<_Part> parts;
  const _Page(this.name, this.emoji, this.parts);
}

Path _rect(double x, double y, double w, double h) =>
    Path()..addRect(Rect.fromLTWH(x, y, w, h));
Path _oval(double cx, double cy, double rx, double ry) => Path()
  ..addOval(
    Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
  );
Path _poly(List<double> xy) {
  final p = Path()..moveTo(xy[0], xy[1]);
  for (var i = 2; i < xy.length; i += 2) {
    p.lineTo(xy[i], xy[i + 1]);
  }
  return p..close();
}

/// The pictures to color. Every part is a big, easy target for a small finger.
final List<_Page> _pages = [
  _Page('a house', '🏠', [
    _Part(() => _rect(20, 45, 60, 45)),
    _Part(() => _poly([12, 47, 50, 15, 88, 47])),
    _Part(() => _rect(44, 62, 14, 28)),
    _Part(() => _rect(26, 54, 14, 14)),
    _Part(() => _rect(66, 22, 9, 18)),
  ]),
  _Page('a flower', '🌸', [
    _Part(() => _rect(47, 50, 6, 42)),
    _Part(() => _oval(63, 75, 12, 6)),
    for (var i = 0; i < 6; i++)
      _Part(
        () =>
            _oval(50 + 17 * cos(i * pi / 3), 33 + 17 * sin(i * pi / 3), 10, 10),
      ),
    _Part(() => _oval(50, 33, 9, 9)),
  ]),
  _Page('a fish', '🐟', [
    _Part(() => _oval(45, 50, 32, 21)),
    _Part(() => _poly([72, 50, 94, 30, 94, 70])),
    _Part(() => _poly([38, 30, 52, 12, 58, 32])),
    _Part(() => _oval(30, 45, 4.5, 4.5)),
    _Part(() => _oval(48, 55, 8, 5)),
  ]),
  _Page('the sun', '☀️', [
    for (var i = 0; i < 8; i++)
      _Part(() {
        final a = i * pi / 4;
        return _poly([
          50 + 30 * cos(a - 0.2),
          50 + 30 * sin(a - 0.2),
          50 + 46 * cos(a),
          50 + 46 * sin(a),
          50 + 30 * cos(a + 0.2),
          50 + 30 * sin(a + 0.2),
        ]);
      }),
    _Part(() => _oval(50, 50, 26, 26)),
  ]),
  _Page('a tree', '🌳', [
    _Part(() => _rect(43, 55, 14, 37)),
    _Part(() => _oval(50, 30, 28, 22)),
    _Part(() => _oval(32, 45, 20, 15)),
    _Part(() => _oval(68, 45, 20, 15)),
  ]),
  _Page('a butterfly', '🦋', [
    _Part(() => _oval(30, 33, 22, 18)),
    _Part(() => _oval(70, 33, 22, 18)),
    _Part(() => _oval(34, 67, 17, 15)),
    _Part(() => _oval(66, 67, 17, 15)),
    _Part(() => _oval(50, 50, 4.5, 28)),
  ]),
  _Page('a car', '🚗', [
    _Part(() => _rect(8, 50, 84, 20)),
    _Part(() => _poly([24, 50, 34, 30, 66, 30, 78, 50])),
    _Part(() => _poly([32, 48, 38, 34, 48, 34, 48, 48])),
    _Part(() => _poly([52, 48, 52, 34, 62, 34, 70, 48])),
    _Part(() => _oval(28, 72, 10, 10)),
    _Part(() => _oval(72, 72, 10, 10)),
  ]),
  _Page('a rocket', '🚀', [
    _Part(() => _oval(50, 50, 15, 34)),
    _Part(() => _poly([36, 28, 50, 6, 64, 28])),
    _Part(() => _oval(50, 45, 7, 7)),
    _Part(() => _poly([36, 60, 20, 82, 36, 78])),
    _Part(() => _poly([64, 60, 80, 82, 64, 78])),
    _Part(() => _poly([42, 84, 50, 98, 58, 84])),
  ]),
  _Page('a boat', '⛵', [
    _Part(() => _poly([15, 62, 85, 62, 72, 82, 28, 82])),
    _Part(() => _poly([48, 15, 48, 56, 22, 56])),
    _Part(() => _poly([54, 25, 54, 56, 78, 56])),
    _Part(() => _rect(0, 84, 100, 12)),
  ]),
  _Page('an ice cream', '🍦', [
    _Part(() => _poly([30, 52, 70, 52, 50, 95])),
    _Part(() => _oval(50, 40, 24, 14)),
    _Part(() => _oval(50, 24, 17, 13)),
    _Part(() => _oval(50, 10, 5, 5)),
  ]),
  _Page('a cat', '🐱', [
    _Part(() => _poly([20, 40, 24, 10, 42, 28])),
    _Part(() => _poly([80, 40, 76, 10, 58, 28])),
    _Part(() => _oval(50, 55, 33, 30)),
    _Part(() => _oval(38, 48, 5.5, 6)),
    _Part(() => _oval(62, 48, 5.5, 6)),
    _Part(() => _poly([45, 60, 55, 60, 50, 68])),
  ]),
  _Page('an apple', '🍎', [
    _Part(() => _oval(50, 58, 33, 33)),
    _Part(() => _rect(48, 14, 5, 16)),
    _Part(() => _oval(66, 20, 13, 6)),
  ]),
];

const _kPalette = [
  ('Red', Color(0xFFE53935)),
  ('Orange', Color(0xFFFF9800)),
  ('Yellow', Color(0xFFFFD600)),
  ('Green', Color(0xFF43A047)),
  ('Light green', Color(0xFF9CCC65)),
  ('Blue', Color(0xFF1E88E5)),
  ('Sky blue', Color(0xFF4FC3F7)),
  ('Purple', Color(0xFF8E24AA)),
  ('Pink', Color(0xFFF06292)),
  ('Brown', Color(0xFF6D4C41)),
  ('Black', Color(0xFF212121)),
  ('White', Color(0xFFFFFFFF)),
];

/// Inky the octopus's coloring studio: a picture outline to color with any colors you like. Played
/// in groups of five pictures (a random group each time, inside the chosen level); the last one
/// saves the group.
class PaintScreen extends StatefulWidget implements LearningScreen {
  final AppCtx app;
  const PaintScreen(this.app, {super.key});
  @override
  State<PaintScreen> createState() => _PaintScreenState();
}

class _PaintScreenState extends State<PaintScreen>
    with SingleTickerProviderStateMixin {
  AppCtx get app => widget.app;
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();
  final Map<int, Color> _fills = {};
  final List<(int, Color?)> _history = []; // part, and its color before the tap
  String _said = '';
  int _group = 0, _step = 0;
  int? _lastGroup;
  Color _color = _kPalette[0].$2;

  int get _steps => Content.paintGroup(_group).length;
  _Page get _page => _pages[(_group * _steps + _step) % _pages.length];
  Friend get _inky => Friends.byId('octopus');

  void _newGroup() {
    _group = app.game.pickGroup(Subject.painting, not: _lastGroup);
    _lastGroup = _group;
    _step = 0;
    _fills.clear();
    _history.clear();
  }

  @override
  void initState() {
    super.initState();
    _newGroup();
    _said = 'Pick any color, then tap a part of ${_page.name} to color it!';
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _say(String text) {
    setState(() => _said = text);
    app.voice.sayStyled(
      text,
      VoiceStyles.resolve(app.game.voicesFor(_inky.id)),
    );
  }

  void _pickColor(String name, Color c) {
    setState(() => _color = c);
    _say('$name! Lovely.');
  }

  void _tapAt(Offset local, Size size) {
    final p = Offset(local.dx / size.width * 100, local.dy / size.height * 100);
    final parts = _page.parts;
    // the last part drawn is on top
    for (var i = parts.length - 1; i >= 0; i--) {
      if (parts[i].shape().contains(p)) {
        setState(() {
          _history.add((i, _fills[i]));
          _fills[i] = _color;
        });
        return;
      }
    }
  }

  void _undo() {
    if (_history.isEmpty) return;
    setState(() {
      final (i, before) = _history.removeLast();
      if (before == null) {
        _fills.remove(i);
      } else {
        _fills[i] = before;
      }
    });
  }

  void _clear() => setState(() {
    _fills.clear();
    _history.clear();
  });

  /// A picture is finished when every part has a color.
  void _done() {
    final left = _page.parts.length - _fills.length;
    if (left > 0) {
      _say(
        left == 1
            ? 'Just one more part to color!'
            : 'Color $left more parts, then it is done!',
      );
      return;
    }
    final g = app.game;
    g.update(() {
      g.addXp(8);
      g.coins += 4;
      g.joy = (g.joy + 12).clamp(0, 100);
    });
    setState(() {
      _fills.clear();
      _history.clear();
      _step++;
      if (_step >= _steps) {
        app.game.saveStars(Subject.painting, _group, 3);
        final done = _group + 1;
        _newGroup();
        _said =
            'Group $done saved with three stars! Next picture: ${_page.name}.';
      } else {
        _said =
            'A masterpiece! You earned four coins. Next: color ${_page.name}!';
      }
    });
    app.voice.sayStyled(
      _said,
      VoiceStyles.resolve(app.game.voicesFor(_inky.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final page = _page;
    return ScreenScaffold(
      'Painting with Inky',
      '🎨',
      app,
      howTo: ('coloring', HowTo.coloring),
      [
        GroupBanner(
          app.game,
          Subject.painting,
          _group,
          note: 'Picture ${_step + 1} of $_steps: ${page.emoji} ${page.name}',
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 88,
          child: Row(
            children: [
              FriendPortrait(_inky, _clock, size: 88),
              Expanded(child: Bubble(_said)),
            ],
          ),
        ),
        const SizedBox(height: 6),
        AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF8D6E63), width: 4),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: LayoutBuilder(
                builder: (context, c) {
                  final size = Size(c.maxWidth, c.maxHeight);
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) => _tapAt(d.localPosition, size),
                    child: RepaintBoundary(
                      key: const Key('paint-canvas'),
                      child: CustomPaint(
                        painter: _PagePainter(page, _fills),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        // big round color buttons (56 px) that wrap onto as many lines as they need
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            for (final c in _kPalette)
              Semantics(
                label: c.$1,
                button: true,
                child: GestureDetector(
                  key: ValueKey('color-${c.$1}'),
                  onTap: () => _pickColor(c.$1, c.$2),
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: c.$2,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _color == c.$2 ? kInk : const Color(0x55000000),
                        width: _color == c.$2 ? 5 : 2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x44000000),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: _color == c.$2
                        ? Icon(
                            Icons.check,
                            color: c.$2.computeLuminance() > 0.5
                                ? kInk
                                : Colors.white,
                            size: 28,
                          )
                        : null,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            MChip('↩️ Undo', onTap: _undo),
            MChip('🗑️ Start again', onTap: _clear),
            MChip('✅ Done', bg: const Color(0xFFC8E6C9), onTap: _done),
          ],
        ),
      ],
    );
  }
}

class _PagePainter extends CustomPainter {
  final _Page page;
  final Map<int, Color> fills;
  _PagePainter(this.page, this.fills);

  @override
  bool shouldRepaint(_PagePainter old) => true;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF3E2723);
    for (var i = 0; i < page.parts.length; i++) {
      final path = page.parts[i].shape();
      canvas.drawPath(path, Paint()..color = fills[i] ?? Colors.white);
      canvas.drawPath(path, line);
    }
    canvas.restore();
  }
}
