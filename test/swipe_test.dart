import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/content.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/quiz.dart';
import 'package:mimo_learns/voice.dart';
import 'package:mimo_learns/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  /// Taps options until the question counts as answered (the Next button shows).
  Future<void> answer(WidgetTester tester) async {
    for (var i = 0; i < 4 && find.byType(BigButton).evaluate().isEmpty; i++) {
      await tester.ensureVisible(find.byType(OptionButton).at(i));
      await tester.tap(find.byType(OptionButton).at(i));
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(BigButton), findsOneWidget);
  }

  testWidgets(
    'the quiz: swipe right goes on once answered, swipe left goes back',
    (tester) async {
      SharedPreferences.setMockInitialValues({'senseConsent': false});
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final game = await GameState.load();
      game.markHowTo('quiz'); // the first-use hint would push the choices down
      final app = AppCtx(game, Voice(game), Ear());
      await tester.pumpWidget(
        MaterialApp(theme: mimoTheme(), home: QuizScreen(app, Subject.animals)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Question 1/'), findsOneWidget);

      // not answered yet: swiping right does nothing, and there is nothing before to go back to
      await tester.fling(find.byType(MimoTalk), const Offset(400, 0), 1000);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Question 1/'), findsOneWidget);
      await tester.fling(find.byType(MimoTalk), const Offset(-400, 0), 1000);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Question 1/'), findsOneWidget);

      // answered: swipe right moves to question 2
      await answer(tester);
      await tester.fling(find.byType(MimoTalk), const Offset(400, 0), 1000);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Question 2/'), findsOneWidget);

      // swipe left: back to question 1, still showing how it was answered (and not answerable twice)
      final answeredBefore = game.todayCorrect;
      await tester.fling(find.byType(MimoTalk), const Offset(-400, 0), 1000);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Question 1/'), findsOneWidget);
      expect(
        find.byType(BigButton),
        findsOneWidget,
        reason: 'it is shown answered',
      );
      await tester.tap(find.byType(OptionButton).first);
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        game.todayCorrect,
        answeredBefore,
        reason: 'nothing is counted twice',
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    },
  );
}
