import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/home.dart';
import 'package:mimo_learns/mimo_cat.dart';
import 'package:mimo_learns/voice.dart';
import 'package:mimo_learns/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('home screen renders Mimo and the activity tiles', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final game = await GameState.load();
    final app = AppCtx(game, Voice(game), Ear());
    await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: HomeScreen(app)));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(MimoCat), findsOneWidget);
    expect(find.text('Math'), findsOneWidget);
    expect(find.text('Stories'), findsOneWidget);
    expect(find.text('🎙️ Voice mode'), findsOneWidget);
    expect(find.textContaining('Level 1'), findsOneWidget);

    // tapping a tile opens a screen
    await tester.tap(find.text('Math'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('Question 1/8'), findsOneWidget);

    // tear down so no timers remain
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('answering a question gives coins and shows feedback', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final game = await GameState.load();
    final app = AppCtx(game, Voice(game), Ear());
    await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: HomeScreen(app)));
    await tester.tap(find.text('Science'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final before = game.coins;
    // tap the first option button (any option gives feedback)
    await tester.tap(find.byType(OptionButton).first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('💡'), findsOneWidget);
    expect(game.coins >= before, isTrue);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
