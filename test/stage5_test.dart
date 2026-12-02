import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/duo.dart';
import 'package:mimo_learns/mimo_cat.dart';
import 'package:mimo_learns/solo_stage.dart';
import 'package:mimo_learns/toon.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('touch gesture moves', () {
    test('jump, flop and slap are real moves that are not part of the dance list', () {
      for (final m in [Moves.jump, Moves.flop, Moves.slap]) {
        expect(m.keys, isNotEmpty);
        expect(m.totalMs, greaterThan(500));
        expect(Moves.all.contains(m), isFalse);
      }
    });

    test('a jump goes up, a flop lies down', () {
      final peak = Moves.jump.keys.map((k) => k.bob).reduce((a, b) => a < b ? a : b);
      expect(peak, lessThan(-20), reason: 'the body rises (negative bob)');
      final lean = Moves.flop.keys.map((k) => k.lean).reduce((a, b) => a > b ? a : b);
      expect(lean, greaterThan(70), reason: 'the body tips over onto the ground');
      final snap = Moves.slap.keys.map((k) => k.head.abs()).reduce((a, b) => a > b ? a : b);
      expect(snap, greaterThan(30), reason: 'the head snaps sideways');
    });
  });

  group('cool-down', () {
    test('a gesture right after another is ignored, then they work again', () {
      final c = DuoController();
      addTearDown(c.dispose);
      expect(c.gesture(Moves.jump, at: 10000), isTrue);
      expect(c.move, Moves.jump);
      expect(c.gesture(Moves.flop, at: 10300), isFalse, reason: 'spamming does not restart it');
      expect(c.move, Moves.jump);
      expect(c.gesture(Moves.flop, at: 10000 + DuoController.gestureCooldownMs), isTrue);
      expect(c.move, Moves.flop, reason: 'a new gesture cuts the old one short');
    });

    test('a gesture replaces a dance that was playing', () {
      final c = DuoController();
      addTearDown(c.dispose);
      c.perform(Moves.all.first);
      expect(c.gesture(Moves.slap, angry: true, at: 50000), isTrue);
      expect(c.move, Moves.slap);
    });

    test('anger rises at once, then fades away', () {
      final c = DuoController();
      addTearDown(c.dispose);
      expect(c.angerAt(50000), 0);
      c.gesture(Moves.slap, angry: true, at: 50000);
      expect(c.angerAt(50200), 1);
      expect(c.angerAt(51500), 1);
      expect(c.angerAt(52200), inExclusiveRange(0, 1));
      expect(c.angerAt(52500), 0);
    });

    test('a gesture without anger does not make the character cross', () {
      final c = DuoController();
      addTearDown(c.dispose);
      c.gesture(Moves.jump, at: 70000);
      expect(c.angerAt(70200), 0);
    });
  });

  group('the face of every guide', () {
    test('the middle of the head is the face and the feet are not', () {
      for (final t in Toon.values) {
        final fit = GearFits.of(t);
        expect(SoloStage.faceAt(t, fit.hx, fit.hy), isTrue, reason: t.name);
        expect(SoloStage.faceAt(t, 500, 930), isFalse, reason: t.name);
        expect(SoloStage.faceAt(t, 40, fit.hy), isFalse, reason: t.name);
      }
    });
  });

  group('the Mimo cat', () {
    Future<void> pumpCat(WidgetTester tester, {required List<String> log}) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 200,
              child: MimoCat(
                mood: Mood.normal,
                talking: false,
                fur: Colors.grey,
                onJump: () => log.add('jump'),
                onFlop: () => log.add('flop'),
                onFaceTap: () => log.add('face'),
              ),
            ),
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 100));
    }

    Future<void> done(WidgetTester tester) async {
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('swipe up jumps', (tester) async {
      final log = <String>[];
      await pumpCat(tester, log: log);
      await tester.fling(find.byType(MimoCat), const Offset(0, -150), 1500);
      await tester.pump(const Duration(milliseconds: 300));
      expect(log, ['jump']);
      await done(tester);
    });

    testWidgets('swipe down flops', (tester) async {
      final log = <String>[];
      await pumpCat(tester, log: log);
      await tester.fling(find.byType(MimoCat), const Offset(0, 150), 1500);
      await tester.pump(const Duration(milliseconds: 300));
      expect(log, ['flop']);
      await done(tester);
    });

    testWidgets('a tap on the face is a slap, and tapping again at once is ignored', (tester) async {
      final log = <String>[];
      await pumpCat(tester, log: log);
      final box = tester.getRect(find.byType(MimoCat));
      final face = Offset(box.center.dx, box.top + box.height * 0.32);
      await tester.tapAt(face);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tapAt(face);
      await tester.pump(const Duration(milliseconds: 100));
      expect(log, ['face'], reason: 'the cool-down swallows the second tap');
      await done(tester);
    });
  });
}
