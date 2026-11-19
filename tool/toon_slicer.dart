// Development-only helpers that cut a layered character SVG (art/<name>.svg) into one small SVG per
// animated part. tool/bake_characters_test.dart renders each part to a cropped PNG in
// assets/characters/layers/, which is all the app loads at runtime.
//
// Convention in the art files: everything lives inside `<g id="<prefix>-root">`, every direct child
// of the root has an id (`<prefix>-feet`, `<prefix>-wing-left`, ...), and each eye contains a
// `-pupil-` group and an `-eyelid-` group. The part's PNG name is the id without the prefix and
// with dashes turned into underscores (`owl-wing-left` -> `wing_left`).

/// File name (in art/) and id prefix for every character.
const toonArt = {
  'owl': ('owl', 'owl'),
  'hedgehog': ('hedgehog', 'hog'),
  'turtle': ('turtle', 'turtle'),
  'penguin': ('penguin', 'penguin'),
  'octopus': ('octopus', 'octopus'),
  'crow': ('crow', 'crow'),
  'cat': ('cat', 'cat'),
  'panda': ('panda', 'panda'),
};

/// The element (a `<g>` with balanced children, or a self-closing `<path>`) that has this id.
String element(String svg, String id) {
  final m = RegExp('<(g|path)\\s+id="$id"').firstMatch(svg);
  if (m == null) throw StateError('layer "$id" not found in the SVG');
  if (m[1] == 'path') return svg.substring(m.start, svg.indexOf('/>', m.start) + 2);
  return balanced(svg, m.start);
}

String balanced(String s, int start) {
  var depth = 0;
  for (final m in RegExp(r'<g[\s>]|</g>').allMatches(s, start)) {
    depth += m[0] == '</g>' ? -1 : 1;
    if (depth == 0) return s.substring(start, m.end);
  }
  throw StateError('unbalanced <g> in the SVG');
}

/// The direct children of a group's inner markup, as separate element strings.
List<String> children(String inner) {
  final out = <String>[];
  var i = 0;
  while (true) {
    i = inner.indexOf('<', i);
    if (i < 0) break;
    final open = RegExp(r'<(\w+)([^>]*?)(/?)>').matchAsPrefix(inner, i);
    if (open == null) break; // a closing tag: nothing left
    final tag = open[1]!;
    final int end;
    if (open[3] == '/') {
      end = open.end;
    } else if (tag == 'g') {
      end = i + balanced(inner, i).length;
    } else {
      final close = '</$tag>';
      end = inner.indexOf(close, i) + close.length;
    }
    out.add(inner.substring(i, end));
    i = end;
  }
  return out;
}

String _innerOf(String group) => group.substring(group.indexOf('>') + 1, group.length - '</g>'.length);

/// The sliding eyelid, without its built-in "hidden" offset so the app can slide it itself.
String _lidOf(String eyelidGroup) {
  final lid = balanced(eyelidGroup, eyelidGroup.indexOf('<g class="lid"'));
  return lid.replaceFirst(RegExp(r' transform="translate\([^"]*\)"'), '');
}

/// The `<svg>` opening tag plus gradients and clip paths. The blur filter is dropped because
/// it is only used by the ground shadow, which the app draws itself.
String _header(String svg) =>
    svg.substring(0, svg.indexOf('</defs>') + 7).replaceAll(RegExp(r'<filter.*?</filter>', dotAll: true), '');

String? _idOf(String element) => RegExp(r'^<\w+[^>]*? id="([^"]+)"').firstMatch(element)?[1];

/// Each part's name (the PNG file name) mapped to a complete one-part SVG document.
Map<String, String> sliceToon(String svg, String prefix) {
  final head = _header(svg);
  String doc(String body) => '$head$body</svg>';

  final rootStart = svg.indexOf('<g id="$prefix-root"');
  if (rootStart < 0) throw StateError('no $prefix-root group');
  final root = balanced(svg, rootStart);
  final out = <String, String>{};

  String nameOf(String id) => id.substring(prefix.length + 1).replaceAll('-', '_');

  for (final child in children(_innerOf(root))) {
    final id = _idOf(child);
    if (id == null) throw StateError('a direct child of $prefix-root has no id: ${child.substring(0, 60)}');
    final name = nameOf(id);

    // ---- eyes: the white of the eye, the pupil and the sliding lid are three parts
    if (name == 'eye_left' || name == 'eye_right') {
      final side = name.substring(4);
      final pupil = element(child, '$prefix-pupil-$side');
      final eyelid = element(child, '$prefix-eyelid-$side');
      out[name] = doc(child.replaceFirst(pupil, '').replaceFirst(eyelid, ''));
      out['pupil_$side'] = doc(pupil);
      out['lid_$side'] = doc(_lidOf(eyelid));
      continue;
    }

    // ---- parts that hide an animated part inside them
    switch ('$prefix:$name') {
      case 'owl:cap':
        final tassel = element(child, 'owl-tassel');
        final cap = RegExp(r'transform="([^"]*)"').firstMatch(child.substring(0, child.indexOf('>')))?[1];
        out['cap'] = doc(child.replaceFirst(tassel, ''));
        out['tassel'] = doc('<g${cap == null ? '' : ' transform="$cap"'}>$tassel</g>');
      case 'owl:abacus':
        var frame = child;
        for (var n = 1; n <= 4; n++) {
          final row = element(child, 'owl-abacus-row-$n');
          final beads = balanced(row, row.indexOf('<g class="beads"'));
          frame = frame.replaceFirst(beads, '');
          out['beads_$n'] = doc(beads);
        }
        out['abacus'] = doc(frame);
      case 'owl:symbols':
        final parts = children(_innerOf(child));
        for (var i = 0; i < parts.length; i++) {
          out['symbol_${i + 1}'] = doc(parts[i]);
        }
      case 'hog:scarf':
        final tail = element(child, 'hog-scarf-tail');
        out['scarf'] = doc(child.replaceFirst(tail, ''));
        out['scarf_tail'] = doc(tail);
      case 'turtle:arm_right':
        final continents = element(child, 'turtle-continents');
        out['arm_right'] = doc(child.replaceFirst(continents, ''));
        out['continents'] = doc(continents);
      case 'penguin:flipper_right':
        final bubbles = element(child, 'penguin-bubbles');
        out['flipper_right'] = doc(child.replaceFirst(bubbles, ''));
        final circles = children(_innerOf(bubbles));
        for (var i = 0; i < circles.length; i++) {
          out['bubble_${i + 1}'] = doc(circles[i]);
        }
      case 'cat:echo':
        final rings = children(_innerOf(child));
        for (var i = 0; i < rings.length; i++) {
          out['echo_${i + 1}'] = doc(rings[i]);
        }
      default:
        out[name] = doc(child);
    }
  }
  return out;
}
