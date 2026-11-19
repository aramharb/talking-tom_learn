import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:mimo_learns/camera_source.dart';
import 'package:mimo_learns/expression.dart';
import 'package:mimo_learns/funny_echo.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/mirror_screen.dart';
import 'package:mimo_learns/toon.dart';
import 'package:mimo_learns/voice.dart';
import 'package:mimo_learns/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A face as the detector would report it. The face is 300 x 400; the lips meet at y = 300.
Face face({
  double smile = 0.05,
  double eyeOpen = 0.95,
  double mouthGap = 2, // pixels between the lips
  double cornerDrop = 0, // pixels the mouth corners sit below the lip line (negative = up)
  bool lips = true,
}) {
  final lineY = 300 + mouthGap / 2;
  return Face(
    boundingBox: const Rect.fromLTWH(0, 0, 300, 400),
    smilingProbability: smile,
    leftEyeOpenProbability: eyeOpen,
    rightEyeOpenProbability: eyeOpen,
    landmarks: {
      if (lips) ...{
        FaceLandmarkType.leftMouth: FaceLandmark(type: FaceLandmarkType.leftMouth, position: Point(110, (lineY + cornerDrop).round())),
        FaceLandmarkType.rightMouth: FaceLandmark(type: FaceLandmarkType.rightMouth, position: Point(190, (lineY + cornerDrop).round())),
      },
    },
    contours: {
      if (lips) ...{
        FaceContourType.upperLipBottom: FaceContour(type: FaceContourType.upperLipBottom, points: [for (var x = 120; x <= 180; x += 20) Point(x, 300)]),
        FaceContourType.lowerLipTop: FaceContour(type: FaceContourType.lowerLipTop, points: [for (var x = 120; x <= 180; x += 20) Point(x, (300 + mouthGap).round())]),
      },
    },
  );
}

/// Feeds the same face many times so the smoothing settles.
Expression settle(ExpressionTracker t, Face? f, [int frames = 12]) {
  late Expression e;
  for (var i = 0; i < frames; i++) {
    e = t.update(f);
  }
  return e;
}

class FakeSource implements ExpressionSource {
  FakeSource({this.problem});
  final String? problem;
  final controller = StreamController<Expression>.broadcast();
  bool started = false, stopped = false;
  double cal = 1;

  @override
  Stream<Expression> get expressions => controller.stream;
  @override
  Future<String?> start() async {
    started = true;
    return problem;
  }

  @override
  Future<void> stop() async => stopped = true;
  @override
  Widget? preview() => null;
  @override
  double get calibration => cal;
  @override
  void recalibrate() {}
}

