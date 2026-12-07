import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/content.dart';
import 'package:mimo_learns/data.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/games.dart';
import 'package:mimo_learns/visuals.dart';
import 'package:mimo_learns/voice.dart';
import 'package:mimo_learns/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppCtx> setup(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final game = await GameState.load();
    game.update(() => game.sound = false);
    return AppCtx(game, Voice(game), Ear());
  }

  group('time in words', () {
    test('says the time the way people do', () {
      expect(Content.timeInWords(3, 0), "three o'clock");
      expect(Content.timeInWords(3, 15), 'a quarter past three');
      expect(Content.timeInWords(3, 30), 'half past three');
      expect(Content.timeInWords(3, 45), 'a quarter to four');
      expect(Content.timeInWords(12, 45), 'a quarter to one');
      expect(Content.timeInWords(9, 5), 'five past nine');
      expect(Content.timeInWords(9, 55), 'five to ten');
      expect(Content.timeInWords(7, 20), 'twenty past seven');
    });

    test('clock questions carry the words', () {
      for (var g = 0; g < Content.groups; g++) {
        for (final q in Content.groupRound(Subject.clock, g, 'en')) {
          expect(q.timeText, startsWith("It's "));
          expect(q.explain, contains(q.timeText));
        }
      }
    });
  });

  group('math tricks', () {
    test('7 + 5 lands on 12 on the clock', () {
      final t = MathTrick.parse('7 + 5')!;
      expect(t.result, 12);
      expect(t.onClock, isTrue);
      expect(t.steps, 5);
    });

    test('big sums have no picture, small ones do', () {
      expect(MathTrick.parse('120 + 45'), isNull);
      expect(MathTrick.parse('9 + 9'), isNotNull);
      expect(MathTrick.parse('9 + 5')!.onClock, isFalse);
      expect(MathTrick.parse('9 + 12'), isNull);
      expect(MathTrick.parse('14 − 6')!.result, 8);
      expect(MathTrick.parse('4 × 5')!.steps, 4);
      expect(MathTrick.parse('4 ÷ 2'), isNull);
    });

    test('easy math questions come with a trick', () {
      final qs = [
        for (var g = 0; g < 4; g++)
          ...Content.groupRound(Subject.math, g, 'en', band: 0),
      ];
      expect(qs.where((q) => q.trick != null), isNotEmpty);
    });
  });

  group('spelling clues', () {
    test('every word has a clue that does not give the word away', () {
      for (final s in kSpellWords) {
        final clue = kSpellClues[s.word];
        expect(clue, isNotNull, reason: s.word);
        expect(
          clue!.toLowerCase().contains(s.word),
          isFalse,
          reason: '${s.word}: $clue',
        );
      }
    });
  });

  testWidgets(
    'spelling shows a picture and builds the word from letter tiles (medium)',
    (tester) async {
      final app = await setup(tester);
      tester.view.physicalSize = const Size(
        1080,
        4200,
      ); // tall enough to see every button
      for (final group in app.game.tierGroups(0)) { app.game.saveStars(Subject.spelling, group, 3); }
      await tester.pumpWidget(
        MaterialApp(theme: mimoTheme(), home: SpellingScreen(app)),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('spell-picture')), findsOneWidget);
      expect(find.byKey(const ValueKey('spell-slot-0')), findsOneWidget);
      expect(find.byKey(const ValueKey('spell-tile-0')), findsOneWidget);
      // tapping a tile puts its letter in the first empty box
      await tester.tap(find.byKey(const ValueKey('spell-tile-0')));
      await tester.pump(const Duration(milliseconds: 100));
      final first = find.descendant(
        of: find.byKey(const ValueKey('spell-slot-0')),
        matching: find.byType(Text),
      );
      expect((tester.widget(first) as Text).data, isNotEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(
        const Duration(seconds: 3),
      ); // (the speech bubble hides 1.2 s after talking)
    },
  );

  testWidgets('the math picture counts and ends on the total', (tester) async {
    final app = await setup(tester);
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: mimoTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: MathTrickView(
              app,
              MathTrick.parse('7 + 5')!,
              onDone: () => done = true,
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 80 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(done, isTrue);
    expect(
      (tester.widget(
        find.byKey(const ValueKey('math-trick-total')),
      ) as Text).data,
      '12',
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(
      const Duration(seconds: 3),
    ); // (the speech bubble hides 1.2 s after talking)
  });

  test('age bands choose the difficulty and include hard', () {
    for (var g = 0; g < Content.groups; g++) {
      for (var band = 0; band < 3; band++) {
        expect(Content.bandLevel(g, band), inInclusiveRange(1, 3));
      }
    }
    expect(Content.bandLevel(0, 0), 1);
    expect(Content.bandLevel(0, 2), 2);
  });
}
