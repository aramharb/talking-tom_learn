import 'dart:math';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ambient.dart';
import 'dances.dart';
import 'duo.dart';
import 'expression.dart';
import 'friends.dart';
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
  const SoloStage(this.app, this.friend, this.controller, {super.key, this.expression});

  /// How much wider than the screen the drawing is.
  static const zoom = 1.45;

  @override
  State<SoloStage> createState() => _SoloStageState();
}

class _SoloStageState extends State<SoloStage> with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();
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
    final s = toonStateFor(0, widget.controller.poseAt(0, now, spec), spec, now, talking: widget.app.voice.speaking);
    final face = widget.expression?.value;
    if (face != null) mirrorInto(s, face, now);
    return s;
  }

  void _say(String text) {
    widget.app.voice.sayStyled(text, VoiceStyles.resolve(widget.app.game.voicesFor(_f.id)));
  }

  void _tap() {
    HapticFeedback.selectionClick();
    widget.controller.react(0);
    _say(_f.lines[_rnd.nextInt(_f.lines.length)]);
  }

  void _dance() {
    HapticFeedback.mediumImpact();
    final m = Dances.pick(_f.id); // one of this character's own dances
    widget.controller.perform(m);
    _say("Watch me do the ${m.name}!");
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth, h = c.maxHeight;
      final side = max(w * SoloStage.zoom, h * 1.05);
      // the head sits near the top of the stage; feet, wings and arms run off the screen
      final left = (w - side) / 2;
      final top = h * 0.08 - side * 0.08;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        onLongPress: _dance,
        child: Stack(clipBehavior: Clip.hardEdge, children: [
          Positioned(
            left: left,
            top: top,
            width: side,
            height: side,
            child: ToonCharacter(toon: _f.toon, size: side, clock: _clock, stateOf: _stateOf, outfit: widget.app.game.outfitOf(_f.id)),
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
                return Center(child: MChip('${m.emoji} ${m.name}!', bg: const Color(0xFFFFF59D)));
              },
            ),
          ),
        ]),
      );
    });
  }
}
