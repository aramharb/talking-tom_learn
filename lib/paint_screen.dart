import 'package:flutter/material.dart';

import 'content.dart';
import 'friend_screens.dart' show FriendPortrait;
import 'friends.dart';
import 'group_banner.dart';
import 'voices.dart';
import 'widgets.dart';

/// Inky the octopus's painting studio: draw with your finger, pick colors and brush sizes.
class PaintScreen extends StatefulWidget {
  final AppCtx app;
  const PaintScreen(this.app, {super.key});
  @override
  State<PaintScreen> createState() => _PaintScreenState();
}

class _Stroke {
  final Color color;
  final double width;
  final List<Offset> points;
  _Stroke(this.color, this.width, Offset start) : points = [start];
}

class _PaintScreenState extends State<PaintScreen> with SingleTickerProviderStateMixin {
  AppCtx get app => widget.app;
  late final AnimationController _clock = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();
  final List<_Stroke> _strokes = [];
  final ValueNotifier<int> _repaint = ValueNotifier(0);
  bool _rewarded = false;
  String _said = 'Pick a color and paint something wonderful!';

  // Painting is played in groups of five challenges (things to paint, one after the other), a
  // random group each time. Finishing the fifth saves the group.
  int _group = 0, _step = 0;
  int? _lastGroup;

  List<String> get _challenge => Content.paintGroup(_group)[_step];

  void _newGroup() {
    _group = app.game.pickGroup(Subject.painting, not: _lastGroup);
    _lastGroup = _group;
    _step = 0;
  }

  @override
  void initState() {
    super.initState();
    _newGroup();
    _said = 'Pick a color and paint ${_challenge[1]}!';
  }

  static const _colors = [
    ('Red', Color(0xFFE53935)),
    ('Orange', Color(0xFFFF9800)),
    ('Yellow', Color(0xFFFFD600)),
    ('Green', Color(0xFF43A047)),
    ('Blue', Color(0xFF1E88E5)),
    ('Purple', Color(0xFF8E24AA)),
    ('Pink', Color(0xFFF06292)),
    ('Brown', Color(0xFF6D4C41)),
    ('Black', Color(0xFF212121)),
  ];
  static const _sizes = [6.0, 14.0, 26.0];

  Color _color = _colors[4].$2;
  double _size = _sizes[1];
  bool _eraser = false;

  Friend get _inky => Friends.byId('octopus');

  @override
  void dispose() {
    _clock.dispose();
    _repaint.dispose();
    super.dispose();
  }

  void _say(String text) {
    setState(() => _said = text);
    app.voice.sayStyled(text, VoiceStyles.resolve(app.game.voicesFor(_inky.id)));
  }

  void _pickColor(String name, Color c) {
    setState(() {
      _color = c;
      _eraser = false;
    });
    _say('$name! Lovely.');
  }

  void _start(Offset p) {
    _strokes.add(_Stroke(_eraser ? Colors.white : _color, _size, p));
    _repaint.value++;
  }

  void _extend(Offset p) {
    if (_strokes.isEmpty) return;
    _strokes.last.points.add(p);
    _repaint.value++;
  }

  void _undo() {
    if (_strokes.isEmpty) return;
    _strokes.removeLast();
    _repaint.value++;
  }

  void _clear() {
    _strokes.clear();
    _repaint.value++;
    setState(() => _rewarded = false);
  }

  /// Finishing a painting is rewarded once per canvas.
  void _done() {
    final real = _strokes.where((s) => s.color != Colors.white).length;
    if (real < 5) {
      _say('Add a few more strokes first. Then it is a masterpiece!');
      return;
    }
    if (_rewarded) {
      _say('Still beautiful!');
      return;
    }
    _rewarded = true;
    final g = app.game;
    g.update(() {
      g.addXp(8);
      g.coins += 4;
      g.joy = (g.joy + 12).clamp(0, 100);
    });
    _advance();
  }

