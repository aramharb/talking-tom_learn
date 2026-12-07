import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/content.dart';
import 'package:mimo_learns/data.dart';
import 'package:mimo_learns/friend_screens.dart';
import 'package:mimo_learns/friends.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/quiz.dart';
import 'package:mimo_learns/topic_rounds.dart';
import 'package:mimo_learns/voice.dart';
import 'package:mimo_learns/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The topics that are plain question rounds (they have groups).
final _quizSubjects = <Subject>{
  for (final f in Friends.all)
    for (final s in f.skills)
      if (skillScreen(s, _dummy) is QuizScreen)
        (skillScreen(s, _dummy) as QuizScreen).subject,
};

late AppCtx _dummy;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    final game = await GameState.load();
    _dummy = AppCtx(game, Voice(game), Ear());
  });

  test(
    'every written bank has at least 10 full groups of different questions',
    () {
      for (final s in Subject.values) {
        if (!TopicRounds.hasBank(s)) continue;
        final rows = TopicRounds.bank(s);
        expect(
          rows.length,
          greaterThanOrEqualTo(Content.groups * TopicRounds.groupSize),
          reason: '${s.name} has ${rows.length}',
        );
        expect(
          {for (final r in rows) r[0]}.length,
          rows.length,
          reason: '${s.name} repeats a question',
        );
        for (final r in rows) {
          final opts = [r[1], r[2], r[3], r[4]];
          expect(opts.toSet().length, 4, reason: '${s.name}: ${r[0]} $opts');
          expect(r[5], isNotEmpty);
        }
      }
    },
  );

  test('no banked question is in two groups', () {
    for (final s in Subject.values) {
      if (!TopicRounds.hasBank(s)) continue;
      final seen = <String>{};
      for (var g = 0; g < Content.groups; g++) {
        for (final q in Content.groupRound(s, g, 'en')) {
          expect(
            seen.add(q.prompt),
            isTrue,
            reason: '${s.name} group $g repeats "${q.prompt}"',
          );
        }
      }
    }
  });

  test(
    'a group always has the same questions, and different groups differ',
    () {
      for (final s in Subject.values) {
        if (s == Subject.echo || s == Subject.spelling || s == Subject.memory)
          continue;
        final a = Content.groupRound(
          s,
          3,
          'fr',
        ).map((q) => '${q.prompt}|${q.big}|${q.flash}|${q.options}').toList();
        final b = Content.groupRound(
          s,
          3,
          'fr',
        ).map((q) => '${q.prompt}|${q.big}|${q.flash}|${q.options}').toList();
        expect(a, b, reason: '${s.name} is not stable');
        expect(a, isNotEmpty);
        final c = Content.groupRound(
          s,
          4,
          'fr',
        ).map((q) => '${q.prompt}|${q.big}|${q.flash}|${q.options}').toList();
        expect(c, isNot(a), reason: '${s.name} groups 3 and 4 are identical');
      }
    },
  );

  test(
    'every topic of every character has 10 groups, each with real questions',
    () {
      expect(_quizSubjects.length, greaterThanOrEqualTo(30));
      for (final s in _quizSubjects) {
        for (var g = 0; g < Content.groups; g++) {
          final qs = Content.groupRound(s, g, 'es');
          expect(
            qs.length,
            greaterThanOrEqualTo(4),
            reason: '${s.name} group $g',
          );
          for (final q in qs) {
            expect(
              q.options.toSet().length,
              q.options.length,
              reason: '${s.name} g$g ${q.prompt}',
            );
            expect(q.answer, inInclusiveRange(0, q.options.length - 1));
          }
        }
      }
    },
  );

  test(
    'spelling, memory, echo, painting and stories each have 10 fixed groups',
    () {
      final spellSets = <String>{};
      for (var g = 0; g < Content.groups; g++) {
        final a = Content.spellingGroup(g).map((w) => w.word).toList();
        expect(
          a,
          Content.spellingGroup(g).map((w) => w.word).toList(),
          reason: 'spelling $g is stable',
        );
        expect(a.length, 6);
        expect(a.toSet().length, 6);
        spellSets.add(a.join(','));
        for (final lang in ['en', 'fr', 'es', 'ar']) {
          final cards = Content.memoryGroup(g, lang);
          expect(
            cards.map((c) => c.face).toList(),
            Content.memoryGroup(g, lang).map((c) => c.face).toList(),
          );
          expect(cards.length, greaterThanOrEqualTo(8));
          final echo = Content.echoGroup(lang, g);
          expect(echo.length, 5, reason: 'echo $lang $g');
          expect(echo.toSet().length, 5, reason: 'echo $lang $g repeats');
          expect(echo.every((p) => p.trim().isNotEmpty), isTrue);
        }
        final paint = Content.paintGroup(g);
        expect(paint.length, 5);
        expect(paint.every((p) => p.length == 2 && p[1].isNotEmpty), isTrue);
      }
      expect(
        spellSets.length,
        Content.groups,
        reason: 'every spelling group is different',
      );
      expect(
        {
          for (var g = 0; g < Content.groups; g++)
            Content.echoGroup('en', g).join(),
        }.length,
        Content.groups,
      );
    },
  );

  test('the stories are spread over 10 groups of five', () async {
    SharedPreferences.setMockInitialValues({});
    final g = await GameState.load();
    final all = <int>{};
    for (var k = 0; k < Content.groups; k++) {
      final ids = g.storyGroup(k);
      expect(ids.length, 5, reason: 'group $k');
      all.addAll(ids);
    }
    expect(
      all.length,
      kStories.length,
      reason: 'every story is in exactly one group',
    );
    // reading four of five does not finish the group; the fifth does, once, and pays coins
    final ids = g.storyGroup(2);
    final coins0 = g.coins;
    for (final i in ids.take(4)) {
      expect(g.markStoryRead(i), isFalse);
    }
    expect(g.groupStars(Subject.stories, 2), 0);
    expect(g.markStoryRead(ids.last), isTrue);
    expect(g.coins, coins0 + 15);
    expect(g.groupStars(Subject.stories, 2), 3);
    expect(g.markStoryRead(ids.last), isFalse, reason: 'no second reward');
    expect(g.groupsDone(Subject.stories), 1);
    // an unfinished group is offered before a finished one
    for (var i = 0; i < 40; i++) {
      expect(g.pickStoryGroup(), isNot(2));
    }
  });

  test('made-up topics get harder with the group number', () {
    expect(Content.levelOf(0), 1);
    expect(Content.levelOf(5), 2);
    expect(Content.levelOf(9), 3);
  });

  group('saved progress', () {
    late GameState g;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      g = await GameState.load();
    });

    test(
      'groups start unplayed, and a result is saved with the best stars kept',
      () {
        expect(g.groupsDone(Subject.animals), 0);
        expect(g.topicLevel(Subject.animals), 1);
        expect(g.saveGroup(Subject.animals, 2, 5, 5), 3);
        expect(g.saveGroup(Subject.animals, 2, 1, 5), 1);
        expect(
          g.groupStars(Subject.animals, 2),
          3,
          reason: 'a worse try never lowers the best',
        );
        expect(g.groupsDone(Subject.animals), 1);
        expect(g.topicLevel(Subject.animals), 2);
        expect(g.groupsDone(Subject.plants), 0, reason: 'topics are separate');
      },
    );

    test('the next group is random, unplayed first, and never the same twice in a row', () {
      // the groups come from the chosen level (Easy, Medium or Hard)
      for (var t = 0; t < 3; t++) {
        for (var level = 0; level < t; level++) { for (final group in g.tierGroups(level)) { g.saveStars(Subject.math, group, 3); } }
        final mine = g.tierGroups(t);
        final seen = <int>{};
        for (var i = 0; i < 200; i++) {
          seen.add(g.pickGroup(Subject.math));
        }
        expect(
          seen,
          mine.toSet(),
          reason: 'all the groups of level $t, and only those, can come up',
        );
      }
      expect(
        {for (var t = 0; t < 3; t++) ...g.tierGroups(t)}.length,
        Content.groups,
        reason: 'three levels cover every group',
      );

      g.setTier(2);
      final hard = g.tierGroups(2);
      for (final played in hard.take(hard.length - 1)) {
        g.saveGroup(Subject.math, played, 4, 5);
      }
      for (var i = 0; i < 50; i++) {
        expect(
          g.pickGroup(Subject.math),
          hard.last,
          reason: 'the only unplayed group comes first',
        );
      }
      expect(g.tierDone(Subject.math, 2), isFalse);
      g.saveGroup(Subject.math, hard.last, 3, 5);
      expect(g.tierDone(Subject.math, 2), isTrue);
      for (var i = 0; i < 100; i++) {
        expect(g.pickGroup(Subject.math, not: hard.first), isNot(hard.first));
      }
    });
  });

  testWidgets(
    'the quiz shows its group, saves it when finished and offers the next random group',
    (tester) async {
      SharedPreferences.setMockInitialValues({'senseConsent': false});
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final game = await GameState.load();
      final app = AppCtx(game, Voice(game), Ear());
      await tester.pumpWidget(
        MaterialApp(theme: mimoTheme(), home: QuizScreen(app, Subject.animals)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('group-banner')), findsOneWidget);
      expect(find.textContaining('Group'), findsWidgets);
      expect(find.textContaining('of 10'), findsOneWidget);

      // answer every question, then the result is saved (a wrong try is not an answer yet, so tap
      // options until the Next button shows)
      for (var i = 0; i < TopicRounds.groupSize; i++) {
        for (
          var o = 0;
          o < 4 && find.byType(BigButton).evaluate().isEmpty;
          o++
        ) {
          await tester.ensureVisible(find.byType(OptionButton).at(o));
          await tester.tap(find.byType(OptionButton).at(o));
          await tester.pump(const Duration(milliseconds: 200));
        }
        await tester.ensureVisible(find.byType(BigButton).first);
        await tester.tap(find.byType(BigButton).first);
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.textContaining('saved'), findsOneWidget);
      expect(find.textContaining('Next random group'), findsOneWidget);
      expect(game.groupsDone(Subject.animals), lessThanOrEqualTo(1));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    },
  );
}
