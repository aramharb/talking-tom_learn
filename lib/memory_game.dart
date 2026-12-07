import 'package:flutter/material.dart';

import 'content.dart';
import 'group_banner.dart';
import 'howto.dart';
import 'mimo_cat.dart';
import 'widgets.dart';

// ===================================================================================
// Memory Match with pictures only: turn over two cards and keep the pair when they are the same
// picture (Easy) or pictures that belong together, like a bee and honey (Medium and Hard). The
// number of cards grows with the level: 8, 12 or 16 (one pair more for 10 to 12 year olds).
// ===================================================================================
class MemoryScreen extends StatefulWidget implements LearningScreen {
  final AppCtx app;
  const MemoryScreen(this.app, {super.key});
  @override
  State<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends State<MemoryScreen> {
  AppCtx get app => widget.app;
  late List<MemoryCard> cards;
  int group = 0;
  int? lastGroup, earned;
  final List<int> up = [];
  final Set<int> matched = {};
  int moves = 0, reactKey = 0;
  bool locked = false;
  Mood mood = Mood.normal;
  int _firstAt = 0;

  @override
  void initState() {
    super.initState();
    _newRound();
  }

  void _newRound() {
    group = app.game.pickGroup(Subject.memory, not: lastGroup);
    lastGroup = group;
    earned = null;
    cards = Content.memoryGroup(group, '', band: app.game.ageBand);
    up.clear();
    matched.clear();
    moves = 0;
    locked = false;
    mood = Mood.normal;
  }

  void _flip(int i) {
    if (locked || up.contains(i) || matched.contains(i)) return;
    final c = cards[i];
    if (c.speakText.isNotEmpty) app.voice.say(c.speakText);
    if (up.isEmpty) _firstAt = DateTime.now().millisecondsSinceEpoch;
    setState(() => up.add(i));
    if (up.length != 2) return;
    moves++;
    final a = cards[up[0]], b = cards[up[1]];
    final ok = a.pair == b.pair;
    final coach = app.game.coach(
      Subject.memory,
      ok,
      DateTime.now().millisecondsSinceEpoch - _firstAt,
    );
    if (coach != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('💛 $coach'),
            duration: const Duration(seconds: 6),
          ),
        );
    }
    if (ok) {
      setState(() {
        matched.addAll(up);
        up.clear();
        mood = Mood.happy;
        reactKey++;
      });
      if (matched.length == cards.length) {
        app.game.winMemory();
        // few moves = more stars: 3 for a near-perfect game, 2 for a good one, 1 for finishing
        final pairs = cards.length ~/ 2;
        earned = app.game.saveStars(
          Subject.memory,
          group,
          moves <= pairs * 1.6 ? 3 : (moves <= pairs * 2.6 ? 2 : 1),
        );
        app.voice.say('You found them all in $moves tries! Amazing!');
      }
    } else {
      setState(() {
        locked = true;
        mood = Mood.think;
      });
      Future.delayed(const Duration(milliseconds: 1000), () {
        if (!mounted) return;
        setState(() {
          up.clear();
          locked = false;
          mood = Mood.normal;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const cols = 4;
    final won = matched.length == cards.length;
    final related = Content.levelOf(group) > 1;
    return ScreenScaffold(
      'Memory Match',
      '🧠',
      app,
      howTo: ('memory', HowTo.memory),
      [
        MimoTalk(
          app,
          mood,
          reactKey: reactKey,
          hint: related
              ? 'Find pictures that belong together!'
              : 'Find two pictures that are the same!',
        ),
        GroupBanner(app.game, Subject.memory, group),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            'Tries: $moves   ·   Pairs: ${matched.length ~/ 2}/${cards.length ~/ 2}',
            style: const TextStyle(fontSize: 14, color: kInk),
          ),
        ),
        for (var r = 0; r < cards.length; r += cols)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                for (var i = r; i < r + cols; i++) ...[
                  if (i > r) const SizedBox(width: 8),
                  Expanded(
                    child: i < cards.length
                        ? _card(i)
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        if (won) ...[
          const SizedBox(height: 12),
          Text(
            '🎉 You won! +10 🪙${earned == null ? '' : '   Group ${group + 1} saved: ${'⭐' * earned!}${'☆' * (3 - earned!)}'}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: kInk,
            ),
          ),
          const SizedBox(height: 8),
          BigButton('Next random group 🎲', () => setState(_newRound)),
        ],
      ],
    );
  }

  Widget _card(int i) {
    final c = cards[i];
    final shown = up.contains(i) || matched.contains(i);
    return AspectRatio(
      aspectRatio: 0.85,
      child: Material(
        color: matched.contains(i) ? kMint : (shown ? Colors.white : kOrange),
        elevation: 3,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: ValueKey('memory-card-$i'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => _flip(i),
          child: Center(
            child: FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Text(
                  shown ? c.face : '❓',
                  style: const TextStyle(fontSize: 40),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
