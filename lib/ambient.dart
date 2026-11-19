import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';

import 'camera_source.dart';
import 'expression.dart';
import 'toon.dart';

/// The camera working quietly in the background of the home screen: no buttons, no preview. It
/// only turns your face into an [Expression] that the guide copies.
///
/// It starts after a grown-up has agreed, pauses whenever another screen is open or the app is not
/// in front (the camera must never run unseen), and picks up again afterwards.
class AmbientSense {
  AmbientSense({this.onMood, ExpressionSource Function()? sourceFactory}) : _factory = sourceFactory ?? CameraExpressionSource.new;

  /// Called when your face changes mood (happy, sad, sleepy...).
  final void Function(ExprMood mood)? onMood;
  final ExpressionSource Function() _factory;

  /// What the face is doing right now, 0..1 values. [Expression.none] when there is no face or
  /// the camera is off.
  final ValueNotifier<Expression> expression = ValueNotifier(Expression.none);

  ExpressionSource? _source;
  StreamSubscription<Expression>? _sub;
  bool _starting = false;
  int _generation = 0; // changes on every pause, so a camera that was still starting gets shut again
  ExprMood _lastMood = ExprMood.noFace;

  /// A plain sentence about why the camera is not working (permission refused...), or null.
  String? problem;

  bool get running => _source != null;

  /// A small live picture of the camera, so you can see that it is looking at you.
  Widget? preview() => _source?.preview();

  /// 0..1: how far it has got learning your resting face.
  double get calibration => _source?.calibration ?? 0;
  bool get starting => _starting;

  /// True from [start] until the next [pause]. The first time, Android asks for the camera
  /// permission; that dialog sends the app to the background, which calls [pause] while the camera
  /// is still starting, and the resume that follows would be ignored. [_wanted] lets a start that
  /// was cut short by that try again.
  bool _wanted = false;

  Future<void> start() async {
    _wanted = true;
    if (running || _starting) return;
    _starting = true;
    final gen = _generation;
    final source = _factory();
    final failure = await source.start();
    _starting = false;
    if (failure != null || gen != _generation) {
      problem = failure;
      await source.stop();
      if (failure == null && _wanted) await start(); // paused and resumed while starting
      return;
    }
    problem = null;
    _source = source;
    _sub = source.expressions.listen((e) {
      expression.value = e;
      final mood = e.mood;
      if (mood != _lastMood) {
        _lastMood = mood;
        onMood?.call(mood);
      }
    });
  }

  /// Turns the camera off completely.
  Future<void> pause() async {
    _wanted = false;
    _generation++;
    final sub = _sub, source = _source;
    _sub = null;
    _source = null;
    expression.value = Expression.none;
    _lastMood = ExprMood.noFace;
    unawaited(sub?.cancel());
    await source?.stop();
  }

  Future<void> dispose() async {
    await pause();
    expression.dispose();
  }
}

/// Makes a character copy a face: they smile and cheer when you do, droop and cry when you look
/// sad, blink and doze when you do, and open their mouth when you open yours.
void mirrorInto(ToonState s, Expression e, int now) {
  if (!e.face) return;
  s.smile = e.smile;
  s.sad = e.sad;
  s.angry = e.angry;
  s.blink = max(s.blink, e.eyesClosed * 0.95);
  s.talk = max(s.talk, max(e.mouthOpen * 0.9, e.smile * 0.4));
  if (e.smile > 0.3) {
    s.bob -= e.smile * 10 * sin(now / 140).abs();
    final cheer = e.smile * 45 * (0.6 + 0.4 * sin(now / 180));
    s.armL += cheer;
    s.armR -= cheer;
    s.head += sin(now / 260) * 4 * e.smile;
  }
  if (e.sad > 0.3) {
    s.head += 7 * e.sad;
    s.bob += 10 * e.sad;
    s.lean += sin(now / 70) * 1.2 * e.sad;
    s.look = 0;
  }
  if (e.angry > 0.3) {
    // fists down, leaning in, trembling with anger
    s.armL -= 20 * e.angry;
    s.armR += 20 * e.angry;
    s.lean += sin(now / 40) * 1.5 * e.angry;
    s.head -= 4 * e.angry;
    s.look = 0;
  }
  if (e.mood == ExprMood.surprised) {
    // jump back with both arms up
    s.armL += 60 * e.mouthOpen;
    s.armR -= 60 * e.mouthOpen;
    s.bob -= 14 * e.mouthOpen;
    s.head -= 6 * e.mouthOpen;
  }
  if (e.eyesClosed > 0.7) s.head += 5;
}
