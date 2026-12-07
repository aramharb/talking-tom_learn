import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/content.dart';
import 'package:mimo_learns/echo.dart';
import 'package:mimo_learns/extra.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/games.dart';
import 'package:mimo_learns/mimo_cat.dart';
import 'package:mimo_learns/quiz.dart';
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
    return AppCtx(game, Voice(game), Ear());
  }

  Future<void> show(WidgetTester tester, AppCtx app, Widget screen) async {
    await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: screen));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  for (final s in [
    Subject.math,
    Subject.science,
    Subject.language,
    Subject.counting,
    Subject.clock,
  ]) {
    testWidgets('quiz ${s.name} renders at every difficulty', (tester) async {
      final app = await setup(tester);
      for (var d = 0; d < 3; d++) {
        app.game.setTier(d);
        await show(tester, app, QuizScreen(app, s));
      }
    });
  }

  testWidgets('spelling, memory, echo, story, shop, trophies, parent render', (
    tester,
  ) async {
    final app = await setup(tester);
    for (var d = 0; d < 3; d++) {
      app.game.setTier(d);
      await show(tester, app, SpellingScreen(app));
      await show(tester, app, MemoryScreen(app));
    }
    await show(tester, app, EchoScreen(app));
    await show(tester, app, StoryScreen(app));
    await show(tester, app, ShopScreen(app));
    await show(tester, app, TrophiesScreen(app));
    await show(tester, app, ParentScreen(app));
  });

  testWidgets('spelling can be solved', (tester) async {
    final app = await setup(tester);
    tester.view.physicalSize = const Size(
      1080,
      4200,
    ); // tall enough to see every button
    app.game.setTier(0); // easy: choose the word that goes with the picture
    await tester.pumpWidget(
      MaterialApp(theme: mimoTheme(), home: SpellingScreen(app)),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('spell-picture')), findsOneWidget);
    // a wrong word is just crossed out, the right one solves it
    for (
      var i = 0;
      i < 4 && find.byKey(const ValueKey('spell-solved')).evaluate().isEmpty;
      i++
    ) {
      await tester.tap(find.byKey(ValueKey('spell-option-$i')));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const ValueKey('spell-solved')), findsOneWidget);
    expect(
      find.textContaining('Next picture').evaluate().isNotEmpty ||
          find.textContaining('Finish').evaluate().isNotEmpty,
      isTrue,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('shop purchase works', (tester) async {
    final app = await setup(tester);
    await tester.pumpWidget(
      MaterialApp(theme: mimoTheme(), home: ShopScreen(app)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    app.game.food = 50;
    await tester.ensureVisible(find.text('Get 5🪙').first);
    await tester.tap(find.text('Get 5🪙').first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(app.game.count('buy'), 1);
    expect(app.game.food, 75); // Tasty Fish: +25 food
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('golden: Mimo in every mood', tags: ['golden'], (tester) async {
    tester.view.physicalSize = const Size(1500, 1300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cats = <Widget>[];
    final looks = [
      (Mood.normal, '', '', ''),
      (Mood.happy, 'crown', '', 'bow'),
      (Mood.sad, '', '', ''),
      (Mood.sleep, '', '', ''),
      (Mood.dizzy, '', '', ''),
      (Mood.listen, 'cap', 'sun', ''),
      (Mood.dance, 'party', '', ''),
      (Mood.yawn, '', 'round', ''),
      (Mood.sneeze, 'grad', '', 'tie'),
      (Mood.purr, '', '', ''),
      (Mood.wave, '', '', ''),
      (Mood.think, '', 'round', 'bow'),
    ];
    for (final l in looks) {
      cats.add(
        SizedBox(
          width: 240,
          height: 300,
          child: MimoCat(
            mood: l.$1,
            talking: l.$1 == Mood.eat,
            fur: Catalog.furColor('orange'),
            hat: l.$2,
            glass: l.$3,
            neck: l.$4,
          ),
        ),
      );
    }
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xFFFFF3E0),
          body: Center(
            child: RepaintBoundary(
              key: const Key('sheet'),
              child: Wrap(children: cats),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));
    await expectLater(
      find.byKey(const Key('sheet')),
      matchesGoldenFile('goldens/mimo_moods.png'),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
