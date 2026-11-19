import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game_state.dart';
import 'rewards.dart';
import 'voices.dart';
import 'widgets.dart';

// ===================================================================================
// Daily Care Sheet (Feed & Bath)
// ===================================================================================

Future<void> showCareSheet(BuildContext context, AppCtx app, {VoidCallback? onCareDone}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: kCream,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => Live(app, (context) {
      final g = app.game;

      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('🧼 Daily Pet Care', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kInk)),
                  const Spacer(),
                  MChip('🪙 ${g.coins}'),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Feed ${g.name} daily and give baths to earn coins and keep ${g.name} happy!',
                style: const TextStyle(fontSize: 13, color: kInk),
              ),
              const SizedBox(height: 16),

              // --- Feeding Card ---
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFFFCC80), width: 2),
                  boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 6, offset: Offset(0, 3))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('🍎 Daily Feeding', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kInk)),
                        const Spacer(),
                        if (g.feedStreak > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: const Color(0xFFFFE0B2), borderRadius: BorderRadius.circular(12)),
                            child: Text('🔥 ${g.feedStreak} day streak', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: kInk)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      g.canFeed
                          ? 'Feed ${g.name} today to earn +${g.nextFeedReward} coins and boost food meter!'
                          : 'You fed ${g.name} today! Come back tomorrow to keep your streak going.',
                      style: const TextStyle(fontSize: 13, color: Color(0xFF5D4037)),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: BigButton(
                        g.canFeed ? '🍲 Feed ${g.name} (+${g.nextFeedReward}🪙)' : '✅ Fed Today',
                        g.canFeed
                            ? () {
                                HapticFeedback.mediumImpact();
                                final rew = g.feed();
                                if (rew != null) {
                                  onCareDone?.call();
                                  app.voice.say('Yum yum! Delicious! You earned ${rew.coins} coins!');
                                }
                              }
                            : () {},
                        color: g.canFeed ? kOrange : const Color(0xFFBDBDBD),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // --- Bathing Card ---
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFF80DEEA), width: 2),
                  boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 6, offset: Offset(0, 3))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('🛁 Bath Time', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kInk)),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: const Color(0xFFE0F7FA), borderRadius: BorderRadius.circular(12)),
                          child: const Text('Every 3 days', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: kInk)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      g.canBath
                          ? 'Give ${g.name} a warm bubble bath for +${Care.bathReward} coins and max happiness!'
                          : '${g.name} is clean & fresh! Next bath in ${g.bathDaysLeft} ${g.bathDaysLeft == 1 ? 'day' : 'days'}.',
                      style: const TextStyle(fontSize: 13, color: Color(0xFF00695C)),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: BigButton(
                        g.canBath ? '🧼 Give Bath (+${Care.bathReward}🪙)' : '✨ Squeaky Clean',
                        g.canBath
                            ? () {
                                HapticFeedback.mediumImpact();
                                final rew = g.bath();
                                if (rew != null) {
                                  onCareDone?.call();
                                  app.voice.say('Splish splash! All clean! You earned ${rew.coins} coins!');
                                }
                              }
                            : () {},
                        color: g.canBath ? kTeal : const Color(0xFFBDBDBD),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }),
  );
}

// ===================================================================================
// Lucky Spin Wheel Screen / Sheet
// ===================================================================================

Future<void> showSpinSheet(BuildContext context, AppCtx app) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: kCream,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => _SpinSheetBody(app),
  );
}

class _SpinSheetBody extends StatefulWidget {
  final AppCtx app;
  const _SpinSheetBody(this.app);

  @override
  State<_SpinSheetBody> createState() => _SpinSheetBodyState();
}