class RecordingVoice extends Voice {
  RecordingVoice(super.game);
  final said = <(String, double?, double, int?)>[];
  @override
  Future<void> sayWait(String text, {String lang = 'en', String? caption, double? pitch, double rate = 0.95, int? engine}) async {
    said.add((text, pitch, rate, engine));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('reading a face', () {
    test('a smile becomes a happy expression', () {
      final t = ExpressionTracker();
      final e = settle(t, face(smile: 0.92));
      expect(e.face, isTrue);
      expect(e.smile, greaterThan(0.8));
      expect(e.mood, ExprMood.happy);
    });

    test('it learns the resting mouth first, so a calm face is never "sad"', () {
      final t = ExpressionTracker();
      expect(t.calibrated, isFalse);
      // someone whose resting mouth naturally turns down a little
      final e = settle(t, face(cornerDrop: 5), ExpressionTracker.calibrationFrames + 4);
      expect(t.calibrated, isTrue);
      expect(t.calibrationProgress, 1);
      expect(e.sad, lessThan(0.1));
      expect(e.mood, ExprMood.neutral);
    });

    test('mouth corners pulled down (against the learned rest) read as sad', () {
      final t = ExpressionTracker();
      settle(t, face(), ExpressionTracker.calibrationFrames + 2);
      final e = settle(t, face(cornerDrop: 14), 14); // 14 px of a 400 px face = 3.5%
      expect(e.sad, greaterThan(0.7));
      expect(e.mood, ExprMood.sad);
    });

    test('squeezed-shut eyes with a frown make it stronger (crying)', () {
      final a = ExpressionTracker(), b = ExpressionTracker();
      settle(a, face(), ExpressionTracker.calibrationFrames + 2);
      settle(b, face(), ExpressionTracker.calibrationFrames + 2);
      final frown = settle(a, face(cornerDrop: 7), 14);
      final cry = settle(b, face(cornerDrop: 7, eyeOpen: 0.1), 14);
      expect(cry.sad, greaterThan(frown.sad));
    });

    test('before it has learned the resting mouth it never calls anyone sad', () {
      final t = ExpressionTracker();
      final e = t.update(face(cornerDrop: 20));
      expect(e.sad, 0);
    });

    test('a smile cancels sadness', () {
      final t = ExpressionTracker();
      settle(t, face(), ExpressionTracker.calibrationFrames + 2);
      final e = settle(t, face(cornerDrop: 14, smile: 0.95), 14);
      expect(e.sad, lessThan(0.3));
      expect(e.mood, ExprMood.happy);
    });

    test('closed eyes are sleepy, an open mouth is surprise', () {
      final t = ExpressionTracker();
      expect(settle(t, face(eyeOpen: 0.03)).mood, ExprMood.sleepy);
      final u = ExpressionTracker();
      final wow = settle(u, face(mouthGap: 40));
      expect(wow.mouthOpen, greaterThan(0.6));
      expect(wow.mood, ExprMood.surprised);
    });

    test('a face without lip data still gives smile and eyes', () {
      final e = settle(ExpressionTracker(), face(smile: 0.9, lips: false));
      expect(e.smile, greaterThan(0.8));
      expect(e.sad, 0);
      expect(e.mouthOpen, 0);
    });

    test('losing the face is forgiven for a moment, then it is gone', () {
      final t = ExpressionTracker();
      settle(t, face(smile: 0.9));
      expect(t.update(null).face, isTrue, reason: 'one missed frame is not a lost face');
      Expression last = Expression.none;
      for (var i = 0; i < 14; i++) {
        last = t.update(null);
      }
      expect(last.face, isFalse);
      expect(last.mood, ExprMood.noFace);
    });
  });

  group('funny echo', () {
    test('every repeat is a different voice: never one of the last three', () {
      final echo = FunnyEcho(Random(7));
      final used = <String>[];
      for (var i = 0; i < 300; i++) {
        final v = echo.pick();
        expect(used.reversed.take(3), isNot(contains(v.id)), reason: 'repeat after ${used.length} picks');
        used.add(v.id);
      }
      expect(used.toSet().length, FunnyEcho.all.length, reason: 'every style gets its turn');
    });

    test('the voices change the words and the sound', () {
      FunnyVoice v(String id) => FunnyEcho.all.firstWhere((x) => x.id == id);
      expect(v('baby').plan('really little').single.text, 'weawwy wittwe');
      expect(v('opera').plan('hello').single.text, 'helloooo');
      expect(v('robot').plan('good morning').map((u) => u.text), ['Beep boop.', 'good', 'morning']);
      expect(v('cave').plan('hello big world').map((u) => u.text).skip(1), ['world', 'world', 'world']);
      final squeaky = v('squeaky').plan('hi').single, giant = v('giant').plan('hi').single;
      expect(squeaky.pitch, greaterThan(giant.pitch));
      expect(squeaky.rate, greaterThan(giant.rate));
      // a song goes up and down word by word
      final pitches = v('song').plan('la la la la la').map((u) => u.pitch).toSet();
      expect(pitches.length, greaterThan(2));
      for (final style in FunnyEcho.all) {
        expect(style.plan('one two three').isNotEmpty, isTrue, reason: style.id);
      }
    });

    test('it speaks every part with the chosen voice and a phone voice picked at random', () async {
      SharedPreferences.setMockInitialValues({});
      final game = await GameState.load();
      final voice = RecordingVoice(game);
      final echo = FunnyEcho(Random(3));
      FunnyVoice? picked;
      final used = await echo.say(voice, '  good morning  ', onPick: (v) => picked = v);
      expect(used, same(picked));
      expect(voice.said.length, used.plan('good morning').length);
      expect(voice.said.map((s) => s.$4).toSet().length, 1, reason: 'one phone voice for the whole repeat');
      expect(voice.said.first.$4, inInclusiveRange(0, 3));

      // silence is not repeated
      voice.said.clear();
      await echo.say(voice, '   ');
      expect(voice.said, isEmpty);

      // and it can be cancelled part way
      voice.said.clear();
      var calls = 0;
      await FunnyEcho(Random(1)).say(voice, 'one two three four five six', alive: () => ++calls <= 1);
      expect(voice.said.length, lessThanOrEqualTo(1));
    });
  });

  group('the characters show expressions', () {
    testWidgets('every friend can smile and cry without errors', (tester) async {
      tester.view.physicalSize = Size(Toon.values.length * 200.0 + 20, 400); // all characters side by side
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() => Future.wait([for (final t in Toon.values) ToonRig.load(t)]));
      final clock = ValueNotifier(0);
      Widget row(double smile, double sad) => Row(children: [
            for (final t in Toon.values)
              SizedBox(
                width: 200,
                height: 200,
                child: ToonCharacter(
                  toon: t,
                  size: 200,
                  clock: clock,
                  stateOf: () => ToonIdle.of(t, 1500)
                    ..smile = smile
                    ..sad = sad,
                ),
              ),
          ]);
      for (final (smile, sad) in [(0.0, 0.0), (1.0, 0.0), (0.0, 1.0), (0.0, 0.5)]) {
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: row(smile, sad))));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull, reason: 'smile $smile sad $sad');
      }
    });
  });

  group('Mirror mode screen', () {
    Future<AppCtx> setup(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.runAsync(() => Future.wait([for (final t in Toon.values) ToonRig.load(t)]));
      final game = await GameState.load();
      game.sound = false;
      return AppCtx(game, Voice(game), Ear());
    }

    Future<void> finish(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    }

    testWidgets('asks a grown-up first, then the friends copy a smile and a sad face', (tester) async {
      final app = await setup(tester);
      final source = FakeSource();
      await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: MirrorScreen(app, sourceFactory: () => source)));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Turn on the camera'), findsOneWidget);
      expect(source.started, isFalse, reason: 'the camera never starts by itself');

      await tester.tap(find.text('🎥'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('ask a grown-up'), findsOneWidget);
      expect(source.started, isFalse, reason: 'not until someone agrees');

      // saying no keeps the camera off
      await tester.tap(find.text('Not now'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(source.started, isFalse);

      await tester.tap(find.text('🎥'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text("I'm a grown-up: allow"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(source.started, isTrue);
      expect(find.text('📷'), findsWidgets, reason: 'the button now turns the camera off');

      source.controller.add(const Expression(face: true, smile: 0.95));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('Happy!'), findsWidgets);
      expect(tester.takeException(), isNull);

      source.controller.add(const Expression(face: true, sad: 0.9));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('Sad face'), findsWidgets);

      source.controller.add(const Expression(face: true, eyesClosed: 0.95));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('Sleepy'), findsWidgets);

      source.controller.add(Expression.none);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('Show me your face'), findsWidgets);

      // turning the camera off stops it
      await tester.tap(find.text('📷').last);
      await tester.pump(const Duration(milliseconds: 100));
      expect(source.stopped, isTrue);
      expect(find.textContaining('Turn on the camera'), findsOneWidget);

      await finish(tester);
    });

    testWidgets('a refused camera permission is explained and nothing breaks', (tester) async {
      final app = await setup(tester);
      final source = FakeSource(problem: 'The camera is switched off for this app. Allow it to use Mirror mode.');
      await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: MirrorScreen(app, sourceFactory: () => source)));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('🎥'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text("I'm a grown-up: allow"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('switched off for this app'), findsOneWidget);
      expect(find.text('🎥'), findsOneWidget, reason: 'it can be tried again');
      expect(tester.takeException(), isNull);
      await finish(tester);
    });

    testWidgets('it learns your face first and says so', (tester) async {
      final app = await setup(tester);
      final source = FakeSource()..cal = 0.4;
      await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: MirrorScreen(app, sourceFactory: () => source)));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('🎥'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text("I'm a grown-up: allow"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      source.controller.add(const Expression(face: true));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('Learning your face'), findsWidgets);
      source.cal = 1;
      source.controller.add(const Expression(face: true, smile: 0.02)); // a new reading, so the screen updates
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('Calm face'), findsWidgets);
      await finish(tester);
    });

    testWidgets('as the home screen the camera starts by itself and one centered friend copies a head tilt', (tester) async {
      final app = await setup(tester);
      final source = FakeSource();
      await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: MirrorScreen(app, home: true, sourceFactory: () => source)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(source.started, isTrue, reason: 'always in mirror mode');
      expect(find.text('←'), findsNothing);
      expect(find.byType(ToonCharacter), findsOneWidget);
      source.controller.add(const Expression(face: true, smile: 0.9, tilt: 20));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  });
}
