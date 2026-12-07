import 'dart:math';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ambient.dart';
import 'dances.dart';
import 'duo.dart';
import 'expression.dart';
import 'friends.dart';
import 'fun_data.dart';
import 'hud.dart';
import 'toon.dart';
import 'voices.dart';
import 'widgets.dart';

/// The chosen guide alone on stage, drawn bigger than the screen so only the head, shoulders and
/// arms are really in view and it feels like the character is right there with you.
/// Tap to chat, long press for a dance. Uses the same moves and animations as the duo stage.
class SoloStage extends StatefulWidget {
  final AppCtx app;
  final Friend friend;
  final DuoController controller;

  /// The player's face as seen by the background camera. The guide copies it.
  final ValueListenable<Expression>? expression;

  /// Called when the guide is touched, so a running joke or song can end. Returning true means the
  /// touch was used up (it stopped a song) and the guide should not chat as well.
  final bool Function()? onTouch;
  const SoloStage(
    this.app,
    this.friend,
    this.controller, {
    super.key,
    this.expression,
    this.onTouch,
  });

  /// How much wider than the screen the drawing is.
  static const zoom = 1.45;

  /// Whether a point of the drawing (1000 x 1000 units) is on the character's face.
  static bool faceAt(Toon t, double x, double y) {
    final fit = GearFits.of(t);
    return (x - fit.hx).abs() < fit.w * 0.5 && (y - fit.hy).abs() < fit.w * 0.6;
  }

  @override
  State<SoloStage> createState() => _SoloStageState();
}

class _SoloStageState extends State<SoloStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();
  final Random _rnd = Random();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  Friend get _f => widget.friend;

  ToonState _stateOf() {
    final now = DuoController.now();
    final spec = ToonSpecs.of(_f.toon);
    // the guide is the only one who talks, so any speech moves its mouth
    final s = toonStateFor(
      0,
      widget.controller.poseAt(0, now, spec),
      spec,
      now,
      talking: widget.app.voice.speaking,
    );
    final face = widget.expression?.value;
    if (face != null) mirrorInto(s, face, now);
    // after a slap: cross eyebrows and a tense, trembling body (the same look as an angry face)
    final anger = widget.controller.angerAt(now);
    if (anger > 0) {
      s.angry = max(s.angry, anger);
      s.armL -= 20 * anger;
      s.armR += 20 * anger;
      s.look = 0;
    }
    return s;
  }

  // ---- touch gestures: each cuts short what is playing, then the character goes back to idle ----

  /// Swipe up: the guide jumps.
  void _jump() {
    widget.onTouch?.call();
    if (!widget.controller.gesture(Moves.jump)) return;
    HapticFeedback.mediumImpact();
    _say(jumpLines[_rnd.nextInt(jumpLines.length)]);
  }

  /// Swipe down: the guide flops onto the ground.
  void _flop() {
    widget.onTouch?.call();
    if (!widget.controller.gesture(Moves.flop)) return;
    HapticFeedback.mediumImpact();
    _say(flopLines[_rnd.nextInt(flopLines.length)]);
  }

  int _lastFaceLine = -1;

  /// Tap on the face: the head snaps sideways at once (same frame) and the guide answers with a
  /// short friendly line. Taps during the reaction are ignored, so nothing piles up.
  void _slap() {
    if (widget.controller.angerAt(DuoController.now()) > 0 ||
        widget.app.voice.speaking)
      return;
    widget.onTouch?.call();
    if (!widget.controller.gesture(Moves.slap, angry: true)) return;
    HapticFeedback.heavyImpact();
    var i = _rnd.nextInt(faceTapLines.length);
    if (i == _lastFaceLine) i = (i + 1) % faceTapLines.length;
    _lastFaceLine = i;
    _say(faceTapLines[i]);
  }

  void _say(String text) {
    widget.app.voice.sayStyled(
      text,
      VoiceStyles.resolve(widget.app.game.voicesFor(_f.id)),
    );
  }

  void _tap() {
    HapticFeedback.selectionClick();
    if (widget.onTouch?.call() == true) return;
    widget.controller.react(0);
    _say(_f.lines[_rnd.nextInt(_f.lines.length)]);
  }

  void _dance() {
    HapticFeedback.mediumImpact();
    widget.onTouch?.call();
    final m = Dances.pick(_f.id); // one of this character's own dances
    widget.controller.perform(m);
    _say("Watch me do the ${m.name}!");
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth, h = c.maxHeight;
        final side = max(w * SoloStage.zoom, h * 1.05);
        // the head sits near the top of the stage; feet, wings and arms run off the screen
        final left = (w - side) / 2;
        final top = h * 0.08 - side * 0.08;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) {
            final x = (d.localPosition.dx - left) / side * 1000;
            final y = (d.localPosition.dy - top) / side * 1000;
            if (SoloStage.faceAt(_f.toon, x, y)) {
              _slap();
            } else {
              _tap();
            }
          },
          onLongPress: _dance,
          onVerticalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v < -450) {
              _jump();
            } else if (v > 450) {
              _flop();
            }
          },
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                left: left,
                top: top,
                width: side,
                height: side,
                child: ToonCharacter(
                  toon: _f.toon,
                  size: side,
                  clock: _clock,
                  stateOf: _stateOf,
                  outfit: widget.app.game.outfitOf(_f.id),
                ),
              ),
              // name tag and a voice button
              Positioned(
                left: 12,
                bottom: 10,
                child: GlossyButton(
                  '🗣️',
                  () => showVoiceSheet(context, widget.app, _f),
                  size: 44,
                  color: _f.color,
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ListenableBuilder(
                  listenable: widget.controller,
                  builder: (_, _) {
                    final m = widget.controller.move;
                    if (m == null) return const SizedBox.shrink();
                    return Center(
                      child: MChip(
                        '${m.emoji} ${m.name}!',
                        bg: const Color(0xFFFFF59D),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
