import 'dart:math';
import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:mimo_learns/expression.dart';

/// A 300 x 400 face whose eyes sit at y = 150 and whose brows are [gap] pixels above them.
Face face(double gap) => Face(
      boundingBox: const Rect.fromLTWH(0, 0, 300, 400),
      smilingProbability: 0.05,
      leftEyeOpenProbability: 0.95,
      rightEyeOpenProbability: 0.95,
      landmarks: {
        FaceLandmarkType.leftMouth: FaceLandmark(type: FaceLandmarkType.leftMouth, position: const Point(110, 301)),
        FaceLandmarkType.rightMouth: FaceLandmark(type: FaceLandmarkType.rightMouth, position: const Point(190, 301)),
      },
      contours: {
        FaceContourType.upperLipBottom: FaceContour(type: FaceContourType.upperLipBottom, points: const [Point(120, 300), Point(180, 300)]),
        FaceContourType.lowerLipTop: FaceContour(type: FaceContourType.lowerLipTop, points: const [Point(120, 302), Point(180, 302)]),
        for (final (b, e, x) in [
          (FaceContourType.leftEyebrowBottom, FaceContourType.leftEye, 100),
          (FaceContourType.rightEyebrowBottom, FaceContourType.rightEye, 200),
        ]) ...{
          b: FaceContour(type: b, points: [Point(x - 10, (150 - gap).round()), Point(x + 10, (150 - gap).round())]),
          e: FaceContour(type: e, points: [Point(x - 10, 150), Point(x + 10, 150)]),
        },
      },
    );

Expression settle(ExpressionTracker t, Face f, int n) {
  late Expression e;
  for (var i = 0; i < n; i++) {
    e = t.update(f);
  }
  return e;
}

void main() {
  test('brows pulled down towards the eyes read as angry', () {
    final t = ExpressionTracker();
    settle(t, face(40), ExpressionTracker.calibrationFrames + 2);
    expect(settle(t, face(40), 10).mood, ExprMood.neutral);
    final e = settle(t, face(28), 14); // 12 px of 400 = 3% lower
    expect(e.angry, greaterThan(0.7));
    expect(e.mood, ExprMood.angry);
  });
}
