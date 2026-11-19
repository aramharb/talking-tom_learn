import 'dart:async';
import 'dart:io' show Platform;

import 'package:camera/camera.dart';
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:flutter/widgets.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import 'expression.dart';

/// Where expressions come from. The real one is the front camera; tests use a fake.
abstract class ExpressionSource {
  Stream<Expression> get expressions;

  /// Starts watching. Returns null when it works, or a friendly sentence about what went wrong
  /// (for example when the camera permission was refused).
  Future<String?> start();
  Future<void> stop();

  /// A small live picture of what the camera sees, or null when there is none.
  Widget? preview();

  /// 0..1: how far the learning of the person's resting face has got.
  double get calibration;
  void recalibrate();
}

/// The front camera plus on-device face detection. Pictures are never saved or sent anywhere:
/// each frame is looked at once and thrown away.
class CameraExpressionSource implements ExpressionSource {
  CameraController? _controller;
  FaceDetector? _detector;
  final _out = StreamController<Expression>.broadcast();
  final ExpressionTracker _tracker = ExpressionTracker();
  bool _busy = false;
  bool _stopped = false;
  int _lastMs = 0;

  static const _frameGapMs = 90; // about 10 looks per second is plenty for a face

  @override
  Stream<Expression> get expressions => _out.stream;

  @override
  double get calibration => _tracker.calibrationProgress;

  @override
  void recalibrate() => _tracker.recalibrate();

  @override
  Widget? preview() {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return null;
    return CameraPreview(c);
  }

  @override
  Future<String?> start() async {
    _stopped = false;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return 'This phone has no camera.';
      final cam = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => cameras.first);
      final controller = CameraController(
        cam,
        // 640 x 480: the lowest size at which the detector still finds the lips and eyebrows
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888,
      );
      _controller = controller;
      await controller.initialize(); // this is where Android asks for the camera permission
      _detector = FaceDetector(
        options: FaceDetectorOptions(
          enableClassification: true, // smiling and eyes open
          enableContours: true, // lips, to see an open mouth or a frown
          performanceMode: FaceDetectorMode.fast,
          minFaceSize: 0.2,
        ),
      );
      await controller.startImageStream(_onFrame);
      return null;
    } on CameraException catch (e) {
      await stop();
      return switch (e.code) {
        'CameraAccessDenied' => 'The camera is switched off for this app. Allow it to use Mirror mode.',
        'CameraPermissionsRequestOngoing' => 'Please answer the camera question first, then tap 🤪 again.',
        'CameraAccessDeniedWithoutPrompt' || 'CameraAccessRestricted' =>
          'The camera is blocked. A grown-up can allow it in the phone settings.',
        _ => 'The camera could not start. Try again.',
      };
    } catch (_) {
      await stop();
      return 'The camera could not start. Try again.';
    }
  }

  void _onFrame(CameraImage image) {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_busy || _stopped || now - _lastMs < _frameGapMs) return;
    _busy = true;
    _lastMs = now;
    _look(image).whenComplete(() => _busy = false);
  }

  Future<void> _look(CameraImage image) async {
    try {
      final input = _toInput(image);
      final detector = _detector;
      if (input == null || detector == null) return;
      final faces = await detector.processImage(input);
      if (_stopped) return;
      Face? biggest;
      for (final f in faces) {
        if (biggest == null || f.boundingBox.height > biggest.boundingBox.height) biggest = f;
      }
      _out.add(_tracker.update(biggest));
    } catch (_) {
      // one bad frame is not worth stopping for
    }
  }

  static const _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  /// Wraps a camera frame for ML Kit, turning it the right way up.
  InputImage? _toInput(CameraImage image) {
    final controller = _controller;
    if (controller == null) return null;
    final camera = controller.description;
    InputImageRotation? rotation;
    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(camera.sensorOrientation);
    } else if (Platform.isAndroid) {
      var compensation = _orientations[controller.value.deviceOrientation] ?? 0;
      if (camera.lensDirection == CameraLensDirection.front) {
        compensation = (camera.sensorOrientation + compensation) % 360;
      } else {
        compensation = (camera.sensorOrientation - compensation + 360) % 360;
      }
      rotation = InputImageRotationValue.fromRawValue(compensation);
    }
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    final okFormat = (Platform.isAndroid && format == InputImageFormat.nv21) || (Platform.isIOS && format == InputImageFormat.bgra8888);
    if (format == null || !okFormat || image.planes.length != 1) return null;
    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  @override
  Future<void> stop() async {
    _stopped = true;
    final c = _controller;
    final d = _detector;
    _controller = null;
    _detector = null;
    try {
      if (c != null && c.value.isStreamingImages) await c.stopImageStream();
    } catch (_) {}
    try {
      await c?.dispose();
    } catch (_) {}
    try {
      await d?.close();
    } catch (_) {}
  }
}
