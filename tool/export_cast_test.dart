// Draws every character through the app's real painter, on a transparent background, into
// build/cast/<name>.png for the store screenshots (marketing/make_mockups.py).
//
//   flutter test tool/export_cast_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/toon.dart';

void main() {
  testWidgets('export the characters', (tester) async {
    const cell = 400.0;
    tester.view.physicalSize = const Size(cell, cell);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final out = Directory('build/cast')..createSync(recursive: true);
    final key = GlobalKey();
    final clock = ValueNotifier(0);

    for (final t in Toon.values) {
      await tester.runAsync(() => ToonRig.load(t));
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RepaintBoundary(
              key: key,
              child: ToonCharacter(
                toon: t,
                size: cell,
                clock: clock,
                stateOf: () => ToonState()
                  ..smile = 1
                  ..time = 0.3,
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
                .toImage(pixelRatio: 2.5);
        return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer
            .asUint8List();
      });
      File('${out.path}/${t.name}.png').writeAsBytesSync(png!);
    }
    await tester.pumpWidget(const SizedBox());
  });
}
