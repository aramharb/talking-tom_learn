import 'dart:math';

import 'package:flutter/material.dart';

import 'content.dart';
import 'friend_screens.dart' show FriendPortrait;
import 'friends.dart';
import 'group_banner.dart';
import 'howto.dart';
import 'mimo_cat.dart';
import 'voices.dart';
import 'widgets.dart';

/// A colored object of the pattern game.
class PatternObject {
  final String name;
  final Color color;
  const PatternObject(this.name, this.color);
}

const kPatternObjects = [
  PatternObject('red', Color(0xFFE53935)),
  PatternObject('blue', Color(0xFF1E88E5)),
  PatternObject('yellow', Color(0xFFFFD600)),
  PatternObject('green', Color(0xFF43A047)),
  PatternObject('purple', Color(0xFF8E24AA)),
  PatternObject('orange', Color(0xFFFF9800)),
];

/// The patterns of the game, made from the group, the step and the level, so a group always has the
/// same five patterns. Easy: two colors taking turns (red, blue, red, blue). Medium: three colors,
/// or a doubled one (red, red, blue). Hard: four colors in longer rows. Older children get one more
/// object in every row.
class PatternMaker {
  /// The pattern for step [step] of group [group], as indexes into [kPatternObjects].
  static List<int> make(int group, int step, {int band = 1}) {
    final level = Content.levelOf(group); // 1 easy, 2 medium, 3 hard
    final rnd = Random(group * 7919 + step * 104729 + level * 31);
    final colors = (List<int>.generate(kPatternObjects.length, (i) => i)
      ..shuffle(rnd));
    final List<int> unit;
    switch (level) {
      case 1:
        unit = [colors[0], colors[1]];
      case 2:
        unit = step.isEven
            ? [colors[0], colors[1], colors[2]]
            : [colors[0], colors[0], colors[1]];
      default:
        unit = switch (step % 3) {
          0 => [colors[0], colors[1], colors[2], colors[3]],
          1 => [colors[0], colors[0], colors[1], colors[2]],
          _ => [colors[0], colors[1], colors[0], colors[2], colors[3]],
        };
    }
    final length = const [4, 6, 8][level - 1] + (band == 2 ? 1 : 0);
    return [for (var i = 0; i < length; i++) unit[i % unit.length]];
  }

  /// The colors on offer to build with: the ones in the pattern, plus one more on Hard.
  static List<int> palette(List<int> pattern, int group) {
    final used = pattern.toSet().toList()..sort();
    if (Content.levelOf(group) == 3) {
      final extra = [
        for (var i = 0; i < kPatternObjects.length; i++)
          if (!used.contains(i)) i,
      ];
      if (extra.isNotEmpty)
        used.add(extra[(group + pattern.length) % extra.length]);
    }
    return used;
  }
}

/// Inky's pattern game: look at a row of colored objects and make the same row below it.
class PatternScreen extends StatefulWidget implements LearningScreen {
  final AppCtx app;
  const PatternScreen(this.app, {super.key});
  @override
  State<PatternScreen> createState() => _PatternScreenState();
}

