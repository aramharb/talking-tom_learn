import 'package:mimo_learns/content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/memory_game.dart';
import 'package:mimo_learns/spelling_game.dart';
import 'package:mimo_learns/voice.dart';
import 'package:mimo_learns/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<AppCtx> launch(WidgetTester tester, bool memory) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(720, 1612);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final game = await GameState.load();
    game.setAgeBand(0);
    game.markHowTo(memory ? 'memory' : 'spelling');
    final app = AppCtx(game, Voice(game), Ear());
    await tester.pumpWidget(MaterialApp(
      theme: mimoTheme(),
      home: Builder(builder: (context) => TextButton(
        onPressed: () => openScreen(context, app,
            memory ? MemoryScreen(app) : SpellingScreen(app)),
        child: const Text('Open'),
      )),
    ));
    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    return app;
  }

  testWidgets('age is private and tasks progress independently', (tester) async {
    final app = await launch(tester, true);
    expect(find.byKey(const ValueKey('age-chips')), findsNothing);
    expect(find.byKey(const ValueKey('tier-chips')), findsNothing);
    expect(app.game.taskTier(Subject.memory), 0);
    for (final group in app.game.tierGroups(0)) {
      app.game.saveStars(Subject.memory, group, 3);
    }
    expect(app.game.taskTier(Subject.memory), 1);
    expect(app.game.taskTier(Subject.spelling), 0);
    for (final group in app.game.tierGroups(1)) {
      app.game.saveStars(Subject.memory, group, 3);
    }
    expect(app.game.taskTier(Subject.memory), 2);
    app.game.setAgeBand(2);
    expect(app.game.taskTier(Subject.memory), 0);
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
