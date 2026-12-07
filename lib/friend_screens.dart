import 'dart:math';

import 'package:flutter/material.dart';

import 'content.dart';
import 'echo.dart';
import 'extra.dart';
import 'friends.dart';
import 'game_state.dart';
import 'games.dart';
import 'paint_screen.dart';
import 'pattern_game.dart';
import 'penalty.dart';
import 'quiz.dart';
import 'toon.dart';
import 'voices.dart';
import 'widgets.dart';

/// The quiz behind each topic that is a plain question round.
const _quizSubjects = <Skill, Subject>{
  Skill.math: Subject.math,
  Skill.counting: Subject.counting,
  Skill.clock: Subject.clock,
  Skill.science: Subject.science,
  Skill.language: Subject.language,
  Skill.animals: Subject.animals,
  Skill.plants: Subject.plants,
  Skill.chemistry: Subject.chemistry,
  Skill.space: Subject.space,
  Skill.body: Subject.body,
  Skill.bigMath: Subject.bigMath,
  Skill.geometry: Subject.geometry,
  Skill.teasers: Subject.teasers,
  Skill.landmarks: Subject.landmarks,
  Skill.traditions: Subject.traditions,
  Skill.atlas: Subject.atlas,
  Skill.flags: Subject.flags,
  Skill.sentences: Subject.sentences,
  Skill.opposites: Subject.opposites,
  Skill.rhymes: Subject.rhymes,
  Skill.colorLab: Subject.colorLab,
  Skill.artists: Subject.artists,
  Skill.symmetry: Subject.symmetry,
  Skill.patterns: Subject.patterns,
  Skill.numberRecall: Subject.numberRecall,
  Skill.missing: Subject.missing,
  Skill.oddOne: Subject.oddOne,
  Skill.wordRecall: Subject.wordRecall,
  Skill.football: Subject.football,
  Skill.rules: Subject.rules,
  Skill.worldCup: Subject.worldCup,
  Skill.legends: Subject.legends,
  Skill.missingLetter: Subject.missingLetter,
  Skill.grammar: Subject.grammar,
  Skill.abcOrder: Subject.abcOrder,
  Skill.wordMatch: Subject.wordMatch,
};

String skillEmoji(Skill s) => switch (s) {
  Skill.math => '➕',
  Skill.counting => '🔢',
  Skill.clock => '🕒',
  Skill.science => '🔬',
  Skill.language => '🗣️',
  Skill.spelling => '🔤',
  Skill.memory => '🧠',
  Skill.echo => '🎤',
  Skill.stories => '📖',
  Skill.painting => '🎨',
  Skill.penalty => '🥅',
  _ => _quizSubjects[s]!.emoji,
};

/// Short names: they must fit under a button in the fixed bottom row.
String skillLabel(Skill s) => switch (s) {
  Skill.math => 'Math',
  Skill.counting => 'Counting',
  Skill.clock => 'Clock',
  Skill.science => 'Science',
  Skill.language => 'Languages',
  Skill.spelling => 'Spelling',
  Skill.memory => 'Memory',
  Skill.echo => 'Echo',
  Skill.stories => 'Stories',
  Skill.painting => 'Painting',
  Skill.animals => 'Animals',
  Skill.plants => 'Plants',
  Skill.chemistry => 'Chemistry',
  Skill.space => 'Space',
  Skill.body => 'Body',
  Skill.bigMath => 'Big Math',
  Skill.geometry => 'Geometry',
  Skill.teasers => 'Brain',
  Skill.landmarks => 'Landmarks',
  Skill.traditions => 'Culture',
  Skill.atlas => 'Atlas',
  Skill.flags => 'Flags',
  Skill.sentences => 'Sentences',
  Skill.opposites => 'Opposites',
  Skill.rhymes => 'Rhymes',
  Skill.colorLab => 'Colors',
  Skill.artists => 'Gallery',
  Skill.symmetry => 'Mirror',
  Skill.patterns => 'Patterns',
  Skill.numberRecall => 'Numbers',
  Skill.missing => 'Missing',
  Skill.oddOne => 'Odd One',
  Skill.wordRecall => 'Words',
  Skill.missingLetter => 'Letters',
  Skill.grammar => 'Grammar',
  Skill.abcOrder => 'ABC',
  Skill.wordMatch => 'Match',
  Skill.football => 'Football',
  Skill.rules => 'Rules',
  Skill.worldCup => 'World Cup',
  Skill.legends => 'Legends',
  Skill.penalty => 'Penalty',
};

