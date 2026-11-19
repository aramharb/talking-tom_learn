// Draws every character through the app's real painter in a few states (rest, arms up, blinking
// and talking, sad, wearing a hat and glasses) into build/rig_preview/<name>.png.
//
//   flutter test tool/preview_rig_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/toon.dart';

void main() {
  testWidgets('preview the rigged characters', (tester) async {
    const cell = 260.0;
    final states = <(String, ToonState Function(), Map<String, String>)>[
      ('rest', () => ToonState()..time = 0.3, const {}),
      (
        'arms up',
        () => ToonState()
          ..armL = 150
          ..armR = -150
          ..time = 1,
        const {},
      ),
      (
        'blink+talk',
        () => ToonState()
          ..blink = 0.6
          ..talk = 1
          ..time = 2,
        const {},
      ),
      (
        'sad',
        () => ToonState()
          ..sad = 1
          ..time = 1.5,
        const {},
      ),
      (
        'outfit',
        () => ToonState()
          ..smile = 1
          ..time = 0.8,
        const {'hat': 'crown', 'glass': 'star', 'body': 'hoodie'},
      ),
      // legs: a knee lift with the weight on the other leg, a kick to the side, legs apart
      (
        'knee lift',
        () => ToonState()
          ..legL = 8
          ..lean = 6
          ..armL = 60
          ..armR = -60
          ..time = 1,
        const {},
      ),
      (
        'kick',
        () => ToonState()
          ..legR = 12
          ..lean = -8
          ..armL = 90
          ..armR = -40
          ..time = 1,
        const {},
      ),
      (
        'legs apart',
        () => ToonState()
          ..spread = 5
          ..armL = 110
          ..armR = -110
          ..time = 1,
        const {},
      ),
    ];
    tester.view.physicalSize = Size(cell * states.length, cell);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final out = Directory('build/rig_preview')..createSync(recursive: true);
    final key = GlobalKey();
    final clock = ValueNotifier(0);

    for (final t in Toon.values) {
      await tester.runAsync(() => ToonRig.load(t));
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            key: key,
            child: Container(
              color: const Color(0xFFB0BEC5),
              child: Row(
                children: [
                  for (final s in states)
                    ToonCharacter(
                      toon: t,
                      size: cell,
                      clock: clock,
                      stateOf: s.$2,
                      outfit: s.$3,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      await tester.pump();
      final png = await tester.runAsync(() async {
        final img =
            await (key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer
            .asUint8List();
      });
      File('${out.path}/${t.name}.png').writeAsBytesSync(png!);
    }
    await tester.pumpWidget(const SizedBox());
  });
}
