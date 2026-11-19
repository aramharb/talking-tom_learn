// Writes art/<name>.svg for every character drawn in street_cast.dart, plus a preview picture of
// each in build/art_preview/.
//
//   flutter test tool/write_art_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import 'street_cast.dart';

void main() {
  testWidgets('write character art', (tester) async {
    const px = 600.0;
    tester.view.physicalSize = const Size(px, px);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final preview = Directory('build/art_preview')..createSync(recursive: true);
    final key = GlobalKey();

    for (final e in drawCast().entries) {
      File('art/${e.key}.svg').writeAsStringSync(e.value);
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: key,
          child: Container(
            color: const Color(0xFF9E9E9E),
            child: SvgPicture.string(e.value, width: px, height: px),
          ),
        ),
      ));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump();
      final png = await tester.runAsync(() async {
        final img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
        return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      });
      File('${preview.path}/${e.key}.png').writeAsBytesSync(png!);
    }
    await tester.pumpWidget(const SizedBox());
  });
}