Widget skillScreen(Skill s, AppCtx app) => switch (s) {
  Skill.spelling => SpellingScreen(app),
  Skill.memory => MemoryScreen(app),
  Skill.echo => EchoScreen(app),
  Skill.stories => StoryScreen(app),
  Skill.painting => PaintScreen(app),
  Skill.patterns => PatternScreen(app),
  Skill.penalty => PenaltyScreen(app),
  _ => QuizScreen(app, _quizSubjects[s]!),
};

Color skillColor(Skill s) => switch (s) {
  Skill.math => const Color(0xFF4CAF50),
  Skill.counting => const Color(0xFFFF9800),
  Skill.clock => const Color(0xFF00ACC1),
  Skill.science => const Color(0xFF0288D1),
  Skill.language => const Color(0xFF8E24AA),
  Skill.spelling => const Color(0xFFE91E63),
  Skill.memory => const Color(0xFF3F51B5),
  Skill.echo => const Color(0xFFFF5722),
  Skill.stories => const Color(0xFF7B1FA2),
  Skill.painting => const Color(0xFFD81B60),
  _ => const [
    Color(0xFF26A69A),
    Color(0xFFEF6C00),
    Color(0xFF5C6BC0),
    Color(0xFFAD1457),
    Color(0xFF2E7D32),
  ][s.index % 5],
};

/// A custom button displaying a character's specific skill/ability icon and label.
class CharacterSkillChip extends StatelessWidget {
  final Skill skill;
  final String? characterName;
  final VoidCallback onTap;
  final bool compact;