  /// Moves to the next challenge of the group on a clean canvas; after the fifth, saves the group
  /// and starts another random one.
  void _advance() {
    _strokes.clear();
    _repaint.value++;
    setState(() {
      _rewarded = false;
      _step++;
      if (_step >= Content.paintGroup(_group).length) {
        app.game.saveStars(Subject.painting, _group, 3);
        final done = _group + 1;
        _newGroup();
        _said = 'Group $done saved with three stars! Next group: paint ${_challenge[1]}.';
      } else {
        _said = 'A masterpiece! You earned four coins. Next: paint ${_challenge[1]}!';
      }
    });
    app.voice.sayStyled(_said, VoiceStyles.resolve(app.game.voicesFor(_inky.id)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE1BEE7), kCream]),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(children: [
              Row(children: [
                InkWell(
                  onTap: () => Navigator.of(context).maybePop(),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: const Text('←', style: TextStyle(fontSize: 22, color: kInk)),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('🎨 Painting with Inky', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kInk)),
                ),
              ]),
              GroupBanner(app.game, Subject.painting, _group,
                  note: 'Paint ${_step + 1} of ${Content.paintGroup(_group).length}: ${_challenge[0]} ${_challenge[1]}'),
              SizedBox(
                height: 96,
                child: Row(children: [
                  FriendPortrait(_inky, _clock, size: 96),
                  Expanded(child: Bubble(_said)),
                ]),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFF8D6E63), width: 4),
                    boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 4))],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: GestureDetector(
                      // opaque: an empty CustomPaint is not hit-testable by itself
                      behavior: HitTestBehavior.opaque,
                      onPanStart: (d) => _start(d.localPosition),
                      onPanUpdate: (d) => _extend(d.localPosition),
                      // a tap (no drag) leaves a dot; a drag already starts its own stroke above
                      onTapUp: (d) => _start(d.localPosition),
                      child: RepaintBoundary(
                        key: const Key('paint-canvas'),
                        child: CustomPaint(
                          painter: _CanvasPainter(_strokes, _repaint),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final c in _colors)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => _pickColor(c.$1, c.$2),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: c.$2,
                            shape: BoxShape.circle,
                            border: Border.all(color: !_eraser && _color == c.$2 ? Colors.white : const Color(0x55000000), width: !_eraser && _color == c.$2 ? 4 : 2),
                            boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 4, offset: Offset(0, 2))],
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 8),
              // the tools wrap onto a second line on narrow screens, so nothing is ever hidden
              Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      for (final s in _sizes)
                        GestureDetector(
                          onTap: () => setState(() => _size = s),
                          child: Container(
                            width: 38,
                            height: 38,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _size == s ? kMint : Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0x55000000), width: 2),
                            ),
                            child: Container(width: s * 0.7 + 2, height: s * 0.7 + 2, decoration: BoxDecoration(color: _eraser ? Colors.grey : _color, shape: BoxShape.circle)),
                          ),
                        ),
                MChip(_eraser ? '🧽 Eraser on' : '🧽 Eraser', bg: _eraser ? kMint : Colors.white, onTap: () => setState(() => _eraser = !_eraser)),
                MChip('↩️ Undo', onTap: _undo),
                MChip('🗑️', onTap: _clear),
                MChip('✅ Done', bg: const Color(0xFFC8E6C9), onTap: _done),
              ]),
              const SizedBox(height: 8),
            ]),
          ),
        ),
      ),
    );
  }
}

class _CanvasPainter extends CustomPainter {
  final List<_Stroke> strokes;
  _CanvasPainter(this.strokes, Listenable repaint) : super(repaint: repaint);

  @override
  bool shouldRepaint(_CanvasPainter old) => true;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.saveLayer(Offset.zero & size, Paint());
    for (final s in strokes) {
      final paint = Paint()
        ..color = s.color
        ..strokeWidth = s.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..isAntiAlias = true;
      if (s.points.length == 1) {
        canvas.drawCircle(s.points.first, s.width / 2, paint..style = PaintingStyle.fill);
        continue;
      }
      final path = Path()..moveTo(s.points.first.dx, s.points.first.dy);
      for (var i = 1; i < s.points.length; i++) {
        final mid = (s.points[i - 1] + s.points[i]) / 2;
        path.quadraticBezierTo(s.points[i - 1].dx, s.points[i - 1].dy, mid.dx, mid.dy);
      }
      path.lineTo(s.points.last.dx, s.points.last.dy);
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }
}