class _SpinSheetBodyState extends State<_SpinSheetBody> with SingleTickerProviderStateMixin {
  AppCtx get app => widget.app;
  late final AnimationController _spinCtrl;
  late Animation<double> _animation;
  final Random _rnd = Random();
  bool _spinning = false;
  double _startAngle = 0.0;
  double _targetAngle = 0.0;
  SpinResult? _lastResult;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 3500));
    _animation = CurvedAnimation(parent: _spinCtrl, curve: Curves.decelerate);
    _spinCtrl.addListener(() {
      setState(() {});
    });
    _spinCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _spinning = false;
          _startAngle = _targetAngle % (2 * pi);
        });
        final res = _lastResult;
        if (res != null) {
          app.voice.say('Hooray! You won ${res.title}!');
          _showWinDialog(res);
        }
      }
    });
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  void _spin({bool paid = false}) {
    if (_spinning) return;
    final res = app.game.spin(_rnd, paid: paid);
    if (res == null) {
      if (paid) {
        app.voice.say('You need 20 coins for an extra spin!');
      }
      return;
    }

    HapticFeedback.heavyImpact();
    _lastResult = res;

    final sliceAngle = 2 * pi / Wheel.slices.length;
    final winningSliceCenter = res.slice * sliceAngle + sliceAngle / 2;
    final desiredFinalPos = (3 * pi / 2) - winningSliceCenter;

    final fullSpins = 5 * 2 * pi;
    _targetAngle = _startAngle + fullSpins + ((desiredFinalPos - (_startAngle % (2 * pi))) % (2 * pi));

    setState(() {
      _spinning = true;
    });

    _spinCtrl.forward(from: 0.0);
  }

  void _showWinDialog(SpinResult res) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: kCream,
        title: Column(
          children: [
            Text(res.emoji, style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 6),
            Text('🎉 WINNER!', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kInk)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(res.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kOrange)),
            const SizedBox(height: 4),
            Text(res.detail, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: kInk)),
          ],
        ),
        actions: [
          Center(
            child: BigButton('Awesome! 🚀', () => Navigator.pop(c), color: kMint),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Live(app, (context) {
      final g = app.game;
      final currentAngle = _startAngle + (_targetAngle - _startAngle) * _animation.value;

      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Text('🎰 Lucky Spin Wheel', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kInk)),
                  const Spacer(),
                  MChip('🪙 ${g.coins}'),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                g.freeSpinReady ? 'You have 1 FREE spin today! Spin to win prizes!' : 'Spin for ${Wheel.extraSpinCost} coins for more prizes!',
                style: const TextStyle(fontSize: 13, color: kInk),
              ),
              const SizedBox(height: 16),

              SizedBox(
                width: 260,
                height: 260,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.rotate(
                      angle: currentAngle,
                      child: CustomPaint(
                        size: const Size(250, 250),
                        painter: _WheelPainter(),
                      ),
                    ),
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: kCream,
                        border: Border.all(color: kOrange, width: 3),
                        boxShadow: const [BoxShadow(color: Color(0x3D000000), blurRadius: 6)],
                      ),
                      child: const Center(child: Text('🎁', style: TextStyle(fontSize: 22))),
                    ),
                    Positioned(
                      top: 0,
                      child: CustomPaint(
                        size: const Size(24, 24),
                        painter: _PointerPainter(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              if (g.freeSpinReady)
                SizedBox(
                  width: double.infinity,
                  child: BigButton(_spinning ? 'Spinning...' : '🎁 Free Daily Spin!', _spinning ? () {} : () => _spin(paid: false), color: kOrange),
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: BigButton(
                    _spinning ? 'Spinning...' : '🎰 Extra Spin (${Wheel.extraSpinCost}🪙)',
                    _spinning ? () {} : () => _spin(paid: true),
                    color: g.coins >= Wheel.extraSpinCost ? kTeal : const Color(0xFFBDBDBD),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }
}

class _WheelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final slices = Wheel.slices;
    final sweep = 2 * pi / slices.length;

    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF3E2723));
    canvas.drawCircle(c, r * 0.96, Paint()..color = Colors.white);

    final innerR = r * 0.93;

    for (var i = 0; i < slices.length; i++) {
      final startAngle = i * sweep;
      final paint = Paint()
        ..color = slices[i].color
        ..style = PaintingStyle.fill;

      canvas.drawArc(
        Rect.fromCircle(center: c, radius: innerR),
        startAngle,
        sweep,
        true,
        paint,
      );

      canvas.drawLine(
        c,
        Offset(c.dx + innerR * cos(startAngle), c.dy + innerR * sin(startAngle)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.6)
          ..strokeWidth = 2,
      );

      final midAngle = startAngle + sweep / 2;
      final textR = innerR * 0.65;
      final tx = c.dx + textR * cos(midAngle);
      final ty = c.dy + textR * sin(midAngle);

      canvas.save();
      canvas.translate(tx, ty);
      canvas.rotate(midAngle + pi / 2);

      final tp = TextPainter(
        text: TextSpan(
          text: '${slices[i].emoji}\n${slices[i].label}',
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white, height: 1.1),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();

      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_WheelPainter old) => false;
}

class _PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(0, 0)
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(path, Paint()..color = const Color(0xFFD50000));
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_PointerPainter old) => false;
}
