import 'dart:math';

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

enum ExprMood { noFace, neutral, happy, sad, angry, sleepy, surprised }

/// What a face is doing right now, each value 0..1.
class Expression {
  final bool face; // a face is in view
  final double smile, sad, mouthOpen, eyesClosed;

  /// 0..1: eyebrows pulled down towards the eyes (a cross, frowning face).
  final double angry;

  /// Head tilt in degrees (positive = clockwise as seen in a mirror), so the character tilts too.
  final double tilt;
  const Expression({this.face = false, this.smile = 0, this.sad = 0, this.mouthOpen = 0, this.eyesClosed = 0, this.tilt = 0, this.angry = 0});
  static const none = Expression();

  ExprMood get mood {
    if (!face) return ExprMood.noFace;
    if (smile > 0.55) return ExprMood.happy;
    if (angry > 0.5 && angry >= sad) return ExprMood.angry;
    if (sad > 0.5) return ExprMood.sad;
    if (eyesClosed > 0.75) return ExprMood.sleepy;
    if (mouthOpen > 0.6 && smile < 0.4) return ExprMood.surprised;
    return ExprMood.neutral;
  }
}

/// Raw numbers read from one detected face, before smoothing.
class FaceReading {
  final double smile, eyesClosed, mouthOpen;

  /// Head roll in degrees.
  final double tilt;

  /// How far the mouth corners sit below the line where the lips meet, as a fraction of the face
  /// height. Positive = corners down (a frown), negative = corners up (a smile).
  final double frown;

  /// The gap between the eyebrows and the eyes, as a fraction of the face height, or null when
  /// the detector did not find them. Smaller = brows pulled down (angry).
  final double? brow;
  const FaceReading(this.smile, this.eyesClosed, this.mouthOpen, this.frown, [this.tilt = 0, this.brow]);

  static double _meanY(List<Point<int>> points) => points.fold<double>(0, (a, p) => a + p.y) / points.length;

  static FaceReading of(Face f) {
    final h = f.boundingBox.height <= 0 ? 1.0 : f.boundingBox.height;
    final smile = f.smilingProbability ?? 0.0;
    final l = f.leftEyeOpenProbability, r = f.rightEyeOpenProbability;
    final eyesClosed = (l != null && r != null) ? 1 - (l + r) / 2 : 0.0;

    var mouthOpen = 0.0, frown = 0.0;
    final upper = f.contours[FaceContourType.upperLipBottom]?.points;
    final lower = f.contours[FaceContourType.lowerLipTop]?.points;
    if (upper != null && upper.isNotEmpty && lower != null && lower.isNotEmpty) {
      final uy = _meanY(upper), ly = _meanY(lower);
      mouthOpen = (((ly - uy) / h - 0.015) / 0.09).clamp(0.0, 1.0);
      final left = f.landmarks[FaceLandmarkType.leftMouth]?.position;
      final right = f.landmarks[FaceLandmarkType.rightMouth]?.position;
      if (left != null && right != null) frown = ((left.y + right.y) / 2 - (uy + ly) / 2) / h;
    }
    double? brow;
    final gaps = <double>[];
    for (final (b, e) in const [
      (FaceContourType.leftEyebrowBottom, FaceContourType.leftEye),
      (FaceContourType.rightEyebrowBottom, FaceContourType.rightEye),
    ]) {
      final bp = f.contours[b]?.points, ep = f.contours[e]?.points;
      if (bp == null || bp.isEmpty || ep == null || ep.isEmpty) continue;
      // measured to the middle of the eye, which stays put when the eyes narrow
      gaps.add((_meanY(ep) - _meanY(bp)) / h);
    }
    if (gaps.isNotEmpty) brow = gaps.reduce((a, b) => a + b) / gaps.length;
    return FaceReading(smile, eyesClosed, mouthOpen, frown, f.headEulerAngleZ ?? 0, brow);
  }
}

