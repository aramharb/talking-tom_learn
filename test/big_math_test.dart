import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/content.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/quiz.dart';
import 'package:mimo_learns/visuals.dart';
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
    game.update(() => game.sound = false);
    return AppCtx(game, Voice(game), Ear());
  }

  group('big math lessons', () {
    test('every Big Math question can be shown, and the lesson ends on the right answer', () {
      for (var g = 0; g < Content.groups; g++) {
        for (var band = 0; band < 3; band++) {
          for (final q in Content.groupRound(Subject.bigMath, g, 'en', band: band)) {
            expect(q.lesson, isNotNull, reason: q.prompt);
            expect(q.canShowHow, isTrue);
            expect('${q.lesson!.result}', q.options[q.answer], reason: q.prompt);
            expect(q.lesson!.steps.where((s) => s.answer), hasLength(1), reason: q.prompt);
            expect(q.lesson!.steps.last.answer, isTrue);
          }
        }
      }
      for (var d = 1; d <= 3; d++) {
        for (final q in Content.round(Subject.bigMath, d, 'en', n: 40)) {
          expect('${q.lesson!.result}', q.options[q.answer], reason: q.prompt);
        }
      }
    });

    test('addition carries the ten only when the ones make ten or more', () {
      final carry = MathLesson.add(47, 35)!;
      expect(carry.result, 82);
      expect(carry.steps.map((s) => s.say).join(' '), contains('carry the 1'));
      final plain = MathLesson.add(42, 35)!;
      expect(plain.steps.map((s) => s.say).join(' '), isNot(contains('carry')));
    });

    test('subtraction borrows a ten when the ones are too small', () {
      final l = MathLesson.sub(63, 28)!;
      expect(l.result, 35);
      expect(l.steps.any((s) => s.mark && s.say.contains('borrow')), isTrue);
      expect(MathLesson.sub(68, 23)!.steps.any((s) => s.mark), isFalse);
      expect(MathLesson.sub(20, 30), isNull);
    });

    test('multiplication splits a big row into easy parts', () {
      final l = MathLesson.mul(7, 8)!;
      expect(l.rows, 7);
      expect(l.cols, 8);
      expect(l.split, 5);
      expect(l.steps.map((s) => s.line), containsAll(['7 × 5 = 35', '7 × 3 = 21', '35 + 21 = 56']));
      expect(MathLesson.mul(12, 11)!.split, 10);
      expect(MathLesson.mul(4, 10)!.split, 0);
      expect(MathLesson.mul(3, 4)!.steps.map((s) => s.say), containsAll(['4', '8', '12']));
    });

    test('division and the missing number count in jumps', () {
      final d = MathLesson.div(56, 8)!;
      expect(d.result, 7);
      expect(d.steps.map((s) => s.say), containsAll(['8', '16', '24', '32', '40', '48', '56']));
      final m = MathLesson.div(30, 6, missing: true)!;
      expect(m.kind, LessonKind.missing);
      expect(m.steps.last.say, contains('The missing number is 5'));
      expect(MathLesson.div(31, 6), isNull);
    });

    test('halves and doubles split into tens and ones', () {
      final h = MathLesson.halfOrDouble(34, half: true)!;
      expect(h.result, 17);
      expect(h.steps.map((s) => s.line), containsAll(['34 = 30 + 4', 'half of 30 = 15', 'half of 4 = 2']));
      expect(MathLesson.halfOrDouble(27, half: false)!.result, 54);
      expect(MathLesson.halfOrDouble(7, half: true), isNull);
      expect(MathLesson.halfOrDouble(40, half: true)!.result, 20);
    });
  });

  Future<void> runLesson(WidgetTester tester, AppCtx app, MathLesson l, {bool reveal = true}) async {
    var done = false;
    await tester.pumpWidget(MaterialApp(
      theme: mimoTheme(),
      home: Scaffold(
          body: SingleChildScrollView(
              child: BigMathView(app, l, key: UniqueKey(), reveal: reveal, onDone: () => done = true))),
    ));
    for (var i = 0; i < 120 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(done, isTrue, reason: '${l.kind} ${l.a} ${l.b}');
    expect(tester.takeException(), isNull);
  }

  String total(WidgetTester tester) => (tester.widget(find.byKey(const ValueKey('big-math-total'))) as Text).data!;

  testWidgets('every kind of lesson draws and ends on the answer', (tester) async {
    final app = await setup(tester);
    final lessons = [
      MathLesson.add(47, 35)!,
      MathLesson.add(89, 70)!, // into the hundreds
      MathLesson.sub(63, 28)!,
      MathLesson.sub(52, 47)!, // no tens left
      MathLesson.mul(12, 12)!,
      MathLesson.mul(3, 4)!,
      MathLesson.mul(6, 10)!,
      MathLesson.div(132, 11)!,
      MathLesson.div(18, 9, missing: true)!,
      MathLesson.halfOrDouble(44, half: true)!,
      MathLesson.halfOrDouble(44, half: false)!,
    ];
    for (final l in lessons) {
      await runLesson(tester, app, l);
      expect(total(tester), '${l.result}');
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a lesson can stop before the answer', (tester) async {
    final app = await setup(tester);
    await runLesson(tester, app, MathLesson.add(47, 35)!, reveal: false);
    expect(total(tester), '?');
    expect(find.textContaining('47 + 35 = 82'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('the Big Math quiz has a Show me how button that opens the lesson', (tester) async {
    final app = await setup(tester);
    await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: QuizScreen(app, Subject.bigMath)));
    await tester.pump(const Duration(milliseconds: 300));
    final button = find.text('🦉 Show me how');
    expect(button, findsOneWidget);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('big-math')), findsOneWidget);
    expect(button, findsNothing);
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}
