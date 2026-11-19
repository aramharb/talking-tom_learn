import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/ambient.dart';
import 'package:mimo_learns/closet.dart' show ClosetScreen;
import 'package:mimo_learns/content.dart';
import 'package:mimo_learns/dances.dart';
import 'package:mimo_learns/duo.dart';
import 'package:mimo_learns/expression.dart';
import 'package:mimo_learns/friend_screens.dart';
import 'package:mimo_learns/friends.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/home.dart';
import 'package:mimo_learns/penalty.dart';
import 'package:mimo_learns/quiz.dart';
import 'package:mimo_learns/toon.dart';
import 'package:mimo_learns/voice.dart';
import 'package:mimo_learns/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mirror_test.dart' show FakeSource;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppCtx> setup(
    WidgetTester tester, {
    Map<String, Object> prefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues({
      'mainFriend': 'panda',
      'setupDone': true,
      'senseConsent': true,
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

  test('Bao the panda is a football character with five football icons and a welcome', () {
    final bao = Friends.byId('panda');
    expect(bao.toon, Toon.panda);
    expect(bao.role, 'Football');
    expect(bao.skills.map(skillLabel).toList(), [
      'Football',
      'Rules',
      'World Cup',
      'Legends',
      'Penalty',
    ]);
    expect(bao.welcome, contains('Bao'));
    expect(bao.welcome, contains('football'));
    expect(bao.welcome.trim(), endsWith('How can I help you today?'));
    expect(Dances.of('panda').length, 6);
    expect(Dances.of('panda').map((d) => d.name), contains('Bicycle Kick'));
  });

  test('the football is always part of the panda, and the face parts that copy your face are there', () {
    final layers = ToonSpecs.panda.layers.map((l) => l.image).toSet();
    expect(
      layers,
      containsAll([
        'ball',
        'leg_left',
        'leg_right',
        'body',
        'head',
        'eye_left',
        'eye_right',
        'pupil_left',
        'lid_left',
        'mouth',
        'nose',
      ]),
    );
    expect(layers, containsAll(['arm_left', 'arm_right']));
    // the ball moves a little all the time (bouncing at his feet)
    final ball = ToonSpecs.panda.layers.firstWhere((l) => l.image == 'ball');
    final a = ball.own!(ToonState()..time = 0.0, 1.0).storage.join(','),
        b = ball.own!(ToonState()..time = 0.3, 1.0).storage.join(',');
    expect(a, isNot(b));
  });

  test('every football topic has 10 groups, and the game has its own', () {
    for (final s in [
      Subject.football,
      Subject.rules,
      Subject.worldCup,
      Subject.legends,
    ]) {
      for (var g = 0; g < Content.groups; g++) {
        expect(
          Content.groupRound(s, g, 'en').length,
          5,
          reason: '${s.name} $g',
        );
      }
    }
    expect(Subject.penalty.title, 'Penalty Shootout');
  });

  testWidgets(
    'the panda copies faces like everybody else: smile, sad and a mouth that opens',
    (tester) async {
      await setup(tester);
      final clock = ValueNotifier(0);
      ToonState state = ToonState();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 300,
            height: 300,
            child: ToonCharacter(
              toon: Toon.panda,
              size: 300,
              clock: clock,
              stateOf: () => state,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      for (final e in const [
        Expression(face: true, smile: 0.95),
        Expression(face: true, sad: 0.9),
        Expression(face: true, mouthOpen: 0.9),
        Expression(face: true, eyesClosed: 0.95),
      ]) {
        state = ToonState();
        mirrorInto(state, e, 1000);
        clock.value++;
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull);
      }
      final s = ToonState();
      mirrorInto(s, const Expression(face: true, smile: 0.95), 1000);
      expect(s.smile, greaterThan(0.9));
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'the 🤪 button makes the panda copy your face, with a real camera source',
    (tester) async {
      final app = await setup(tester);
      final sources = <FakeSource>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: mimoTheme(),
          home: HomeScreen(
            app,
            sourceFactory: () {
              final s = FakeSource();
              sources.add(s);
              return s;
            },
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Football'), findsOneWidget);
      await tester.tap(find.text('🤪'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(sources.length, 1);
      final toon = find.byType(ToonCharacter);
      expect(tester.widget<ToonCharacter>(toon).toon, Toon.panda);
      sources.first.controller.add(const Expression(face: true, smile: 0.95));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.widget<ToonCharacter>(toon).stateOf().smile,
        greaterThan(0.9),
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    },
  );

  testWidgets(
    'the home bar shows the five football icons and the dance, nothing scrolls',
    (tester) async {
      final app = await setup(tester, prefs: {'senseConsent': false});
      await tester.pumpWidget(
        MaterialApp(theme: mimoTheme(), home: HomeScreen(app)),
      );
      await tester.pump(const Duration(milliseconds: 400));
      for (final l in [
        'Football',
        'Rules',
        'World Cup',
        'Legends',
        'Penalty',
        'Dance',
      ]) {
        expect(find.text(l), findsOneWidget, reason: l);
      }
      expect(
        find.byWidgetPredicate(
          (w) => w is Scrollable && w.axis == Axis.horizontal,
        ),
        findsNothing,
      );
      await tester.tap(find.text('Football'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(QuizScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    },
  );

  testWidgets(
    'the penalty game: five kicks, then the group is saved and another one is offered',
    (tester) async {
      final app = await setup(tester);
      await tester.pumpWidget(
        MaterialApp(theme: mimoTheme(), home: PenaltyScreen(app)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('group-banner')), findsOneWidget);
      for (var kick = 0; kick < 5; kick++) {
        await tester.tap(find.byKey(ValueKey('zone-${kick % 6}')));
        await tester.pump(const Duration(milliseconds: 500));
        expect(
          find.textContaining('GOAL!').evaluate().length +
              find.textContaining('SAVED!').evaluate().length,
          1,
        );
        await tester.ensureVisible(find.byType(BigButton).first);
        await tester.tap(find.byType(BigButton).first);
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.textContaining('goals'), findsWidgets);
      expect(find.textContaining('Next random group'), findsOneWidget);
      expect(
        app.game.totalOf(Subject.penalty),
        5,
        reason: 'every kick is counted',
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    },
  );

  testWidgets('the panda can be dressed in the closet like the others', (
    tester,
  ) async {
    final app = await setup(tester);
    await tester.pumpWidget(
      MaterialApp(theme: mimoTheme(), home: ClosetScreen(app)),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ToonCharacter), findsWidgets);
    expect(
      tester.widget<ToonCharacter>(find.byType(ToonCharacter).first).toon,
      Toon.panda,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 12));
  });

  test('the panda\'s dances all play without errors on the panda', () {
    final spec = ToonSpecs.panda;
    for (final d in Dances.of('panda')) {
      final ctl = DuoController()..perform(d);
      for (var t = 0; t < d.totalMs; t += 40) {
        final s = toonStateFor(
          0,
          ctl.poseAt(0, ctl.startMs + t, spec),
          spec,
          ctl.startMs + t,
          talking: false,
        );
        expect(
          s.armL.isFinite && s.armR.isFinite && s.bob.isFinite,
          isTrue,
          reason: d.name,
        );
      }
      ctl.dispose();
    }
  });
}
