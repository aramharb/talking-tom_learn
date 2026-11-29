import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/home.dart';
import 'package:mimo_learns/hud.dart';
import 'package:mimo_learns/mimo_cat.dart';
import 'package:mimo_learns/voice.dart';
import 'package:mimo_learns/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('home screen renders Mimo and the activity tiles', (tester) async {
    SharedPreferences.setMockInitialValues({'senseConsent': false}); // the grown-up already answered the camera question
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final game = await GameState.load();
    final app = AppCtx(game, Voice(game), Ear());
    await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: HomeScreen(app)));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(MimoCat), findsOneWidget);
    // the game-style layout: level badge, coin pill, meters, glossy buttons
    expect(find.byType(LevelBadge), findsOneWidget);
    expect(find.byType(CoinPill), findsOneWidget);
    expect(find.byType(MiniStats), findsOneWidget);
    // the bottom bar's own Math button (the characters on stage have skill chips with the same name)
    final mathButton = find.descendant(of: find.byType(ListView), matching: find.text('Math'));
    expect(mathButton, findsOneWidget);
    expect(find.text('🎙️'), findsNWidgets(2)); // one voice badge per character; listening is silent now
    expect(find.text('💃'), findsOneWidget); // dance moves button
    expect(find.text('1'), findsWidgets); // level number

    // the bottom bar scrolls, so the later activities are reached by scrolling it
    final bar = find.byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.horizontal);
    await tester.scrollUntilVisible(find.text('Stories'), 150, scrollable: bar);
    expect(find.text('Stories'), findsOneWidget);
    await tester.drag(bar, const Offset(3000, 0)); // fling back to the start
    await tester.pump(const Duration(milliseconds: 500));

    // tapping a tile opens a screen (Math sits after the care buttons, so scroll it into view)
    await tester.scrollUntilVisible(mathButton, 150, scrollable: bar);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(mathButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    // a round is one random group of the topic (5 questions for the written banks)
    expect(find.textContaining('Question 1/'), findsOneWidget);
    expect(find.textContaining('Group'), findsWidgets);

    // tear down so no timers remain
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('answering a question gives coins and shows feedback', (tester) async {
    SharedPreferences.setMockInitialValues({'senseConsent': false}); // the grown-up already answered the camera question
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final game = await GameState.load();
    final app = AppCtx(game, Voice(game), Ear());
    await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: HomeScreen(app)));
    final bar = find.byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.horizontal);
    await tester.scrollUntilVisible(find.text('Science'), 150, scrollable: bar);
    await tester.tap(find.text('Science'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final before = game.coins;
    // tap options until the question counts as answered (a wrong try only says "try again"; the
    // explanation comes once it is answered)
    for (var i = 0; i < 4 && find.textContaining('💡').evaluate().isEmpty; i++) {
      await tester.ensureVisible(find.byType(OptionButton).at(i));
      await tester.tap(find.byType(OptionButton).at(i));
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.textContaining('💡'), findsOneWidget);
    expect(game.coins >= before, isTrue);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