  const CharacterSkillChip({
    super.key,
    required this.skill,
    required this.onTap,
    this.characterName,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = skillColor(skill);
    final emoji = skillEmoji(skill);
    final label = skillLabel(skill);

    return Semantics(
      button: true,
      label: characterName != null ? "$characterName's $label ability" : label,
      child: Material(
        color: color,
        elevation: 3,
        shadowColor: color.withValues(alpha: 0.4),
        shape: const StadiumBorder(
          side: BorderSide(color: Colors.white, width: 1.5),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 10,
              vertical: compact ? 4 : 5,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(emoji, style: TextStyle(fontSize: compact ? 12 : 14)),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: compact ? 11 : 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    shadows: const [
                      Shadow(
                        color: Color(0x66000000),
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A character standing still, e.g. in a list. Locked friends are shown as a dark silhouette.
class FriendPortrait extends StatelessWidget {
  final Friend friend;
  final Listenable clock;
  final double size;
  final bool locked;
  const FriendPortrait(
    this.friend,
    this.clock, {
    super.key,
    this.size = 96,
    this.locked = false,
  });

  @override
  Widget build(BuildContext context) {
    final picture = ToonCharacter(
      toon: friend.toon,
      size: size,
      clock: clock,
      stateOf: () =>
          ToonIdle.of(friend.toon, DateTime.now().millisecondsSinceEpoch),
    );
    if (!locked) return picture;
    return Stack(
      alignment: Alignment.center,
      children: [
        ColorFiltered(
          colorFilter: const ColorFilter.mode(
            Color(0xFF3A3550),
            BlendMode.srcATop,
          ),
          child: picture,
        ),
        const Text('🔒', style: TextStyle(fontSize: 26)),
      ],
    );
  }
}

/// What a friend can teach. Picking a skill opens it.
Future<void> showSkillSheet(
  BuildContext context,
  AppCtx app,
  Friend friend, {
  void Function(Widget screen)? onOpen,
  VoidCallback? onSpeak,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: kCream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${friend.emoji} ${friend.name} teaches ${friend.role.toLowerCase()}',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: kInk,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              friend.gear,
              style: const TextStyle(fontSize: 13, color: kInk),
            ),
            const SizedBox(height: 12),
            for (final s in friend.skills)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: BigButton('${skillEmoji(s)} ${skillLabel(s)}', () {
                    Navigator.of(ctx).pop();
                    onSpeak?.call();
                    app.voice.sayStyled(
                      "Let's do some ${skillLabel(s).toLowerCase()} together!",
                      VoiceStyles.resolve(app.game.voicesFor(friend.id)),
                    );
                    final screen = skillScreen(s, app);
                    if (onOpen != null) {
                      onOpen(screen);
                    } else {
                      openScreen(context, app, screen);
                    }
                  }, color: skillColor(s)),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// The question or game subject behind each topic (every topic has Content.groups groups).
Subject skillSubject(Skill s) => switch (s) {
  Skill.spelling => Subject.spelling,
  Skill.memory => Subject.memory,
  Skill.echo => Subject.echo,
  Skill.stories => Subject.stories,
  Skill.painting => Subject.painting,
  Skill.penalty => Subject.penalty,
  _ => _quizSubjects[s]!,
};

/// How many tasks (groups of questions, stories, challenges...) a character's topics have been
/// finished, out of all of them: (done, total).
(int, int) characterProgress(GameState g, Friend f) {
  var done = 0;
  for (final s in f.skills) {
    done += g.groupsDone(skillSubject(s));
  }
  return (done, f.skills.length * Content.groups);
}

/// All the friends: who is on stage, who is unlocked, and what level unlocks the rest.
class FriendsScreen extends StatefulWidget {
  final AppCtx app;
  const FriendsScreen(this.app, {super.key});
  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen>
    with SingleTickerProviderStateMixin {
  AppCtx get app => widget.app;
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();

  @override
  void initState() {
    super.initState();
    // opening the roster clears the "new friend" dot
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) app.game.markFriendsSeen();
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Live(app, (context) {
      final g = app.game;
      final next = Friends.all.where((f) => !g.isUnlocked(f)).toList()
        ..sort((a, b) => a.unlockLevel.compareTo(b.unlockLevel));
      return ScreenScaffold('Friends', '🐾', app, [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Level ${g.level} · ${g.xpInLevel}/100 XP',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: kInk,
                ),
              ),
              const SizedBox(height: 6),
              ProgressBar(g.xpInLevel / 100, kOrange),
              const SizedBox(height: 6),
              Text(
                next.isEmpty
                    ? 'You unlocked every friend! 🎉'
                    : 'Next friend: ${next.first.emoji} ${next.first.name} at level ${next.first.unlockLevel}. Answer questions to earn XP!',
                style: const TextStyle(fontSize: 13, color: kInk),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final f in Friends.all) _card(f),
      ]);
    });
  }

  /// Choosing a character makes it the guide and goes straight back to the home page, where
  /// that character is now on stage (also when it already was the guide).
  void _pickGuide(Friend f) {
    final g = app.game;
    if (g.mainFriend != f.id) g.chooseGuide(f.id);
    Navigator.of(context).maybePop();
  }

  Widget _card(Friend f) {
    final g = app.game;
    final open = g.isUnlocked(f);
    final onStage = g.team.contains(f.id);
    // tapping anywhere on an unlocked card is the same as pressing its "Make my guide" button
    return GestureDetector(
      key: ValueKey('card-${f.id}'),
      behavior: HitTestBehavior.opaque,
      onTap: open ? () => _pickGuide(f) : null,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: onStage ? kMint : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: open ? const Color(0xFFFFCC80) : const Color(0xFFBDBDBD),
            width: 2,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FriendPortrait(f, _clock, size: 100, locked: !open),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    open ? '${f.emoji} ${f.name}' : '❓ Mystery friend',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: kInk,
                    ),
                  ),
                  Text(
                    open ? f.role : 'Unlocks at level ${f.unlockLevel}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: open ? kTeal : const Color(0xFF757575),
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (open) ...[
                    // how much of this character's tasks are completed (groups finished in its topics)
                    Builder(
                      builder: (_) {
                        final (done, total) = characterProgress(g, f);
                        final pct = total == 0 ? 0.0 : done / total;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: ProgressBar(pct, kTeal, height: 8),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${(pct * 100).round()}%',
                                  key: ValueKey('progress-${f.id}'),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: kInk,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '$done of $total tasks completed',
                              style: const TextStyle(fontSize: 12, color: kInk),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    MChip(
                      g.mainFriend == f.id ? '⭐ My guide' : 'Make my guide',
                      bg: g.mainFriend == f.id
                          ? const Color(0xFFFFF59D)
                          : Colors.white,
                      onTap: () => _pickGuide(f),
                    ),
                  ] else
                    Text(
                      'Keep learning to reach level ${f.unlockLevel} (${max(0, (f.unlockLevel - 1) * 100 - g.xp)} XP to go).',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF616161),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
