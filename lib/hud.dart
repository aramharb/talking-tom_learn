import 'package:flutter/material.dart';

import 'widgets.dart';

// Game-style controls for the home screen: glossy round buttons, level badge, coin pill.

Color _shade(Color c, double amount) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
}

const _outlineShadow = [
  Shadow(color: Color(0xCC1B1040), offset: Offset(0, 2), blurRadius: 0),
  Shadow(color: Color(0xCC1B1040), offset: Offset(1.5, 0), blurRadius: 0),
  Shadow(color: Color(0xCC1B1040), offset: Offset(-1.5, 0), blurRadius: 0),
];

/// A shiny round candy button with an emoji on it and an optional label under it.
class GlossyButton extends StatefulWidget {
  final String emoji;
  final String? label;
  final Color color;
  final double size;
  final bool active;
  final VoidCallback onTap;
  const GlossyButton(this.emoji, this.onTap, {super.key, this.label, this.color = const Color(0xFF5ED13A), this.size = 64, this.active = false});

  @override
  State<GlossyButton> createState() => _GlossyButtonState();
}

class _GlossyButtonState extends State<GlossyButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final c = widget.active ? const Color(0xFFFF5252) : widget.color;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down && !MediaQuery.disableAnimationsOf(context) ? 0.9 : 1,
        duration: Duration(milliseconds: _down ? 90 : 260),
        curve: _down ? Curves.easeOut : Curves.easeOutBack,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: s,
            height: s,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _shade(c, -0.18), width: s * 0.055),
              gradient: RadialGradient(
                center: const Alignment(-0.3, -0.5),
                radius: 1.0,
                colors: [_shade(c, 0.28), c, _shade(c, -0.14)],
                stops: const [0, 0.55, 1],
              ),
              boxShadow: kSoftShadow,
            ),
            child: Stack(alignment: Alignment.center, children: [
              // glossy highlight
              Positioned(
                top: s * 0.07,
                left: s * 0.2,
                right: s * 0.2,
                height: s * 0.3,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(s),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xB3FFFFFF), Color(0x00FFFFFF)],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(top: s * 0.04),
                child: Text(widget.emoji, style: TextStyle(fontSize: s * 0.46)),
              ),
            ]),
          ),
          if (widget.label != null)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(widget.label!,
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800, shadows: _outlineShadow)),
            ),
        ]),
      ),
    );
  }
}

/// The purple level circle with a progress ring around it.
class LevelBadge extends StatelessWidget {
  final int level;
  final double progress;
  final double size;
  const LevelBadge(this.level, this.progress, {super.key, this.size = 66});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Color(0x59000000), blurRadius: 7, offset: Offset(0, 4))],
      ),
      child: Stack(alignment: Alignment.center, children: [
        Container(
          margin: EdgeInsets.all(size * 0.07),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF3B2A7A), width: 3),
            gradient: const RadialGradient(
              center: Alignment(-0.3, -0.5),
              colors: [Color(0xFFC79BFF), Color(0xFF8E52E8), Color(0xFF5E2FB5)],
              stops: [0, 0.55, 1],
            ),
          ),
        ),
        SizedBox.expand(
          child: Padding(
            padding: EdgeInsets.all(size * 0.02),
            child: CircularProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              strokeWidth: size * 0.09,
              strokeCap: StrokeCap.round,
              backgroundColor: const Color(0x66FFFFFF),
              valueColor: const AlwaysStoppedAnimation(Color(0xFFB6F23A)),
            ),
          ),
        ),
        Text('$level', style: TextStyle(color: Colors.white, fontSize: size * 0.46, fontWeight: FontWeight.w900, shadows: _outlineShadow)),
      ]),
    );
  }
}

/// The dark blue pill with the coin count and a plus button.
class CoinPill extends StatelessWidget {
  final int coins;
  final VoidCallback onPlus;
  const CoinPill(this.coins, this.onPlus, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.only(left: 3, right: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x55FFFFFF), width: 2),
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF4F63C9), Color(0xFF28357F)]),
        boxShadow: const [BoxShadow(color: Color(0x4D000000), blurRadius: 5, offset: Offset(0, 3))],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        GestureDetector(
          onTap: onPlus,
          child: Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(center: Alignment(-0.3, -0.5), colors: [Color(0xFFC79BFF), Color(0xFF7B3FD6)]),
            ),
            child: const Text('+', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, height: 1)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('$coins', style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900, shadows: _outlineShadow)),
        ),
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFB57A00), width: 2),
            gradient: const RadialGradient(center: Alignment(-0.3, -0.5), colors: [Color(0xFFFFF0A0), Color(0xFFFFC41A)]),
          ),
          child: const Text('🪙', style: TextStyle(fontSize: 15)),
        ),
      ]),
    );
  }
}

/// Four little meters (food, energy, fun, brain) in a dark pill.
class MiniStats extends StatelessWidget {
  final int food, energy, joy, smarts;
  const MiniStats(this.food, this.energy, this.joy, this.smarts, {super.key});

  @override
  Widget build(BuildContext context) {
    Widget one(String e, int v, Color c) => Expanded(
          child: Row(children: [
            Text(e, style: const TextStyle(fontSize: 13)),
            const SizedBox(width: 2),
            Expanded(child: ProgressBar(v / 100, c, height: 6)),
          ]),
        );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        one('🍖', food, const Color(0xFFFF6B6B)),
        const SizedBox(width: 6),
        one('⚡', energy, const Color(0xFFFFD54F)),
        const SizedBox(width: 6),
        one('😊', joy, const Color(0xFF7BE07B)),
        const SizedBox(width: 6),
        one('🧠', smarts, const Color(0xFF64B5F6)),
      ]),
    );
  }
}

/// A floating speech cloud with a little tail pointing down at the characters.
class SpeechCloud extends StatelessWidget {
  final String text;
  const SpeechCloud(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xF2FFFFFF),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFB39DDB), width: 2.5),
          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 8, offset: Offset(0, 4))],
        ),
        child: Text(text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, height: 1.25, color: kInk, fontWeight: FontWeight.w600)),
      ),
      CustomPaint(size: const Size(22, 11), painter: _TailPainter()),
    ]);
  }
}

class _TailPainter extends CustomPainter {
  @override
  bool shouldRepaint(_TailPainter old) => false;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width * 0.5, size.height)
      ..close();
    canvas.drawPath(p, Paint()..color = const Color(0xF2FFFFFF));
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width * 0.5, size.height)
        ..lineTo(size.width, 0),
      Paint()
        ..color = const Color(0xFFB39DDB)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
  }
}
