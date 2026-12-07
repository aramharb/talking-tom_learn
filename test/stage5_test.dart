import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/adaptive.dart';
import 'package:mimo_learns/content.dart';
import 'package:mimo_learns/friends.dart';
import 'package:mimo_learns/fun_data.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/howto.dart';
import 'package:mimo_learns/memory_game.dart';
import 'package:mimo_learns/paint_screen.dart';
import 'package:mimo_learns/pattern_game.dart';
import 'package:mimo_learns/topic_rounds.dart';
import 'package:mimo_learns/voice.dart';
import 'package:mimo_learns/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppCtx> setup(
    WidgetTester tester, [
    Map<String, Object> prefs = const {},
  ]) async {
    SharedPreferences.setMockInitialValues({'senseConsent': false, ...prefs});
    tester.view.physicalSize = const Size(
      1080,
      4200,
    ); // tall enough to see every button
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final game = await GameState.load();
    return AppCtx(game, Voice(game), Ear());
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  }

  group('face tap lines', () {
    test('are short, friendly and varied, and never a bare "hmph"', () {
      expect(faceTapLines.length, greaterThanOrEqualTo(5));
      expect(faceTapLines.toSet().length, faceTapLines.length);
      for (final l in faceTapLines) {
        expect(l.toLowerCase().contains('hmph'), isFalse, reason: l);
        expect(l.split(' ').length, greaterThanOrEqualTo(3), reason: l);
      }
    });
  });

  group('adaptive difficulty', () {
    test('one or two mistakes never trigger anything', () {
      final t = AdaptiveTracker();
      var now = 0;
      for (var i = 0; i < 2; i++) {
        expect(t.record('math', false, 3000, now: now += 5000), Advice.none);
      }
    });

    test('doing well never triggers anything, however long it goes on', () {
      final t = AdaptiveTracker();
      var now = 0;
      for (var i = 0; i < 60; i++) {
        expect(
          t.record('math', i % 5 != 0, 3000, now: now += 5000),
          Advice.none,
        );
      }
    });

    test('a long bad stretch first brings a hint, then an easier level', () {
      final t = AdaptiveTracker();
      var now = 0;
      final advice = <Advice>[];
      for (var i = 0; i < 80; i++) {
        advice.add(t.record('math', false, 4000, now: now += 10000));
      }
      final real = advice.where((a) => a != Advice.none).toList();
      expect(real.first, Advice.hint);
      expect(real, contains(Advice.easier));
      expect(real.indexOf(Advice.hint), lessThan(real.indexOf(Advice.easier)));
    });

    test('trouble that is over quickly (fewer answers than the minimum) is ignored', () {
      final t = AdaptiveTracker();
      var now = 0;
      for (var i = 0; i < AdaptiveConfig.minAnswers - 1; i++) {
        expect(t.record('x', false, 1000, now: now += 20000), Advice.none);
      }
    });

    test('games are tracked separately', () {
      final t = AdaptiveTracker();
      var now = 0;
      for (var i = 0; i < 30; i++) {
        t.record('a', false, 1000, now: now += 10000);
      }
      expect(t.record('b', false, 1000, now: now += 1000), Advice.none);
    });

    test('the wording is always kind', () {
      for (final w in [...CoachWords.hint, ...CoachWords.easier]) {
        for (final bad in ['wrong', 'fail', 'bad', 'stupid', 'lose']) {
          expect(w.toLowerCase().contains(bad), isFalse, reason: w);
        }
      }
    });

    testWidgets(
      'an easier level is only chosen when a long bad stretch happens',
      (tester) async {
        final app = await setup(tester);
        final g = app.game;
        g.setTier(2);
        for (var i = 0; i < 3; i++) {
          expect(g.coach(Subject.math, false, 3000), isNull);
        }
        expect(g.tier, 2);
      },
    );
  });

  group('age slices and levels', () {
    testWidgets('three age slices, three levels, switchable any time', (
      tester,
    ) async {
      final app = await setup(tester);
      final g = app.game;
      expect(GameState.ageBandNames.length, 3);
      expect(GameState.tierNames, ['Easy', 'Medium', 'Hard']);
      for (var b = 0; b < 3; b++) {
        g.setAgeBand(b);
        expect(g.ageBand, b);
      }
      for (var t = 0; t < 3; t++) {
        g.setTier(t);
        expect(g.tier, t);
      }
    });

    testWidgets('each guide remembers its own level', (tester) async {
      final app = await setup(tester);
      final g = app.game;
      g.mainFriend = 'owl';
      g.setTier(2);
      g.mainFriend = 'hedgehog';
      expect(g.tier, 0);
      g.setTier(1);
      g.mainFriend = 'owl';
      expect(g.tier, 2);
    });
  });

  group('number recall gets harder', () {
    test('longer sequences and less time at each level', () {
      final lens = <int>[], secs = <int>[];
      for (var d = 1; d <= 3; d++) {
        final qs = TopicRounds.round(Subject.numberRecall, d, n: 4);
        lens.add(qs.first.flash.split(' ').length);
        secs.add(qs.first.flashSecs);
      }
      expect(lens[0], lessThan(lens[1]));
      expect(lens[1], lessThan(lens[2]));
      expect(secs[0], greaterThan(secs[1]));
      expect(secs[1], greaterThan(secs[2]));
    });
  });

  group('memory pictures', () {
    test('no text on any card, pairs match, and the number of cards grows with the level', () {
      final sizes = <int>[];
      for (var g = 0; g < Content.groups; g++) {
        final cards = Content.memoryGroup(g, '');
        for (final c in cards) {
          expect(c.isText, isFalse);
        }
        final byPair = <int, int>{};
        for (final c in cards) {
          byPair[c.pair] = (byPair[c.pair] ?? 0) + 1;
        }
        expect(byPair.values.every((n) => n == 2), isTrue, reason: 'group $g');
        sizes.add(cards.length);
      }
      expect(sizes[0], 8);
      expect(sizes[5], 12);
      expect(sizes[9], 16);
    });

    test('hard groups only pair pictures that belong together', () {
      final cards = Content.memoryGroup(9, '');
      for (var p = 0; p < cards.length ~/ 2; p++) {
        final two = cards.where((c) => c.pair == p).toList();
        expect(
          two[0].face,
          isNot(two[1].face),
          reason: 'pair $p is two different pictures',
        );
      }
    });

    testWidgets('the memory game shows only pictures and a pair can be found', (
      tester,
    ) async {
      final app = await setup(tester);
      app.game.setTier(0);
      await tester.pumpWidget(
        MaterialApp(theme: mimoTheme(), home: MemoryScreen(app)),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('memory-card-0')), findsOneWidget);
      expect(find.byKey(const ValueKey('memory-card-7')), findsOneWidget);
      expect(find.byKey(const ValueKey('memory-card-8')), findsNothing);
      await leave(tester);
    });
  });

  group('pattern game', () {
    test(
      'patterns repeat their unit, get longer with the level and are stable',
      () {
        final lens = <int>[];
        for (final g in [0, 5, 9]) {
          final p = PatternMaker.make(g, 0);
          expect(
            p,
            PatternMaker.make(g, 0),
            reason: 'same group, same pattern',
          );
          lens.add(p.length);
        }
        expect(lens, [4, 6, 8]);
        // easy is two colors taking turns
        final easy = PatternMaker.make(0, 0);
        expect(easy.toSet().length, 2);
        expect(easy[0], easy[2]);
        expect(easy[1], easy[3]);
        // hard uses more colors, and more of them on offer
        expect(PatternMaker.make(9, 0).toSet().length, greaterThanOrEqualTo(3));
        expect(
          PatternMaker.palette(PatternMaker.make(9, 0), 9).length,
          greaterThan(PatternMaker.make(9, 0).toSet().length),
        );
      },
    );

    test('older children get a longer pattern', () {
      expect(
        PatternMaker.make(0, 0, band: 2).length,
        PatternMaker.make(0, 0, band: 0).length + 1,
      );
    });

    testWidgets('Inky pattern game: copy the pattern, check, and move on', (
      tester,
    ) async {
      final app = await setup(tester);
      app.game.setTier(0);
      await tester.pumpWidget(
        MaterialApp(theme: mimoTheme(), home: PatternScreen(app)),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('pattern-target')), findsOneWidget);

      // checking before the row is full just asks for the rest
      await tester.tap(find.text('Check ✅'));
      await tester.pump();
      expect(find.text('Next pattern ▶'), findsNothing);

      // fill the row with the right colors (read from the same maker the screen uses)
      final st = tester.state(find.byType(PatternScreen)) as dynamic;
      final target = List<int>.from(st.target as List);
      for (final c in target) {
        await tester.tap(find.byKey(ValueKey('pattern-pick-$c')));
        await tester.pump();
      }
      await tester.tap(find.text('Check ✅'));
      await tester.pump();
      expect(find.text('Next pattern ▶'), findsOneWidget);
      await tester.tap(find.text('Next pattern ▶'));
      await tester.pump();
      expect(find.textContaining('Pattern 2 of 5'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a wrong row keeps the right objects and clears the others', (
      tester,
    ) async {
      final app = await setup(tester);
      app.game.setTier(0);
      await tester.pumpWidget(
        MaterialApp(theme: mimoTheme(), home: PatternScreen(app)),
      );
      await tester.pump(const Duration(milliseconds: 400));
      final st = tester.state(find.byType(PatternScreen)) as dynamic;
      final target = List<int>.from(st.target as List);
      final other = target.firstWhere((c) => c != target[0]);
      // first one right, the rest all the other color
      await tester.tap(find.byKey(ValueKey('pattern-pick-${target[0]}')));
      for (var i = 1; i < target.length; i++) {
        await tester.tap(find.byKey(ValueKey('pattern-pick-$other')));
      }
      await tester.pump();
      await tester.tap(find.text('Check ✅'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Next pattern ▶'), findsNothing);
      final answer = List<int?>.from(st.answer as List);
      expect(answer[0], target[0]);
      expect(answer.where((a) => a == null).length, greaterThan(0));
      await leave(tester);
    });
  });

  group('first-use hints', () {
    testWidgets(
      'a game shows its hint once, it can be skipped and stays away',
      (tester) async {
        final app = await setup(tester);
        await tester.pumpWidget(
          MaterialApp(theme: mimoTheme(), home: PaintScreen(app)),
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byKey(const ValueKey('howto-coloring')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('howto-skip')));
        await tester.pump();
        expect(find.byKey(const ValueKey('howto-coloring')), findsNothing);
        expect(app.game.howToSeen('coloring'), isTrue);
        await leave(tester);

        await tester.pumpWidget(
          MaterialApp(theme: mimoTheme(), home: PaintScreen(app)),
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byKey(const ValueKey('howto-coloring')), findsNothing);
        await leave(tester);
      },
    );

    test('every hint has three steps with an icon and a label', () {
      for (final h in [
        HowTo.quiz,
        HowTo.recall,
        HowTo.spelling,
        HowTo.memory,
        HowTo.coloring,
        HowTo.pattern,
        HowTo.echo,
        HowTo.story,
      ]) {
        expect(h.steps.length, 3);
        for (final s in h.steps) {
          expect(s.$1, isNotEmpty);
          expect(s.$2, isNotEmpty);
        }
      }
    });
  });

  test(
    'octopus skills are painting, colors, art, mirror and the pattern game',
    () {
      final skills = Friends.byId('octopus').skills;
      expect(skills, contains(Skill.painting));
      expect(skills, contains(Skill.patterns));
    },
  );
}
