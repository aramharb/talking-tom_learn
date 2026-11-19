import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/dances.dart';
import 'package:mimo_learns/duo.dart';
import 'package:mimo_learns/friends.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/home.dart';
import 'package:mimo_learns/toon.dart';
import 'package:mimo_learns/voice.dart';
import 'package:mimo_learns/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Everything about a pose as one string, to tell whether two dances really are different.
String poseSig(Pose p) => [
  p.lA,
  p.lE,
  p.rA,
  p.rE,
  p.lean,
  p.head,
  p.bob,
  p.legL,
  p.legR,
  p.spread,
  p.dx,
  p.flip,
  p.tumble,
  p.spin,
].join(',');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the dance library', () {
    test('every character has six dances of its own', () {
      for (final f in Friends.all) {
        expect(Dances.of(f.id).length, 6, reason: f.name);
      }
      expect(Dances.byFriend.keys.toSet(), {
        for (final f in Friends.all) f.id,
      }, reason: 'no dances for unknown characters');
      expect(Dances.all.length, 48);
    });

    test('no dance is shared: names, ids and the moves themselves are all different', () {
      final all = Dances.all.toList();
      expect({for (final d in all) d.id}.length, all.length, reason: 'ids');
      expect({for (final d in all) d.name}.length, all.length, reason: 'names');
      expect(
        {for (final d in all) d.keys.map(poseSig).join('|')}.length,
        all.length,
        reason: 'the same steps under two names',
      );
      // every id starts with its owner's short name, so a dance cannot be listed under another character
      for (final f in Friends.all) {
        final ids = Dances.of(f.id).map((d) => d.id);
        expect(
          ids.map((i) => i.split('_').first).toSet().length,
          1,
          reason: f.name,
        );
      }
    });

    test('each character has a real flip or twirl, and there are all three kinds somewhere', () {
      bool turns(Dance d) =>
          d.keys.any((k) => k.flip != 0 || k.tumble != 0 || k.spin != 0);
      for (final f in Friends.all) {
        expect(
          Dances.of(f.id).any(turns),
          isTrue,
          reason: '${f.name} has no flip or twirl',
        );
      }
      expect(
        Dances.all.any((d) => d.keys.any((k) => k.tumble.abs() >= 360)),
        isTrue,
        reason: 'a front or back flip',
      );
      expect(
        Dances.all.any((d) => d.keys.any((k) => k.flip.abs() >= 360)),
        isTrue,
        reason: 'a side flip',
      );
      expect(
        Dances.all.any((d) => d.keys.any((k) => k.spin.abs() >= 360)),
        isTrue,
        reason: 'a twirl',
      );
      expect(
        Dances.all
            .where(
              (d) =>
                  d.name.contains('Flip') ||
                  d.name == 'Backflip' ||
                  d.name == 'Frontflip',
            )
            .length,
        greaterThanOrEqualTo(5),
      );
      expect(Dances.of('hedgehog').any((d) => d.name == 'Dab'), isTrue);
    });

    test('a flip ends on whole turns, so it can loop without unwinding', () {
      for (final d in Dances.all) {
        final first = d.keys.first, last = d.keys.last;
        expect(
          [first.flip, first.tumble, first.spin],
          [0, 0, 0],
          reason: '${d.name} must start upright',
        );
        for (final turn in [last.flip, last.tumble, last.spin]) {
          expect(turn % 360, 0, reason: '${d.name} ends on $turn degrees');
        }
      }
    });

    test('every dance has a sensible length and a short description', () {
      for (final d in Dances.all) {
        expect(
          d.totalMs,
          inInclusiveRange(1800, 9000),
          reason: '${d.name} is ${d.totalMs} ms',
        );
        expect(d.about, isNotEmpty);
        expect(d.emoji, isNotEmpty);
        expect(d.keys.length, greaterThanOrEqualTo(2));
      }
    });
  });

  group('playing a dance', () {
    test('a flip keeps turning one way the whole time and never unwinds or stops half way', () {
      for (final d in Dances.all) {
        final ctl = DuoController()..perform(d);
        final spec = ToonSpecs.of(Toon.owl);
        final start = ctl.startMs;
        for (final field in <double Function(Pose)>[
          (p) => p.flip,
          (p) => p.tumble,
          (p) => p.spin,
        ]) {
          // only turns that go all the way round (a small wobble on the way is not a flip)
          final end = field(d.keys.last);
          if (end == 0) continue;
          final dir = end.sign;
          var last = 0.0;
          for (var t = 5; t < d.totalMs; t += 25) {
            final v = field(ctl.poseAt(0, start + t, spec)) * dir;
            expect(v.isFinite, isTrue, reason: d.name);
            // Every step must move forward by a small amount (modulo whole turns: when the move repeats,
            // 360 degrees becomes 0 again, which looks identical). Unwinding would show up as a jump of
            // nearly 360 degrees forward.
            final forward = (v - last) % 360;
            expect(
              forward,
              lessThanOrEqualTo(120),
              reason: '${d.name} unwound from $last to $v at $t ms',
            );
            last = v;
          }
        }
        ctl.dispose();
      }
    });

    test('every character has two real legs that move in its dances (steps, hops, kicks)', () {
      for (final f in Friends.all) {
        final spec = ToonSpecs.of(f.toon);
        final names = spec.layers.map((l) => l.image).toList();
        if (f.toon == Toon.octopus) continue; // eight arms, no legs
        expect(names, containsAll(['leg_left', 'leg_right']), reason: f.name);
        expect(
          names.indexOf('leg_left'),
          lessThan(names.indexOf('body')),
          reason: 'legs are behind the shorts',
        );
        var most = 0.0, lifts = 0;
        for (final d in Dances.of(f.id)) {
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
              s.legL.isFinite &&
                  s.legR.isFinite &&
                  s.legL >= 0 &&
                  s.legR >= 0 &&
                  s.legL <= 12 &&
                  s.legR <= 12,
              isTrue,
              reason: d.name,
            );
            most = max(most, max(s.legL, s.legR));
            if (s.legL > 1 || s.legR > 1) lifts++;
          }
          ctl.dispose();
        }
        expect(most, greaterThan(3), reason: '${f.name} never lifts a leg');
        expect(
          lifts,
          greaterThan(40),
          reason: '${f.name} hardly ever moves its legs',
        );
      }
    });

    test('standing still, nobody lifts a leg', () {
      final ctl = DuoController();
      for (final f in Friends.all) {
        final spec = ToonSpecs.of(f.toon);
        final s = toonStateFor(
          0,
          ctl.poseAt(0, 5000, spec),
          spec,
          5000,
          talking: false,
        );
        expect(s.legL, 0, reason: f.name);
        expect(s.legR, 0, reason: f.name);
      }
      ctl.dispose();
    });

    test('dances flow: the arms never jump, and keep moving through a beat instead of stopping on it', () {
      final spec = ToonSpecs.of(Toon.cat);
      for (final d in [...Dances.all, ...Moves.all]) {
        final ctl = DuoController()..perform(d);
        final start = ctl.startMs;
        double arm(int t) => ctl.poseAt(0, start + t, spec).lA;
        // no jumps anywhere: at most a few degrees per 5 ms
        for (var t = 0; t < d.totalMs; t += 5) {
          expect(
            (arm(t + 5) - arm(t)).abs(),
            lessThan(14),
            reason: '${d.name} jumps at $t ms',
          );
        }
        // In the middle of the dance, on a beat where the arm passes through on its way somewhere
        // else, it is still moving (an eased blend would stop dead on every key).
        var passes = 0, moving = 0;
        for (var b = 2; b < d.keys.length * d.loops - 2; b++) {
          final prev = d.keys[(b - 1) % d.keys.length].lA,
              here = d.keys[b % d.keys.length].lA,
              next = d.keys[(b + 1) % d.keys.length].lA;
          if (!((prev < here && here < next) || (prev > here && here > next)))
            continue;
          passes++;
          final t = b * d.beat;
          // at least a quarter of the average speed between its neighbours
          final cruising = (next - prev).abs() / 2 * 10 / d.beat;
          if ((arm(t + 5) - arm(t - 5)).abs() > 0.25 * cruising) moving++;
        }
        expect(moving, passes, reason: '${d.name} stops on its beats');
        ctl.dispose();
      }
    });

    test('before and after a dance the character is standing upright', () {
      final spec = ToonSpecs.of(Toon.cat);
      for (final d in Dances.all) {
        final ctl = DuoController();
        expect(ctl.poseAt(0, 1000, spec).tumble, 0);
        ctl.perform(d);
        final after = ctl.poseAt(0, ctl.startMs + d.totalMs + 50, spec);
        expect(
          [after.flip, after.tumble, after.spin],
          [0, 0, 0],
          reason: d.name,
        );
        ctl.dispose();
      }
    });

    test('poses turn into joint angles with the turns carried through', () {
      final spec = ToonSpecs.of(Toon.owl);
      final s = toonStateFor(
        0,
        const Pose(flip: 90, tumble: 180, spin: 270, bob: -20),
        spec,
        1000,
        talking: false,
      );
      expect([s.flip, s.tumble, s.spin], [90, 180, 270]);
      expect(s.bob, lessThan(0));
    });

    test('mirroring a pose flips the roll and the twirl but not the end-over-end flip', () {
      final m = const Pose(flip: 120, tumble: 90, spin: 60).mirrored();
      expect([m.flip, m.tumble, m.spin], [-120, 90, -60]);
    });
  });

  group('on screen', () {
    Future<AppCtx> setup(WidgetTester tester, String guide) async {
      SharedPreferences.setMockInitialValues({
        'mainFriend': guide,
        'setupDone': true,
        'senseConsent': false,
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

    testWidgets(
      'every character can be drawn at any moment of any of its dances',
      (tester) async {
        tester.view.physicalSize = const Size(700, 300);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.runAsync(
          () => Future.wait([for (final t in Toon.values) ToonRig.load(t)]),
        );
        final clock = ValueNotifier(0);
        var ms = 0;
        for (final f in Friends.all) {
          for (final d in Dances.of(f.id)) {
            // a handful of moments through the dance: start, flips in mid-air, the landing and the end
            for (final fraction in [0.05, 0.25, 0.4, 0.55, 0.75, 0.95]) {
              ms = (d.totalMs * fraction).round();
              await tester.pumpWidget(
                MaterialApp(
                  home: Center(
                    child: SizedBox(
                      width: 300,
                      height: 300,
                      child: ToonCharacter(
                        toon: f.toon,
                        size: 300,
                        clock: clock,
                        stateOf: () {
                          final ctl = DuoController()..perform(d);
                          final spec = ToonSpecs.of(f.toon);
                          final s = toonStateFor(
                            0,
                            ctl.poseAt(0, ctl.startMs + ms, spec),
                            spec,
                            1000,
                            talking: false,
                          );
                          ctl.dispose();
                          return s;
                        },
                      ),
                    ),
                  ),
                ),
              );
              await tester.pump(const Duration(milliseconds: 20));
              expect(
                tester.takeException(),
                isNull,
                reason: '${f.name}: ${d.name} at ${(fraction * 100).round()}%',
              );
            }
          }
        }
      },
    );

    testWidgets(
      'the Dance button sits in the bottom bar in the guide\'s color and opens only that guide\'s dances',
      (tester) async {
        final app = await setup(tester, 'owl');
        await tester.pumpWidget(
          MaterialApp(theme: mimoTheme(), home: HomeScreen(app)),
        );
        await tester.pump(const Duration(milliseconds: 400));

        final bar = find.byWidgetPredicate(
          (w) => w is Scrollable && w.axis == Axis.horizontal,
        );
        final dance = find.text('Dance');
        expect(dance, findsOneWidget);
        await tester.tap(dance);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.textContaining("Ollie's dances"), findsOneWidget);
        for (final d in Dances.of('owl')) {
          expect(find.text(d.name), findsOneWidget, reason: d.name);
        }
        for (final other in [
          'Frontflip',
          'Side Flip',
          'Double Flip',
          'Somersault',
          'Dab',
        ]) {
          expect(
            find.text(other),
            findsNothing,
            reason: '$other belongs to another character',
          );
        }

        // choosing a dance starts it on the guide
        await tester.ensureVisible(find.text('Backflip'));
        await tester.pump();
        await tester.tap(find.text('Backflip'));
        // the sheet slides away (an animation needs a few frames, not one long wait)
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
        expect(
          find.textContaining("Ollie's dances"),
          findsNothing,
          reason: 'the list closes',
        );
        expect(
          find.textContaining('Backflip!'),
          findsWidgets,
          reason: 'the guide announces the dance it is doing',
        );
        expect(
          bar,
          findsNothing,
          reason: 'the bottom bar is static and never scrolls',
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 12));
      },
    );

    testWidgets('each guide gets its own list', (tester) async {
      for (final id in ['penguin', 'cat']) {
        final app = await setup(tester, id);
        await tester.pumpWidget(
          MaterialApp(theme: mimoTheme(), home: HomeScreen(app)),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text('Dance'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        final friend = Friends.byId(id);
        expect(find.textContaining("${friend.name}'s dances"), findsOneWidget);
        for (final d in Dances.of(id)) {
          expect(find.text(d.name), findsOneWidget, reason: '$id ${d.name}');
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 12));
      }
    });

    test('a random pick is always one of the guide\'s own dances', () {
      final rnd = Random(4);
      for (final f in Friends.all) {
        final own = Dances.of(f.id).map((d) => d.id).toSet();
        for (var i = 0; i < 40; i++) {
          expect(own, contains(Dances.pick(f.id, rnd).id));
        }
      }
    });
  });
}
