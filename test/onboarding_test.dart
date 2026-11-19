import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/friends.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/home.dart';
import 'package:mimo_learns/hud.dart';
import 'package:mimo_learns/onboarding.dart';
import 'package:mimo_learns/solo_stage.dart';
import 'package:mimo_learns/toon.dart';
import 'package:mimo_learns/voice.dart';
import 'package:mimo_learns/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppCtx> setup(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
    SharedPreferences.setMockInitialValues(prefs);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => Future.wait([for (final t in Toon.values) ToonRig.load(t)]));
    final game = await GameState.load();
    game.sound = false;
    return AppCtx(game, Voice(game), Ear());
  }

  group('choosing a guide', () {
    test('a new player has to do the setup, and the chosen guide is theirs from the start', () async {
      SharedPreferences.setMockInitialValues({});
      final g = await GameState.load();
      expect(g.needsSetup, isTrue);
      expect(g.mainFriend, isNull);
      final penguin = Friends.byId('penguin'), turtle = Friends.byId('turtle');
      expect(g.isUnlocked(penguin), isFalse, reason: 'level 2 normally');

      g.chooseGuide('penguin');
      expect(g.mainFriend, 'penguin');
      expect(g.isUnlocked(penguin), isTrue, reason: 'the guide is unlocked at level 1');
      expect(g.isUnlocked(turtle), isFalse, reason: 'everyone else still unlocks with the level');
      expect(g.team, ['penguin', 'hedgehog'], reason: 'the guide stands first, next to Pip');

      g.chooseGuide('hedgehog');
      expect(g.team, ['hedgehog', 'owl'], reason: 'Pip as the guide gets Ollie as the partner');

      g.chooseGuide('cat');
      expect(g.needsSetup, isTrue, reason: 'choosing is not finishing');
      g.completeSetup('es');
      expect(g.needsSetup, isFalse);
      expect(g.targetLang, 'es');

      // remembered after closing the app
      final again = await GameState.load();
      expect(again.needsSetup, isFalse);
      expect(again.mainFriend, 'cat');
      expect(again.targetLang, 'es');
      expect(again.team, ['cat', 'hedgehog']);
      expect(again.isUnlocked(Friends.byId('cat')), isTrue);
    });

    test('a guide can be changed later and starting over asks again', () async {
      SharedPreferences.setMockInitialValues({});
      final g = await GameState.load();
      g.chooseGuide('owl');
      g.completeSetup('fr');
      g.chooseGuide('octopus');
      expect(g.mainFriend, 'octopus');
      expect(g.needsSetup, isFalse);
      await g.resetAll();
      expect(g.needsSetup, isTrue);
      expect(g.mainFriend, isNull);
    });

    test('every friend has their own color and icons', () {
      expect({for (final f in Friends.all) f.color}.length, Friends.all.length);
      for (final f in Friends.all) {
        expect(f.skills, isNotEmpty);
      }
    });
  });

  group('the setup screen', () {
    testWidgets('choose a guide, then a language, then the app begins', (tester) async {
      final app = await setup(tester);
      var done = 0;
      await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: OnboardingScreen(app, onDone: () => done++)));
      await tester.pump(const Duration(milliseconds: 300));

      // all seven characters are offered, and nothing is chosen yet
      for (final f in Friends.all) {
        expect(find.textContaining(f.name), findsOneWidget, reason: f.name);
      }
      expect(find.textContaining('Tap a character'), findsOneWidget);

      await tester.ensureVisible(find.textContaining('Finn'));
      await tester.pump();
      await tester.tap(find.textContaining('Finn'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(app.game.mainFriend, 'penguin');
      expect(find.textContaining('Next with Finn'), findsOneWidget);

      // changing your mind is fine
      await tester.ensureVisible(find.textContaining('Ollie'));
      await tester.pump();
      await tester.tap(find.textContaining('Ollie'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(app.game.mainFriend, 'owl');

      await tester.tap(find.textContaining('Next with Ollie'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Which language'), findsOneWidget);
      expect(find.text('French'), findsOneWidget);
      expect(find.text('Spanish'), findsOneWidget);
      expect(find.text('Arabic'), findsOneWidget);

      // back to the characters and forward again
      await tester.tap(find.text('←'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Next with Ollie'), findsOneWidget);
      await tester.tap(find.textContaining('Next with Ollie'));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Arabic'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.textContaining("Let's go"));
      await tester.pump(const Duration(milliseconds: 200));

      expect(done, 1);
      expect(app.game.needsSetup, isFalse);
      expect(app.game.targetLang, 'ar');
      expect(app.game.mainFriend, 'owl');

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  });

  group('the home screen shows the guide\'s own icons', () {
    /// The labels of the glossy buttons in the bottom bar, left to right.
    List<String> barLabels(WidgetTester tester) {
      final items = [
        for (final e in find.byType(GlossyButton).evaluate())
          if ((e.widget as GlossyButton).label != null)
            ((e.widget as GlossyButton).label!, tester.getTopLeft(find.byWidget(e.widget)).dx),
      ]..sort((a, b) => a.$2.compareTo(b.$2));
      return [for (final i in items) i.$1];
    }

    testWidgets('the penguin guide puts Science first, and hides subjects of friends not unlocked yet', (tester) async {
      final app = await setup(tester, prefs: {'mainFriend': 'penguin', 'setupDone': true});
      await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: HomeScreen(app)));
      await tester.pump(const Duration(milliseconds: 300));
      final labels = barLabels(tester);
      expect(labels.first, 'Animals');
      expect(labels, ['Animals', 'Plants', 'Chemistry', 'Space', 'Body', 'Dance'], reason: 'the guide own subjects, its dances, then the closet');
      expect(labels, isNot(contains('Languages')), reason: 'the turtle is not unlocked yet');
      expect(labels, isNot(contains('Painting')), reason: 'the octopus is not unlocked yet');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('the owl guide leads with Math, Counting and Clock', (tester) async {
      final app = await setup(tester, prefs: {'mainFriend': 'owl', 'setupDone': true});
      await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: HomeScreen(app)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(barLabels(tester), ['Math', 'Big Math', 'Geometry', 'Brain', 'Clock', 'Dance']);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('only the guide\'s speciality is offered, even when other friends are unlocked', (tester) async {
      final app = await setup(tester, prefs: {'mainFriend': 'owl', 'setupDone': true, 'xp': 900}); // everyone unlocked
      await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: HomeScreen(app)));
      await tester.pump(const Duration(milliseconds: 300));
      for (final other in ['Animals', 'Languages', 'Spelling', 'Memory', 'Echo', 'Stories', 'Painting']) {
        expect(find.text(other), findsNothing, reason: '$other belongs to another friend');
      }
      for (final everyday in ['Sleep', 'Shop', 'Friends', 'Mirror', 'Pet Care']) {
        expect(find.text(everyday), findsNothing, reason: '$everyday is not a learning subject');
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10)); // the spoken welcome (a long one on a new day) ends
    });

    testWidgets('the guide stands alone and is drawn bigger than the screen', (tester) async {
      final app = await setup(tester, prefs: {'mainFriend': 'cat', 'setupDone': true});
      await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: HomeScreen(app)));
      await tester.pump(const Duration(milliseconds: 300));
      final characters = find.byType(ToonCharacter);
      expect(characters, findsOneWidget, reason: 'only the chosen character is on screen');
      final toon = tester.widget<ToonCharacter>(characters);
      expect(toon.toon, Toon.cat);
      expect(toon.size, greaterThan(360 * 1.3), reason: 'wider than the 360 px wide screen');
      expect(find.byType(SoloStage), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  });
}
