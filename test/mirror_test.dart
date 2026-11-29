import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:mimo_learns/camera_source.dart';
import 'package:mimo_learns/expression.dart';
import 'package:mimo_learns/toon.dart';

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
}
