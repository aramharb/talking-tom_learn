import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/content.dart';
import 'package:mimo_learns/friend_screens.dart';
import 'package:mimo_learns/friends.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/home.dart';
import 'package:mimo_learns/quiz.dart';
import 'package:mimo_learns/voice.dart';
import 'package:mimo_learns/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every character has at least five topics, each with its own name', () {
    for (final f in Friends.all) {
      expect(f.skills.length, greaterThanOrEqualTo(5), reason: f.name);
      final labels = f.skills.map(skillLabel).toList();
      expect(labels.toSet().length, labels.length, reason: '${f.name} repeats a label');
      for (final l in labels) {
        expect(l.length, lessThanOrEqualTo(10), reason: '$l must fit under a button');
      }
    }
  });

  test('every character welcomes the player, says its name and speciality, and asks how to help', () {
    for (final f in Friends.all) {
      expect(f.welcome, contains(f.name), reason: f.id);
      expect(f.welcome.toLowerCase(), contains('welcome'), reason: f.id);
      expect(f.welcome.toLowerCase(), contains('speciality'), reason: f.id);
      expect(f.welcome.trim(), endsWith('How can I help you today?'), reason: f.id);
    }
    expect({for (final f in Friends.all) f.welcome}.length, Friends.all.length, reason: 'each welcome is unique');
  });

  test('no topic is shared between two characters', () {
    final seen = <Skill>{};
    for (final f in Friends.all) {
      for (final s in f.skills) {
        expect(seen.add(s), isTrue, reason: '$s is used twice');
      }
    }
  });

  test('every quiz subject makes valid rounds at every difficulty', () {
    for (final s in Subject.values) {
      if (s == Subject.echo || s == Subject.spelling || s == Subject.memory) continue;
      for (final d in [1, 2, 3]) {
        final round = Content.round(s, d, 'fr');
        expect(round, isNotEmpty, reason: '${s.name} d$d');
        for (final q in round) {
          expect(q.options.length, 4, reason: '${s.name}: ${q.prompt}');
          expect(q.options.toSet().length, 4, reason: '${s.name} repeats an option: ${q.prompt} ${q.options}');
          expect(q.answer, inInclusiveRange(0, 3));
          expect(q.prompt, isNotEmpty);
        }
      }
    }
  });

  test('the bank answers are correct for the arithmetic topics', () {
    for (var i = 0; i < 80; i++) {
      for (final q in Content.round(Subject.bigMath, 3, 'en')) {
        final p = q.prompt;
        final m = RegExp(r'^(\d+) ([÷×+−]) (\d+) = \?$').firstMatch(p);
        if (m == null) continue;
        final a = int.parse(m.group(1)!), b = int.parse(m.group(3)!);
        final want = switch (m.group(2)) { '÷' => a ~/ b, '×' => a * b, '+' => a + b, _ => a - b };
        expect(q.options[q.answer], '$want', reason: p);
      }
    }
  });

  test('memory topics flash something first', () {
    for (final s in [Subject.numberRecall, Subject.missing, Subject.wordRecall]) {
      for (final q in Content.round(s, 2, 'en')) {
        expect(q.flash, isNotEmpty, reason: s.name);
      }
    }
  });

  Future<AppCtx> setup(WidgetTester tester, String guide) async {
    SharedPreferences.setMockInitialValues({'mainFriend': guide, 'setupDone': true, 'senseConsent': false, 'xp': 900});
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final game = await GameState.load();
    return AppCtx(game, Voice(game), Ear());
  }

  testWidgets('the bottom bar is static: six buttons, nothing scrolls, for every character', (tester) async {
    for (final f in Friends.all) {
      final app = await setup(tester, f.id);
      await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: HomeScreen(app)));
      await tester.pump(const Duration(milliseconds: 400));
      for (final s in f.skills) {
        expect(find.text(skillLabel(s)), findsOneWidget, reason: '${f.name}: ${skillLabel(s)}');
        expect(tester.getRect(find.text(skillLabel(s))).right, lessThanOrEqualTo(360), reason: skillLabel(s));
      }
      expect(find.byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.horizontal), findsNothing, reason: f.name);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    }
  });

  testWidgets('a topic button opens its quiz', (tester) async {
    final app = await setup(tester, 'penguin');
    await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: HomeScreen(app)));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Chemistry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(QuizScreen), findsOneWidget);
    expect(find.textContaining('Chemistry Lab'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 12));
  });

  testWidgets('a memory flash hides itself, then the answers appear', (tester) async {
    final app = await setup(tester, 'crow');
    await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: QuizScreen(app, Subject.numberRecall)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('👀 Remember this!'), findsOneWidget);
    expect(find.byType(OptionButton), findsNothing);
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('👀 Remember this!'), findsNothing);
    expect(find.byType(OptionButton), findsNWidgets(4));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 12));
  });
}
