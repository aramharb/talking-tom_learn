import 'dart:math';

import 'package:flutter/material.dart';

import 'content.dart';
import 'friends.dart';
import 'group_banner.dart';
import 'onboarding.dart' show FriendPortraitView;
import 'voices.dart';
import 'widgets.dart';

/// Penalty shootout against Bao the panda, the keeper. Five kicks: tap a spot in the goal to shoot.
///
/// There are 10 groups. In higher groups the keeper reads your shots better: it more often dives
/// to the spot you shoot at most. Scoring saves the group with 1 to 3 stars.
class PenaltyScreen extends StatefulWidget implements LearningScreen {
  final AppCtx app;
  const PenaltyScreen(this.app, {super.key});
  @override
  State<PenaltyScreen> createState() => _PenaltyScreenState();
}

class _PenaltyScreenState extends State<PenaltyScreen> with SingleTickerProviderStateMixin {
  AppCtx get app => widget.app;
  static const kicks = 5;
  late final AnimationController _clock = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();
  final Random _rnd = Random();
  final List<int> _shots = []; // the spots shot at so far (0..5)

  int group = 0;
  int? lastGroup, earned;
  int kick = 0, goals = 0;
  int? aim, dive; // where the player shot and where the keeper dived
  bool? scored;

  /// How often the keeper reads the player, from 15% in the first group to 78% in the last.
  double get readChance => 0.15 + 0.07 * group;

  bool get done => kick >= kicks && aim == null;
  Friend get _bao => Friends.byId('panda');

  @override
  void initState() {
    super.initState();
    _newGame();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _newGame() {
    group = app.game.pickGroup(Subject.penalty, not: lastGroup);
    lastGroup = group;
    earned = null;
    kick = 0;
    goals = 0;
    aim = null;
    dive = null;
    scored = null;
    _shots.clear();
  }

  void _say(String text) => app.voice.sayStyled(text, VoiceStyles.resolve(app.game.voicesFor(_bao.id)));

  /// The spot the player has shot at most so far (null before the first kick).
  int? get _favourite {
    if (_shots.isEmpty) return null;
    final counts = <int, int>{};
    for (final s in _shots) {
      counts[s] = (counts[s] ?? 0) + 1;
    }
    return counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  void _shoot(int zone) {
    if (aim != null || kick >= kicks) return;
    final fav = _favourite;
    final int d = (fav != null && _rnd.nextDouble() < readChance) ? fav : _rnd.nextInt(6);
    final ok = d != zone;
    app.game.recordAnswer(Subject.penalty, ok);
    setState(() {
      aim = zone;
      dive = d;
      scored = ok;
      if (ok) goals++;
      _shots.add(zone);
    });
    _say(ok ? 'Goal! What a shot!' : 'Saved! Nice try.');
  }

  void _next() {
    setState(() {
      kick++;
      aim = null;
      dive = null;
      scored = null;
    });
    if (kick >= kicks) {
      app.game.finishRound(Subject.penalty, goals, kicks);
      setState(() => earned = app.game.saveGroup(Subject.penalty, group, goals, kicks));
      _say(goals == kicks ? 'Perfect! Five goals out of five!' : 'Full time! You scored $goals out of $kicks.');
    }
  }

  // Goal layout: 3 columns by 2 rows. Alignments of the keeper and ball for each spot.
  static Alignment _spot(int z) => Alignment([-0.7, 0.0, 0.7][z % 3], z < 3 ? -0.45 : 0.55);

  @override
  Widget build(BuildContext context) {
    return Live(app, (context) {
      return ScreenScaffold('Penalty Shootout', '🥅', app, [
        GroupBanner(app.game, Subject.penalty, group,
            note: done ? 'Full time' : 'Kick ${min(kick + 1, kicks)} of $kicks · $goals scored · keeper reads you ${(readChance * 100).round()}%'),
        const SizedBox(height: 8),
        // the goal: the keeper stands in it, and each of the six spots can be tapped
        AspectRatio(
          aspectRatio: 1.7,
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF81C784), Color(0xFF388E3C)]),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white, width: 5),
            ),
            child: Stack(children: [
              Column(children: [
                for (var row = 0; row < 2; row++)
                  Expanded(
                    child: Row(children: [
                      for (var col = 0; col < 3; col++)
                        Expanded(
                          child: GestureDetector(
                            key: ValueKey('zone-${row * 3 + col}'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _shoot(row * 3 + col),
                            child: Container(
                              margin: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: aim == row * 3 + col ? (scored == true ? const Color(0x6600E676) : const Color(0x66FF5252)) : const Color(0x22FFFFFF),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0x55FFFFFF), width: 1.5),
                              ),
                            ),
                          ),
                        ),
                    ]),
                  ),
              ]),
              // the keeper, Bao: dives to a spot after each shot
              IgnorePointer(
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOut,
                  alignment: dive == null ? const Alignment(0, 0.5) : _spot(dive!),
                  child: AnimatedRotation(
                    duration: const Duration(milliseconds: 350),
                    turns: dive == null ? 0 : ([-0.1, 0.0, 0.1][dive! % 3]),
                    child: FriendPortraitView(_bao, _clock, size: 110),
                  ),
                ),
              ),
              // the ball lands in the spot that was shot at
              if (aim != null)
                IgnorePointer(child: Align(alignment: _spot(aim!), child: const Text('⚽', style: TextStyle(fontSize: 34)))),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        if (!done && aim == null)
          const Text('Tap a spot in the goal to shoot!',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kInk)),
        if (aim != null) ...[
          Text(scored == true ? '⚽ GOAL!' : '🧤 SAVED!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: scored == true ? const Color(0xFF2E7D32) : const Color(0xFFC62828))),
          const SizedBox(height: 8),
          BigButton(kick == kicks - 1 ? 'Full time 🏁' : 'Next kick ▶', _next),
        ],
        if (done) ...[
          Material(
            color: Colors.white,
            elevation: 3,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(children: [
                Text(goals == kicks ? '🏆' : (goals >= 3 ? '⚽' : '💪'), style: const TextStyle(fontSize: 48)),
                Text('$goals / $kicks goals', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: kInk)),
                if (earned != null)
                  Text('Group ${group + 1} saved: ${'⭐' * earned!}${'☆' * (3 - earned!)}',
                      style: const TextStyle(fontSize: 14, color: kInk)),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          BigButton('Next random group 🎲', () => setState(_newGame)),
          const SizedBox(height: 8),
          BigButton('Back home 🏠', () => Navigator.of(context).maybePop(), color: kTeal),
        ],
      ]);
    });
  }
}
