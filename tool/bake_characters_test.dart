// Renders every animated part of the owl and the hedgehog to a tightly cropped PNG.
//
//   flutter test tool/bake_characters_test.dart
//
// Run it again whenever art/owl.svg or art/hedgehog.svg changes. Output goes to
// assets/characters/layers/ (one PNG per part plus layers.json with each part's position).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import 'toon_slicer.dart';

const _px = 800; // pixels used for the full 1000 x 1000 drawing
const _scale = _px / 1000;

void main() {
  testWidgets('bake character layers to PNG', (tester) async {
    tester.view.physicalSize = const Size(_px * 1.0, _px * 1.0);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final outDir = Directory('assets/characters/layers')..createSync(recursive: true);
    final manifest = <String, List<double>>{};
    final key = GlobalKey();

    // every character in art/, cut into its parts
    final jobs = <String, Map<String, String>>{
      for (final e in toonArt.entries)
        e.key: sliceToon(File('art/${e.value.$1}.svg').readAsStringSync(), e.value.$2),
    };
    // stale pictures from an earlier bake must not linger
    for (final f in outDir.listSync().whereType<File>()) {
      f.deleteSync();
    }

    for (final job in jobs.entries) {
      for (final part in job.value.entries) {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: RepaintBoundary(
              key: key,
              child: SizedBox.square(
                dimension: _px.toDouble(),
                child: SvgPicture.string(part.value, width: _px.toDouble(), height: _px.toDouble(), fit: BoxFit.fill),
              ),
            ),
          ),
        );
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
        await tester.pump();

        final bytes = await tester.runAsync(() async {
          final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final full = await boundary.toImage();
          final raw = (await full.toByteData(format: ui.ImageByteFormat.rawRgba))!;
          final b = _alphaBounds(raw, full.width, full.height);
          if (b == null) throw StateError('${job.key}_${part.key} rendered empty');
          // crop: draw the full image shifted so that only the used rectangle lands on the canvas
          final rec = ui.PictureRecorder();
          final canvas = Canvas(rec);
          canvas.drawImage(full, Offset(-b.left, -b.top), Paint());
          final cropped = await rec.endRecording().toImage(b.width.toInt(), b.height.toInt());
          final png = (await cropped.toByteData(format: ui.ImageByteFormat.png))!;
          manifest['${job.key}_${part.key}'] = [b.left / _scale, b.top / _scale, b.width / _scale, b.height / _scale];
          return png.buffer.asUint8List();
        });
        File('${outDir.path}/${job.key}_${part.key}.png').writeAsBytesSync(bytes!);
      }
    }

    File('${outDir.path}/layers.json').writeAsStringSync(
      const JsonEncoder.withIndent(' ').convert({
        for (final e in manifest.entries) e.key: [for (final v in e.value) double.parse(v.toStringAsFixed(2))],
      }),
    );
    // ignore: avoid_print
    print('baked ${manifest.length} layers into ${outDir.path}');
    await tester.pumpWidget(const SizedBox());
  });
}

/// The smallest rectangle (in pixels) that contains every visible pixel, with 2 px of padding.
Rect? _alphaBounds(ByteData raw, int w, int h) {
  var minX = w, minY = h, maxX = -1, maxY = -1;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (raw.getUint8((y * w + x) * 4 + 3) > 2) {
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
  }
  if (maxX < 0) return null;
  final left = (minX - 2).clamp(0, w - 1).toDouble();
  final top = (minY - 2).clamp(0, h - 1).toDouble();
  final right = (maxX + 3).clamp(1, w).toDouble();
  final bottom = (maxY + 3).clamp(1, h).toDouble();
  return Rect.fromLTRB(left, top, right, bottom);
}
