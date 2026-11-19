import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/expression.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/home.dart';
import 'package:mimo_learns/hud.dart';
import 'package:mimo_learns/toon.dart';
import 'package:mimo_learns/voice.dart';
import 'package:mimo_learns/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mirror_test.dart' show FakeSource;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppCtx> setup(WidgetTester tester, Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues({
      'mainFriend': 'owl',
      'setupDone': true,
      ...prefs,
    });
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.runAsync(
      () => Future.wait([for (final t in Toon.values) ToonRig.load(t)]),
    );
    final game = await GameState.load();
    game.sound = false;
    return AppCtx(game, Voice(game), Ear());
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 12));
  }

  /// The labels of the glossy buttons in the bottom bar, left to right.
  List<String> barLabels(WidgetTester tester) {
    final items = [
      for (final e in find.byType(GlossyButton).evaluate())
        if ((e.widget as GlossyButton).label != null)
          (
            (e.widget as GlossyButton).label!,
            tester.getTopLeft(find.byWidget(e.widget)).dx,
          ),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    return [for (final i in items) i.$1];
  }

  Future<List<FakeSource>> open(WidgetTester tester, AppCtx app) async {
    final sources = <FakeSource>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: mimoTheme(),
        home: HomeScreen(
          app,
          sourceFactory: () => FakeSource().also(sources.add),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    return sources;
  }

  Future<void> tapMirror(WidgetTester tester) async {
    await tester.tap(find.text('🤪'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets(
    'the camera does not start by itself, and nobody is asked when the app opens',
    (tester) async {
      final app = await setup(tester, {});
      final sources = await open(tester, app);
      expect(
        find.textContaining('copy your face'),
        findsNothing,
        reason: 'no question until the button is tapped',
      );
      expect(sources, isEmpty);
      expect(find.text('🤪'), findsOneWidget);
      expect(find.byKey(const ValueKey('mirror-on')), findsNothing);
      await finish(tester);
    },
  );

  testWidgets(
    'even when allowed, nothing listens or watches until an icon is tapped (no start-up sounds)',
    (tester) async {
      final app = await setup(tester, {'senseConsent': true});
      final sources = await open(tester, app);
      // wait well past the moment the old code used to start the microphone
      await tester.pump(const Duration(seconds: 5));
      expect(sources, isEmpty, reason: 'the camera is off');
      expect(app.ear.listening, isFalse, reason: 'the microphone is off');
      expect(
        app.ear.listeningSince,
        0,
        reason: 'listening was never even started',
      );
      expect(
        app.ear.available,
        isFalse,
        reason: 'the recognizer was never opened',
      );
      await finish(tester);
    },
  );

  testWidgets(
    'when sound is switched off the home screen says so, and one tap turns it on',
    (tester) async {
      final app = await setup(tester, {'sound': false});
      app.game.sound = false;
      await open(tester, app);
      expect(find.byKey(const ValueKey('sound-off')), findsOneWidget);
      expect(find.textContaining('Sound is off'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sound-off')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(app.game.sound, isTrue);
      expect(find.byKey(const ValueKey('sound-off')), findsNothing);
      await finish(tester);
    },
  );

  testWidgets('no sound-off notice while sound is on', (tester) async {
    final app = await setup(tester, {});
    await open(tester, app);
    expect(
      app.game.sound,
      isFalse,
      reason: 'the test setup silences the phone speech',
    );
    // (the setup turns sound off for the tests, so switch it on to look at the normal home screen)
    app.game.update(() => app.game.sound = true);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('sound-off')), findsNothing);
    await finish(tester);
  });

  testWidgets(
    'the microphone icon asks a grown-up first; saying no keeps everything off',
    (tester) async {
      final app = await setup(tester, {});
      final sources = await open(tester, app);
      await tester.tap(find.text('🎤'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('copy your face'), findsOneWidget);
      await tester.tap(find.text('No thanks'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(app.ear.listening, isFalse);
      expect(app.ear.listeningSince, 0);
      expect(sources, isEmpty);
      await finish(tester);
    },
  );

  testWidgets(
    'tapping the icon asks a grown-up once; saying no keeps the camera off',
    (tester) async {
      final app = await setup(tester, {});
      final sources = await open(tester, app);
      await tester.tap(find.text('🤪'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('copy your face'), findsOneWidget);
      expect(sources, isEmpty, reason: 'nothing starts before someone agrees');

      await tester.tap(find.text('No thanks'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(app.game.senseConsent, isFalse);
      expect(sources, isEmpty);
      expect(find.byKey(const ValueKey('mirror-on')), findsNothing);
      await finish(tester);
    },
  );

  testWidgets(
    'after agreeing, the guide copies your face; tapping again turns the camera off',
    (tester) async {
      final app = await setup(tester, {});
      final sources = await open(tester, app);
      await tester.tap(find.text('🤪'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text("I'm a grown-up: allow"));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(app.game.senseConsent, isTrue);
      expect(sources.length, 1);
      expect(sources.first.started, isTrue);
      expect(
        find.byKey(const ValueKey('mirror-on')),
        findsOneWidget,
        reason: 'the icon shows it is on',
      );

      // a smile, a sad face
      final toon = find.byType(ToonCharacter);
      expect(toon, findsOneWidget);
      sources.first.controller.add(const Expression(face: true, smile: 0.95));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.widget<ToonCharacter>(toon).stateOf().smile,
        greaterThan(0.9),
      );
      sources.first.controller.add(const Expression(face: true, sad: 0.9));
      await tester.pump(const Duration(milliseconds: 100));
      final sad = tester.widget<ToonCharacter>(toon).stateOf();
      expect(sad.sad, greaterThan(0.8));
      expect(sad.smile, 0);

      // tap again: the camera stops and the character stops copying
      await tapMirror(tester);
      expect(sources.first.stopped, isTrue);
      expect(find.byKey(const ValueKey('mirror-on')), findsNothing);
      expect(tester.widget<ToonCharacter>(toon).stateOf().sad, 0);
      await finish(tester);
    },
  );

  testWidgets(
    'once allowed, the icon switches the camera on and off without asking again',
    (tester) async {
      final app = await setup(tester, {'senseConsent': true});
      final sources = await open(tester, app);
      expect(
        sources,
        isEmpty,
        reason: 'allowed, but still off until the icon is tapped',
      );
      await tapMirror(tester);
      expect(find.textContaining('copy your face'), findsNothing);
      expect(sources.length, 1);
      expect(sources.last.started, isTrue);
      await tapMirror(tester);
      expect(sources.last.stopped, isTrue);
      await tapMirror(tester);
      expect(
        sources.length,
        2,
        reason: 'a fresh camera each time it is switched on',
      );
      expect(sources.last.started, isTrue);
      await finish(tester);
    },
  );

  testWidgets(
    'the camera rests while another screen is open and comes back after, if it was on',
    (tester) async {
      final app = await setup(tester, {'senseConsent': true});
      final sources = await open(tester, app);
      await tapMirror(tester);
      expect(sources.length, 1);

      await tester.tap(find.text('Math'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(sources.first.stopped, isTrue, reason: 'off during the lesson');

      final nav = tester.state<NavigatorState>(find.byType(Navigator));
      nav.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(sources.length, 2, reason: 'a fresh camera after coming back');
      expect(sources.last.started, isTrue);
      await finish(tester);
    },
  );

  testWidgets(
    'if the icon was off, coming back from a lesson does not turn the camera on',
    (tester) async {
      final app = await setup(tester, {'senseConsent': true});
      final sources = await open(tester, app);
      await tester.tap(find.text('Math'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(sources, isEmpty);
      await finish(tester);
    },
  );

  testWidgets('a grown-up can switch it off in the Parent Zone', (
    tester,
  ) async {
    final app = await setup(tester, {'senseConsent': true});
    final sources = await open(tester, app);
    await tapMirror(tester);
    expect(sources.first.started, isTrue);
    app.game.setSenseConsent(false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(sources.first.stopped, isTrue);
    expect(find.byKey(const ValueKey('mirror-on')), findsNothing);
    await finish(tester);
  });

  testWidgets(
    'the bottom bar keeps the guide subjects; the rest sits down both sides',
    (tester) async {
      final app = await setup(tester, {'senseConsent': false});
      await tester.pumpWidget(
        MaterialApp(theme: mimoTheme(), home: HomeScreen(app)),
      );
      await tester.pump(const Duration(milliseconds: 400));
      // the guide's five topics, then its own dances (the 💃 button)
      expect(barLabels(tester), [
        'Math',
        'Big Math',
        'Geometry',
        'Brain',
        'Clock',
        'Dance',
      ]);
      // left side: friends, care, spin, closet. right side: fun, copy my face (and the microphone).
      // (The dance button is in the bottom bar, so it is the only 💃.)
      for (final e in ['🧼', '🎰', '💃', '🎉', '🐾', '👗', '🤪']) {
        expect(find.text(e), findsOneWidget, reason: e);
      }
      // the shop, trophies and sleep buttons are gone
      for (final e in ['🛍️', '🏆', '💤']) {
        expect(find.text(e), findsNothing, reason: e);
      }
      final mid = tester.getSize(find.byType(Scaffold).first).width / 2;
      for (final e in ['🐾', '🧼', '🎰', '👗']) {
        expect(
          tester.getCenter(find.text(e)).dx,
          lessThan(mid),
          reason: '$e is on the left',
        );
      }
      for (final e in ['🎉', '🤪']) {
        expect(
          tester.getCenter(find.text(e)).dx,
          greaterThan(mid),
          reason: '$e is on the right',
        );
      }
      await finish(tester);
    },
  );
}

extension _Also<T> on T {
  /// Runs [f] on this object and returns it, so a created object can be recorded in one expression.
  T also(void Function(T) f) {
    f(this);
    return this;
  }
}
