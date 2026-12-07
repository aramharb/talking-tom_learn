import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/content.dart';
import 'package:mimo_learns/friend_screens.dart';
import 'package:mimo_learns/friends.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/paint_screen.dart';
import 'package:mimo_learns/voice.dart';
import 'package:mimo_learns/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppCtx> setup(
    WidgetTester tester, {
    int xp = 0,
    Map<String, Object> extra = const {},
  }) async {
    SharedPreferences.setMockInitialValues({'xp': xp, ...extra});
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final game = await GameState.load();
    return AppCtx(game, Voice(game), Ear());
  }

  test('friends unlock with the level and can be put on stage', () async {
    SharedPreferences.setMockInitialValues({});
    final game = await GameState.load();
    expect(game.level, 1);
    expect(game.team, ['owl', 'hedgehog']);

    final penguin = Friends.byId('penguin');
    expect(game.isUnlocked(penguin), isFalse);
    expect(
      game.putOnStage(penguin),
      isFalse,
      reason: 'locked friends cannot be picked',
    );
    expect(game.team, ['owl', 'hedgehog']);

    game.addXp(100); // level 2 unlocks the penguin
    expect(game.level, 2);
    expect(
      game.banner?.desc,
      contains('Finn'),
      reason: 'the level-up popup announces the new friend',
    );
    expect(game.newFriends, 1);
    expect(game.putOnStage(penguin), isTrue);
    expect(game.team, [
      'hedgehog',
      'penguin',
    ], reason: 'the friend who was on stage longest steps off');

    // the choice is remembered
    final again = await GameState.load();
    expect(again.team, ['hedgehog', 'penguin']);

    game.addXp(
      100 * 4,
    ); // level 6: everyone except the football panda (level 7)
    expect(game.isUnlocked(Friends.byId('panda')), isFalse);
    game.addXp(100); // level 7: everyone
    expect([
      for (final f in Friends.all) game.isUnlocked(f),
    ], everyElement(isTrue));
    expect(game.putOnStage(Friends.byId('crow')), isTrue);
    expect(game.team, ['penguin', 'crow']);
  });

  test(
    'a saved team that makes no sense falls back to the first two friends',
    () async {
      SharedPreferences.setMockInitialValues({
        'team': ['crow', 'crow'],
      });
      expect((await GameState.load()).team, ['owl', 'hedgehog']);
      SharedPreferences.setMockInitialValues({
        'team': ['nobody', 'owl'],
      });
      expect((await GameState.load()).team, ['owl', 'hedgehog']);
    },
  );

  testWidgets('the friends screen shows locked and unlocked friends', (
    tester,
  ) async {
    final app = await setup(
      tester,
      xp: 250,
    ); // level 3: owl, hedgehog, penguin, turtle
    await tester.pumpWidget(
      MaterialApp(theme: mimoTheme(), home: FriendsScreen(app)),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('Ollie'), findsOneWidget);
    expect(find.textContaining('Finn'), findsOneWidget);
    expect(find.textContaining('Tilly'), findsOneWidget);
    // cat, octopus, crow and the panda are still mystery friends with their unlock level shown
    expect(find.textContaining('Mystery friend'), findsNWidgets(4));
    expect(find.textContaining('Unlocks at level 7'), findsOneWidget);
    expect(find.textContaining('Unlocks at level 4'), findsOneWidget);
    expect(find.textContaining('Unlocks at level 6'), findsOneWidget);
    expect(
      app.game.newFriends,
      0,
      reason: 'opening the roster marks friends as seen',
    );

    // each card shows only the completion and one button: make this character my guide
    expect(find.text('Put on stage'), findsNothing);
    expect(find.text('On stage ✓'), findsNothing);
    expect(find.byType(CharacterSkillChip), findsNothing);
    expect(
      find.textContaining('tasks completed'),
      findsNWidgets(4),
    ); // Ollie, Pip, Finn, Tilly
    expect(find.byKey(const ValueKey('progress-owl')), findsOneWidget);
    expect(find.text('0%'), findsWidgets);
    expect(find.textContaining('Make my guide'), findsNWidgets(4));

    // choose Finn as the guide
    await tester.ensureVisible(find.text('Make my guide').at(2));
    await tester.pump();
    await tester.tap(find.text('Make my guide').at(2));
    await tester.pump(const Duration(milliseconds: 200));
    expect(app.game.mainFriend, 'penguin');
    expect(find.textContaining('My guide'), findsOneWidget);

    // tapping anywhere else on a card (here the progress text) does the same
    await tester.ensureVisible(find.byKey(const ValueKey('progress-hedgehog')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('progress-hedgehog')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(app.game.mainFriend, 'hedgehog');
    // the card of the guide itself, and a locked card, do nothing when tapped
    await tester.tap(
      find.byKey(const ValueKey('card-hedgehog')),
      warnIfMissed: false,
    );
    expect(app.game.mainFriend, 'hedgehog');
    await tester.ensureVisible(find.byKey(const ValueKey('card-cat')));
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey('card-cat')),
      warnIfMissed: false,
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      app.game.mainFriend,
      'hedgehog',
      reason: 'a locked friend cannot be chosen',
    );
    await tester.tap(find.text('Make my guide').at(2), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 200));
    app.game.chooseGuide('penguin');
    await tester.pump(const Duration(milliseconds: 200));

    // finishing groups raises the percentage (Finn has 5 topics x 10 groups = 50 tasks)
    app.game.saveStars(Subject.animals, 0, 3);
    app.game.saveStars(Subject.plants, 1, 2);
    expect(characterProgress(app.game, Friends.byId('penguin')), (2, 50));

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets(
    'choosing a character goes straight back to the page it was opened from',
    (tester) async {
      final app = await setup(tester, xp: 250);
      await tester.pumpWidget(
        MaterialApp(
          theme: mimoTheme(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => FriendsScreen(app)),
                  ),
                  child: const Text('HOME PAGE'),
                ),
              ),
            ),
          ),
        ),
      );

      Future<void> openFriends() async {
        await tester.tap(find.text('HOME PAGE'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(FriendsScreen), findsOneWidget);
      }

      // tapping Finn's card: he becomes the guide and the friends page closes
      await openFriends();
      await tester.tap(find.byKey(const ValueKey('card-penguin')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(app.game.mainFriend, 'penguin');
      expect(find.byType(FriendsScreen), findsNothing);
      expect(find.text('HOME PAGE'), findsOneWidget);

      // the same with the button, and also for the character that already is the guide
      await openFriends();
      await tester.tap(find.text('Make my guide').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(app.game.mainFriend, 'owl');
      expect(find.byType(FriendsScreen), findsNothing);

      await openFriends();
      await tester.tap(find.byKey(const ValueKey('card-owl')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(app.game.mainFriend, 'owl');
      expect(
        find.byType(FriendsScreen),
        findsNothing,
        reason: 'the current guide also leads home',
      );

      // a locked character does nothing and the page stays open
      await openFriends();
      await tester.ensureVisible(find.byKey(const ValueKey('card-cat')));
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey('card-cat')),
        warnIfMissed: false,
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(FriendsScreen), findsOneWidget);
      expect(app.game.mainFriend, 'owl');

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    "Inky's coloring studio: color the parts, undo, and finish for a reward",
    (tester) async {
      final app = await setup(tester);
      tester.view.physicalSize = const Size(
        1080,
        4200,
      ); // tall enough to see every button
      await tester.pumpWidget(
        MaterialApp(theme: mimoTheme(), home: PaintScreen(app)),
      );
      await tester.pump(const Duration(milliseconds: 300));

      final canvas = find.byKey(const Key('paint-canvas'));
      final coinsBefore = app.game.coins;

      // nothing colored yet: no reward
      await tester.tap(find.text('✅ Done'));
      await tester.pump();
      expect(app.game.coins, coinsBefore);

      // big color buttons are there
      expect(find.byKey(const ValueKey('color-Red')), findsOneWidget);
      expect(find.byKey(const ValueKey('color-Blue')), findsOneWidget);

      final box = tester.getRect(canvas);
      Future<void> tapAll(String color) async {
        await tester.tap(find.byKey(ValueKey('color-$color')));
        await tester.pump();
        // a fine grid of taps reaches every part of the picture
        for (var y = 1.0; y < 100; y += 2.5) {
          for (var x = 1.0; x < 100; x += 2.5) {
            await tester.tapAt(
              box.topLeft + Offset(x / 100 * box.width, y / 100 * box.height),
            );
          }
        }
        await tester.pump();
      }

      // one part colored is not enough, and Undo takes it back
      await tester.tapAt(box.center);
      await tester.pump();
      await tester.tap(find.text('↩️ Undo'));
      await tester.pump();
      await tester.tap(find.text('✅ Done'));
      await tester.pump();
      expect(app.game.coins, coinsBefore);

      // every part colored: finished, and rewarded
      await tapAll('Red');
      await tester.tap(find.text('✅ Done'));
      await tester.pump();
      expect(app.game.coins, coinsBefore + 4);

      // the next picture starts clean: Done pays nothing until it is colored too
      await tester.tap(find.text('✅ Done'));
      await tester.pump();
      expect(app.game.coins, coinsBefore + 4);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    },
  );
}