/// Turns a stream of detected faces into steady expressions.
///
/// Phone face detectors report smiles and open eyes but not sadness. Sadness is estimated from
/// the mouth: corners pulled down, and eyes squeezed shut makes it stronger (crying). Because
/// every mouth is a little different, the first few neutral frames are used to learn the person's
/// resting mouth, and sadness is measured against that.
class ExpressionTracker {
  /// How many neutral frames are used to learn the resting mouth.
  static const calibrationFrames = 15;

  /// How much extra downturn (as a fraction of the face height) is a full sad face.
  static const frownStart = 0.006, frownFull = 0.03;

  /// How much lower the brows sit (as a fraction of the face height) for a fully angry face.
  static const browStart = 0.006, browFull = 0.022;

  double _smile = 0, _sad = 0, _open = 0, _closed = 0, _tilt = 0, _angry = 0;
  double? _baseline, _browBase;
  final List<double> _calibration = [], _browCalibration = [];
  int _missing = 0;

  bool get calibrated => _baseline != null;
  double get calibrationProgress => calibrated ? 1 : _calibration.length / calibrationFrames;

  /// Forget the learned resting mouth, e.g. when a different person sits down.
  void recalibrate() {
    _baseline = null;
    _browBase = null;
    _calibration.clear();
    _browCalibration.clear();
  }

  static double _ease(double current, double target, [double rate = 0.4]) => current + (target - current) * rate;

  Expression update(Face? face) {
    if (face == null) {
      // keep the last expression for a moment so one missed frame does not make anyone flicker
      if (++_missing > 4) {
        _smile = _ease(_smile, 0);
        _sad = _ease(_sad, 0);
        _open = _ease(_open, 0);
        _closed = _ease(_closed, 0);
        _tilt = _ease(_tilt, 0);
        _angry = _ease(_angry, 0);
      }
      return _missing > 12 ? Expression.none : _current(true);
    }
    _missing = 0;
    final m = FaceReading.of(face);

    if (_baseline == null && m.smile < 0.25 && m.mouthOpen < 0.25 && m.eyesClosed < 0.5) {
      _calibration.add(m.frown);
      if (_calibration.length >= calibrationFrames) {
        _baseline = _calibration.reduce((a, b) => a + b) / _calibration.length;
      }
      if (m.brow != null) _browCalibration.add(m.brow!);
      if (_baseline != null && _browCalibration.isNotEmpty) {
        _browBase = _browCalibration.reduce((a, b) => a + b) / _browCalibration.length;
      }
    }

    var angryRaw = 0.0;
    if (_browBase != null && m.brow != null) {
      angryRaw = ((_browBase! - m.brow! - browStart) / (browFull - browStart)).clamp(0.0, 1.0);
      angryRaw *= 1 - (m.smile * 1.5).clamp(0.0, 1.0); // a smile is never cross
      if (m.eyesClosed > 0.8) angryRaw *= 0.3; // shut eyes pull the brows down too
    }

    var sadRaw = 0.0;
    if (_baseline != null) {
      sadRaw = ((m.frown - _baseline! - frownStart) / (frownFull - frownStart)).clamp(0.0, 1.0);
      sadRaw *= 1 - (m.smile * 1.5).clamp(0.0, 1.0); // a smile cancels sadness
      if (m.eyesClosed > 0.6 && sadRaw > 0.25) sadRaw = min(1.0, sadRaw + 0.25); // squeezed eyes: crying
    }

    _smile = _ease(_smile, m.smile);
    _sad = _ease(_sad, sadRaw);
    _open = _ease(_open, m.mouthOpen);
    _closed = _ease(_closed, m.eyesClosed);
    _tilt = _ease(_tilt, m.tilt.clamp(-30.0, 30.0));
    _angry = _ease(_angry, angryRaw);
    return _current(true);
  }

  Expression _current(bool face) =>
      Expression(face: face, smile: _smile, sad: _sad, mouthOpen: _open, eyesClosed: _closed, tilt: _tilt, angry: _angry);
}
