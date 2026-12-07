// Draws the seven characters as tall, standing, real-looking animals in streetwear (a white tee,
// shorts and sneakers, like a modern cartoon mascot) and writes them to art/<name>.svg.
//
//   flutter test tool/write_art_test.dart      (writes the SVGs and a preview of each)
//   flutter test tool/bake_characters_test.dart (cuts them into the PNG layers the app loads)
//
// Every character shares one skeleton so the animation rig in lib/toon.dart stays simple:
// head around (500, 330), neck at (500, 505), shoulders at (400, 578) and (600, 578), feet on the
// ground at y = 958. The part ids follow tool/toon_slicer.dart.

import 'dart:math';

const ink = '#22170f';

/// The dark cartoon outline used on every shape.
String ol([double w = 7]) =>
    'stroke="$ink" stroke-width="$w" stroke-linejoin="round" stroke-linecap="round"';

/// Mirrors a path (absolute M, L, C, Q, S, T commands only) left to right about x = 500.
String mx(String d) => d.replaceAllMapped(
  RegExp(r'(-?\d+(?:\.\d+)?)([ ,])(-?\d+(?:\.\d+)?)'),
  (m) => '${_n(1000 - double.parse(m[1]!))}${m[2]}${m[3]}',
);

String _n(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

/// A shape. Outlined, filled shapes also get the shared light: brighter towards the top left and
/// darker on the far side, so every part looks round (see [_lightDefs]).
String path(String d, String fill, {String extra = ''}) {
  final solid = extra.contains('stroke="$ink"') && fill != 'none';
  if (!solid) return '<path d="$d" fill="$fill" $extra/>';
  return '<path d="$d" fill="$fill" $extra/><path d="$d" fill="url(#vol)"/><path d="$d" fill="none" $extra/>';
}

/// Lighting shared by every character: [vol] rounds a shape, [cyl] rounds a limb drawn as a
/// thick line, [ao] is a soft contact shadow where two parts touch.
const _lightDefs =
    '<radialGradient id="vol" cx="0.32" cy="0.24" r="0.95">'
    '<stop offset="0" stop-color="#fff" stop-opacity=".7"/><stop offset=".12" stop-color="#fff" stop-opacity=".38"/>'
    '<stop offset=".36" stop-color="#fff" stop-opacity="0"/>'
    '<stop offset=".56" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".52"/></radialGradient>'
    '<linearGradient id="cyl" x1="0" y1="0" x2="1" y2="0">'
    '<stop offset="0" stop-color="#000" stop-opacity=".25"/><stop offset=".3" stop-color="#fff" stop-opacity=".32"/>'
    '<stop offset=".55" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".4"/></linearGradient>'
    '<radialGradient id="ao" cx="0.5" cy="0.5" r="0.5">'
    '<stop offset="0" stop-color="#000" stop-opacity=".42"/><stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>';

/// A soft contact shadow.
String ao(double cx, double cy, double rx, double ry) =>
    '<ellipse cx="$cx" cy="$cy" rx="$rx" ry="$ry" fill="url(#ao)"/>';

/// Outlined circles and ellipses get the same light as paths: a copy filled with [vol], then the
/// outline again on top.
String _lightRound(
  String svg,
) => svg.replaceAllMapped(RegExp('<(circle|ellipse)([^>]*?)/>'), (m) {
  final attrs = m[2]!;
  if (!attrs.contains('stroke="$ink"') || attrs.contains('fill="none"'))
    return m[0]!;
  final geo = RegExp(r'\b(cx|cy|r|rx|ry)="[^"]*"')
      .allMatches(attrs)
      .map((g) => g[0])
      .join(' ');
  final line = RegExp(r'\b(stroke|stroke-width|stroke-linejoin)="[^"]*"')
      .allMatches(attrs)
      .map((g) => g[0])
      .join(' ');
  return '${m[0]}<${m[1]} $geo fill="url(#vol)"/><${m[1]} $geo fill="none" $line/>';
});
String both(String d, String fill, {String extra = ''}) =>
    path(d, fill, extra: extra) + path(mx(d), fill, extra: extra);

/// Strokes only (fur strands, stripes, laces).
String lines(String d, String color, double w, {double opacity = 1}) =>
    '<path d="$d" fill="none" stroke="$color" stroke-width="$w" stroke-linecap="round" stroke-linejoin="round"${opacity < 1 ? ' stroke-opacity="$opacity"' : ''}/>';
String bothLines(String d, String color, double w, {double opacity = 1}) =>
    lines(d, color, w, opacity: opacity) +
    lines(mx(d), color, w, opacity: opacity);

String lin(String id, String a, String b, {String x2 = '0', String y2 = '1'}) =>
    '<linearGradient id="$id" x1="0" y1="0" x2="$x2" y2="$y2"><stop offset="0" stop-color="$a"/><stop offset="1" stop-color="$b"/></linearGradient>';
String rad(
  String id,
  List<(double, String)> stops, {
  double cx = 0.5,
  double cy = 0.4,
  double r = 0.7,
  bool user = false,
}) =>
    '<radialGradient id="$id" cx="$cx" cy="$cy" r="$r"${user ? ' gradientUnits="userSpaceOnUse"' : ''}>'
    '${stops.map((s) => '<stop offset="${s.$1}" stop-color="${s.$2}"/>').join()}</radialGradient>';

/// The whole file: gradients, the ground shadow (dropped by the slicer) and the root group.
String doc(
  String p,
  String defs,
  List<String> parts, {
  (double, double)? eyeL,
  (double, double)? eyeR,
  double eyeR0 = 40,
}) {
  final clips = eyeL == null
      ? ''
      : '<clipPath id="clipL"><circle cx="${eyeL.$1}" cy="${eyeL.$2}" r="$eyeR0"/></clipPath>'
            '<clipPath id="clipR"><circle cx="${eyeR!.$1}" cy="${eyeR.$2}" r="$eyeR0"/></clipPath>';
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 1000" width="1000" height="1000"><defs>$_lightDefs$defs$clips'
      '<filter id="blur" x="-20%" y="-60%" width="140%" height="220%"><feGaussianBlur stdDeviation="14"/></filter></defs>'
      '<ellipse id="$p-shadow" cx="500" cy="958" rx="230" ry="26" fill="#000" opacity=".28" filter="url(#blur)"/>'
      '<g id="$p-root">${_lightRound(parts.join())}</g></svg>';
}

/// A part with the id the slicer expects.
String part(String p, String name, String inner) =>
    '<g id="$p-$name">$inner</g>';

// ------------------------------------------------------------------ eyes

/// One eye: the white, the iris and pupil (which look around) and the lid that slides down to
/// blink. [hidden] is how far the lid is pushed up out of sight.
String eye(
  String p,
  String side,
  double cx,
  double cy,
  double r, {
  required String iris,
  required String lid,
  bool slit = false,
  bool small = false,
  String lash = ink,
}) {
  final clip = side == 'left' ? 'clipL' : 'clipR';
  final hidden = 2 * r + 12;
  final ir = small ? r * 0.55 : r * 0.8;
  final pr = small ? r * 0.36 : r * 0.42;
  final dir = side == 'left' ? 1 : -1;
  final pupil = slit
      ? '<ellipse cx="$cx" cy="${cy + 3}" rx="${r * 0.15}" ry="${r * 0.6}" fill="#0b0b0b"/>'
      : '<circle cx="$cx" cy="${cy + 3}" r="$pr" fill="#0b0b0b"/>';
  return '<g id="$p-eye-$side">'
      '<circle cx="$cx" cy="$cy" r="${r + 3}" fill="url(#sclera)" ${ol(6)}/>'
      '<g clip-path="url(#$clip)">'
      '<g id="$p-pupil-$side">'
      '${small ? '' : '<circle cx="$cx" cy="${cy + 3}" r="$ir" fill="url(#iris)"/>'}'
      '${small ? '' : '<circle cx="$cx" cy="${cy + 3}" r="$ir" fill="none" stroke="#000" stroke-opacity=".35" stroke-width="3"/>'}'
      '$pupil'
      '<circle cx="${cx - r * 0.28 * dir}" cy="${cy - r * 0.25}" r="${r * 0.2}" fill="#fff"/>'
      '<circle cx="${cx + r * 0.25 * dir}" cy="${cy + r * 0.3}" r="${r * 0.09}" fill="#fff" opacity=".85"/>'
      '</g></g>'
      '<g id="$p-eyelid-$side"><g clip-path="url(#$clip)"><g class="lid" transform="translate(0,-$hidden)">'
      '<circle cx="$cx" cy="$cy" r="${r + 8}" fill="$lid"/>'
      '<path d="M${cx - r},${cy + r * 0.5} Q$cx,${cy + r * 0.95} ${cx + r},${cy + r * 0.5}" fill="none" stroke="$lash" stroke-width="6" stroke-linecap="round"/>'
      '</g></g></g>'
      '</g>';
}

/// The upper lid crease that gives the eyes a calm, cool look (drawn on the head, above the eye).
String brow(
  double cx,
  double cy,
  double r,
  String color, {
  double tilt = 0,
}) => lines(
  'M${cx - r - 4},${cy - r * 0.55 + tilt} Q$cx,${cy - r * 1.25} ${cx + r + 4},${cy - r * 0.55 - tilt}',
  color,
  7,
);

// ------------------------------------------------------------------ shared body

/// Soft fur neck, legs, a white tee with a print and a pair of shorts.
String torso({
  required String fur,
  String tee = 'url(#tee)',
  String shorts = 'url(#shorts)',
  String print = '',
  String legs = '',
  bool skipLegs = true, // the legs are separate parts now, see legParts
  String? neckFur,
}) {
  const neck = 'M452,470 L548,470 L556,556 L444,556 Z';
  const teeD =
      'M424,540 Q500,566 576,540 L606,556 Q630,568 630,604 L622,772 Q500,792 378,772 L370,604 Q370,568 394,556 Z';
  const shortsD =
      'M382,754 L618,754 L630,874 Q578,884 514,878 L500,822 L486,878 Q422,884 370,874 Z';
  const legL = 'M418,866 L464,866 L462,926 L420,926 Z';
  return [
    if (!skipLegs) path(legL, fur, extra: ol(6)),
    if (!skipLegs) path(mx(legL), fur, extra: ol(6)),
    // the shorts and the shoes shade the legs
    if (!skipLegs)
      ao(441, 878, 30, 14) +
          ao(559, 878, 30, 14) +
          ao(441, 924, 28, 8) +
          ao(559, 924, 28, 8),
    legs,
    path(neck, neckFur ?? fur, extra: ol(6)),
    // the head casts a shadow down the neck
    ao(500, 500, 70, 44),
    path(shortsD, shorts, extra: ol()),
    lines('M500,822 L500,800', ink, 5, opacity: .6),
    // the shorts' pocket seams and a fold
    bothLines('M392,780 Q420,790 432,770', '#000', 4, opacity: .25),
    path(teeD, tee, extra: ol()),
    // collar rib and soft folds
    lines('M430,548 Q500,580 570,548', '#000', 5, opacity: .18),
    bothLines('M404,700 Q420,730 414,764', '#000', 4, opacity: .1),
    // shading down one side
    path(
      'M600,580 Q622,600 616,772 Q600,776 586,778 Q604,690 584,590 Z',
      '#000',
      extra: 'opacity=".07"',
    ),
    print,
    // under the chin and under the arms, the tee is in shadow
    ao(500, 552, 86, 26),
    ao(386, 690, 22, 70),
    ao(614, 690, 22, 70),
    ao(500, 772, 120, 12),
  ].join();
}

/// An arm hanging from the shoulder with a short sleeve and a paw (or glove) at the end.
/// Drawn for the left side; [right] mirrors it.
String arm({
  required String fur,
  String sleeve = 'url(#tee)',
  String paw = '#fffaf2',
  bool right = false,
  String extra = '',
  bool fingers = true,
  String? hand,
}) {
  final parts = [
    // the arm: a dark outline under a fur stroke
    lines('M398,592 Q370,690 366,786', ink, 52),
    lines('M398,592 Q370,690 366,786', fur, 38),
    // round the arm like a cylinder
    lines('M398,592 Q370,690 366,786', 'url(#cyl)', 38),
    // the sleeve shades the top of the arm
    ao(394, 656, 26, 18),
    // a lighter edge of fur on the outside
    lines('M384,640 Q372,700 368,760', '#fff', 6, opacity: .18),
    // the hand
    hand ??
        path(
          'M338,786 Q336,760 366,758 Q396,760 396,788 Q398,822 368,828 Q338,824 338,786 Z',
          paw,
          extra: ol(6),
        ),
    if (fingers && hand == null)
      lines(
        'M356,806 L356,822 M370,808 L371,826 M384,804 L385,820',
        ink,
        4,
        opacity: .6,
      ),
    // the sleeve over the shoulder
    path(
      'M372,566 Q402,548 428,566 Q434,600 426,648 Q396,662 360,650 Q352,600 372,566 Z',
      sleeve,
      extra: ol(),
    ),
    lines('M362,640 Q394,652 426,638', '#000', 4, opacity: .15),
    extra,
  ].join();
  return right ? _mirrorAll(parts) : parts;
}

/// Mirrors every path, line, circle and ellipse in a block of SVG markup.
String _mirrorAll(String svg) => svg
    .replaceAllMapped(RegExp(r'd="([^"]*)"'), (m) => 'd="${mx(m[1]!)}"')
    .replaceAllMapped(
      RegExp(r'cx="(-?[\d.]+)"'),
      (m) => 'cx="${_n(1000 - double.parse(m[1]!))}"',
    )
    .replaceAllMapped(
      RegExp(r'points="([^"]*)"'),
      (m) => 'points="${mx(m[1]!)}"',
    );

/// One big cartoon sneaker (the left one).
String _shoeOne(String upper, String sole, String stripe) {
  const shoe =
      'M368,952 C362,924 388,904 420,902 L462,902 C478,912 482,934 480,950 Q424,964 368,952 Z';
  const soleD = 'M366,944 Q424,958 482,944 L482,954 Q424,970 368,958 Z';
  return [
    path(shoe, upper, extra: ol()),
    path(soleD, sole, extra: ol(5)),
    lines('M394,930 Q430,938 466,918', stripe, 7),
    lines('M436,908 L450,918 M444,904 L458,914', ink, 4, opacity: .7),
    path(
      'M376,930 Q382,914 400,910',
      'none',
      extra:
          'stroke="#fff" stroke-width="5" stroke-linecap="round" opacity=".7"',
    ),
  ].join();
}

/// Big cartoon sneakers, both together (no longer used by the characters: they have real legs).
String sneakers({
  String upper = '#ffffff',
  String sole = '#e53935',
  String stripe = '#e53935',
}) {
  final one = _shoeOne(upper, sole, stripe);
  return one + _mirrorAll(one);
}

/// The two legs of a character, each with its sneaker, as separate parts (`leg-left` and
/// `leg-right`) that swing from the hip, so a character can step, kick, hop and tuck its knees.
/// They are drawn behind the body, whose shorts cover the top of each leg.
List<String> legParts(
  String p,
  String fur, {
  String upper = '#ffffff',
  String sole = '#e53935',
  String stripe = '#e53935',
}) {
  const leg = 'M418,836 L464,836 L462,926 L420,926 Z';
  final left = [
    path(leg, fur, extra: ol(6)),
    ao(441, 878, 30, 14),
    ao(441, 924, 28, 8),
    _shoeOne(upper, sole, stripe),
  ].join();
  return [part(p, 'leg-left', left), part(p, 'leg-right', _mirrorAll(left))];
}

/// Common gradients: the eye white, the tee and the shorts.
String baseDefs({
  String tee1 = '#ffffff',
  String tee2 = '#d9dde3',
  String sh1 = '#3a4150',
  String sh2 = '#1f242e',
  required String iris,
}) =>
    rad('sclera', [(0.7, '#ffffff'), (1, '#dcd6cc')]) +
    iris +
    lin('tee', tee1, tee2) +
    lin('shorts', sh1, sh2);

String irisOf(String a, String b, String c) =>
    rad('iris', [(0, a), (0.55, b), (1, c)], cy: 0.35, r: 0.65);

/// Rings of sound (the cat's echo) as arcs on both sides of the head.
String echoRing(double r, double opacity, {double cy = 330}) {
  final c = cos(26 * pi / 180) * r, s = sin(26 * pi / 180) * r;
  return '<g><path d="M${_n(500 + c)},${_n(cy - s)} A$r,$r 0 0 1 ${_n(500 + c)},${_n(cy + s)} '
      'M${_n(500 - c)},${_n(cy + s)} A$r,$r 0 0 1 ${_n(500 - c)},${_n(cy - s)}" '
      'fill="none" stroke="#6f84ff" stroke-opacity="$opacity" stroke-width="15" stroke-linecap="round"/></g>';
}

/// Feather tips at the end of a wing (left side).
const featherHand =
    'M344,768 Q328,820 342,852 Q352,830 358,804 Q356,838 372,862 Q382,832 378,804 Q388,830 402,842 Q406,808 394,768 Q370,756 344,768 Z';

/// A tapering limb (tentacle, tail) along a cubic curve, from width [w0] down to [w1].
String taper(List<(double, double)> c, double w0, double w1, {int steps = 28}) {
  (double, double) at(double t) {
    final u = 1 - t;
    double f(int i) =>
        u * u * u * [c[0].$1, c[0].$2][i] +
        3 * u * u * t * [c[1].$1, c[1].$2][i] +
        3 * u * t * t * [c[2].$1, c[2].$2][i] +
        t * t * t * [c[3].$1, c[3].$2][i];
    return (f(0), f(1));
  }

  final left = <String>[], right = <String>[];
  for (var i = 0; i <= steps; i++) {
    final t = i / steps;
    final a = at(t), b = at(min(1, t + 0.01)), z = at(max(0, t - 0.01));
    var dx = b.$1 - z.$1, dy = b.$2 - z.$2;
    final len = sqrt(dx * dx + dy * dy);
    dx /= len;
    dy /= len;
    final w = (w0 + (w1 - w0) * t) / 2;
    left.add('${_n(a.$1 - dy * w)},${_n(a.$2 + dx * w)}');
    right.add('${_n(a.$1 + dy * w)},${_n(a.$2 - dx * w)}');
  }
  final tip = at(1);
  return 'M${left.join(' L')} Q${_n(tip.$1 + (tip.$1 - at(0.95).$1) * 3)},${_n(tip.$2 + (tip.$2 - at(0.95).$2) * 3)} ${right.reversed.join(' L')} Z';
}

/// Points along the same cubic curve (for suckers, stripes...).
List<(double, double)> along(List<(double, double)> c, List<double> ts) {
  double b(double t, double p0, double p1, double p2, double p3) {
    final u = 1 - t;
    return u * u * u * p0 +
        3 * u * u * t * p1 +
        3 * u * t * t * p2 +
        t * t * t * p3;
  }

  return [
    for (final t in ts)
      (
        b(t, c[0].$1, c[1].$1, c[2].$1, c[3].$1),
        b(t, c[0].$2, c[1].$2, c[2].$2, c[3].$2),
      ),
  ];
}

/// A ring of spikes (quills, feathers) around an ellipse, from angle [from] to [to] in degrees
/// (0 = right, 90 = down).
String spikes(
  double cx,
  double cy,
  double rx,
  double ry,
  double len,
  int count,
  double from,
  double to,
) {
  final pts = <String>['${_n(cx)},${_n(cy)}'];
  for (var i = 0; i <= count * 2; i++) {
    final a = (from + (to - from) * i / (count * 2)) * pi / 180;
    final out = i.isOdd ? len * (0.85 + 0.3 * ((i * 37) % 7) / 7) : 0;
    pts.add('${_n(cx + (rx + out) * cos(a))},${_n(cy + (ry + out) * sin(a))}');
  }
  return 'M${pts.join(' L')} Z';
}

String star(double x, double y, double r, String fill) {
  final pts = <String>[];
  for (var i = 0; i < 10; i++) {
    final a = -pi / 2 + i * pi / 5;
    final rr = i.isEven ? r : r * 0.45;
    pts.add('${_n(x + rr * cos(a))},${_n(y + rr * sin(a))}');
  }
  return '<polygon points="${pts.join(' ')}" fill="$fill" stroke="#c98a10" stroke-width="4" stroke-linejoin="round"/>';
}