class _PatternScreenState extends State<PatternScreen>
    with SingleTickerProviderStateMixin {
  AppCtx get app => widget.app;
  static const steps = 5;
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();
  int group = 0, step = 0, score = 0, reactKey = 0;
  int? lastGroup, earned;
  late List<int> target;
  late List<int> palette;
  late List<int?> answer;
  Set<int> _wrongSlots = {};
  int attempts = 0;
  bool solved = false, finished = false;
  int _shownAt = 0;
  Mood mood = Mood.normal;
  String said = '';

  Friend get _inky => Friends.byId('octopus');

  @override
  void initState() {
    super.initState();
    _newRound();
  }

  @override
  void dispose() {
    _clock.dispose();
    app.voice.stop(notify: false);
    super.dispose();
  }

  void _newRound() {
    group = app.game.pickGroup(Subject.patterns, not: lastGroup);
    lastGroup = group;
    step = 0;
    score = 0;
    earned = null;
    finished = false;
    _setup();
  }

  void _setup() {
    target = PatternMaker.make(group, step, band: app.game.ageBand);
    palette = PatternMaker.palette(target, group);
    answer = List<int?>.filled(target.length, null);
    _wrongSlots = {};
    attempts = 0;
    solved = false;
    mood = Mood.normal;
    _shownAt = DateTime.now().millisecondsSinceEpoch;
    said = 'Look at the colors in a row. Make the same row below!';
  }

  void _speak(String text) {
    setState(() => said = text);
    app.voice.sayStyled(
      text,
      VoiceStyles.resolve(app.game.voicesFor(_inky.id)),
    );
  }

  void _put(int color) {
    if (solved) return;
    final at = answer.indexOf(null);
    if (at < 0) return;
    setState(() {
      answer[at] = color;
      _wrongSlots = {};
    });
  }

  void _remove(int slot) {
    if (solved || answer[slot] == null) return;
    setState(() {
      answer[slot] = null;
      _wrongSlots = {};
    });
  }

  void _check() {
    if (solved) return;
    if (answer.contains(null)) {
      _speak('Fill every spot first. You are almost there!');
      return;
    }
    final wrong = {
      for (var i = 0; i < target.length; i++)
        if (answer[i] != target[i]) i,
    };
    final first = attempts == 0;
    final coach = app.game.coach(
      Subject.patterns,
      wrong.isEmpty && first,
      DateTime.now().millisecondsSinceEpoch - _shownAt,
    );
    if (wrong.isEmpty) {
      app.game.recordAnswer(Subject.patterns, first);
      if (first) score++;
      setState(() {
        solved = true;
        mood = Mood.happy;
        reactKey++;
      });
      _speak(
        '${Content.pick(Content.praise)} That is exactly the same pattern!${coach == null ? '' : ' $coach'}',
      );
    } else {
      attempts++;
      app.game.recordAnswer(Subject.patterns, false);
      setState(() {
        mood = Mood.think;
        reactKey++;
        _wrongSlots = wrong;
      });
      // the right ones stay; only the ones that differ are taken out, so nothing has to start over
      Future.delayed(const Duration(milliseconds: 900), () {
        if (!mounted || solved) return;
        setState(() {
          for (final i in wrong) {
            answer[i] = null;
          }
          _wrongSlots = {};
        });
      });
      _speak(
        'Almost! ${target.length - wrong.length} are right. Look again at the others.${coach == null ? '' : ' $coach'}',
      );
    }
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
  }

  void _next() {
    app.voice.stop();
    final g = app.game;
    g.update(() {
      g.addXp(8);
      g.coins += 3;
    });
    setState(() {
      step++;
      if (step >= steps) {
        finished = true;
        earned = g.saveGroup(Subject.patterns, group, score, steps);
        g.finishRound(Subject.patterns, score, steps);
        mood = Mood.happy;
        reactKey++;
        said = 'All five patterns done! $score on the first try.';
      } else {
        _setup();
      }
    });
    if (finished)
      app.voice.sayStyled(said, VoiceStyles.resolve(g.voicesFor(_inky.id)));
  }

  @override
  Widget build(BuildContext context) {
    return ScreenScaffold(
      'Pattern Game',
      '🔷',
      app,
      howTo: ('pattern', HowTo.pattern),
      [
        GroupBanner(
          app.game,
          Subject.patterns,
          group,
          note: finished ? null : 'Pattern ${step + 1} of $steps',
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 88,
          child: Row(
            children: [
              FriendPortrait(_inky, _clock, size: 88),
              Expanded(child: Bubble(said)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (!finished) ...[
          _label('Look at this pattern'),
          _row(target, key: 'pattern-target'),
          const SizedBox(height: 12),
          _label('Make the same pattern'),
          _answerRow(),
          const SizedBox(height: 12),
          _label('Tap a color to add it'),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              for (final c in palette)
                Semantics(
                  label: kPatternObjects[c].name,
                  button: true,
                  child: GestureDetector(
                    key: ValueKey('pattern-pick-$c'),
                    onTap: () => _put(c),
                    child: _ball(kPatternObjects[c].color, 60),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (solved)
            BigButton(step == steps - 1 ? 'Finish 🏁' : 'Next pattern ▶', _next)
          else
            BigButton('Check ✅', _check),
        ] else ...[
          Material(
            color: Colors.white,
            elevation: 3,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    score == steps ? '🏆' : '🌈',
                    style: const TextStyle(fontSize: 56),
                  ),
                  Text(
                    '$score / $steps on the first try',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: kInk,
                    ),
                  ),
                  if (earned != null)
                    Text(
                      'Group ${group + 1} saved: ${'⭐' * earned!}${'☆' * (3 - earned!)}',
                      style: const TextStyle(fontSize: 14, color: kInk),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          BigButton('Next random group 🎲', () => setState(_newRound)),
          const SizedBox(height: 8),
          BigButton(
            'Back home 🏠',
            () => Navigator.of(context).maybePop(),
            color: kTeal,
          ),
        ],
      ],
    );
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      t,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: kInk,
      ),
    ),
  );

  Widget _ball(Color c, double size) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: c,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 3),
      boxShadow: const [
        BoxShadow(
          color: Color(0x44000000),
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
      ],
    ),
  );

  /// The size of one object so that the whole row fits the screen.
  double get _size => (300 / target.length).clamp(30.0, 56.0);

  Widget _row(List<int> colors, {String? key}) => Container(
    key: key == null ? null : ValueKey(key),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: kSoftShadow,
    ),
    child: Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (final c in colors) _ball(kPatternObjects[c].color, _size),
      ],
    ),
  );

  Widget _answerRow() => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: solved ? kMint : const Color(0xFFFFF3E0),
      borderRadius: BorderRadius.circular(18),
      boxShadow: kSoftShadow,
    ),
    child: Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (var i = 0; i < answer.length; i++)
          GestureDetector(
            key: ValueKey('pattern-slot-$i'),
            onTap: () => _remove(i),
            child: answer[i] == null
                ? Container(
                    width: _size,
                    height: _size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: kOrange, width: 3),
                    ),
                  )
                : Container(
                    decoration: _wrongSlots.contains(i)
                        ? BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFE53935),
                              width: 3,
                            ),
                          )
                        : null,
                    child: _ball(kPatternObjects[answer[i]!].color, _size),
                  ),
          ),
      ],
    ),
  );
}
