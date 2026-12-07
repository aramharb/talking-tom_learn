// The eight characters, drawn as baby animals on one shared skeleton: a head half as tall as the
// whole body, short chubby limbs, big sparkling eyes, rosy cheeks and a soft brown outline.
// ignore_for_file: prefer_interpolation_to_compose_strings
import 'dart:math';

import 'street_art.dart';

/// File name -> SVG.
Map<String, String> drawCast() => {
  'cat': cat(),
  'owl': owl(),
  'hedgehog': hedgehog(),
  'turtle': turtle(),
  'penguin': penguin(),
  'octopus': octopus(),
  'crow': crow(),
  'panda': panda(),
};

// ------------------------------------------------------------------ the shared baby skeleton
// Neck at (500, 590), eyes at (418, 404) and (582, 404), shoulders at (404, 628) and (596, 628),
// hips at (451, 850) and (549, 850), feet on the ground at y = 958. lib/toon.dart turns the parts
// about these points, so keep the two files in step.
//
// The soft brown outline (instead of [ink]) keeps these shapes free of the shared glossy shading.
const _line = '#4a2a18';

String _soft([double w = 9]) =>
    'stroke="$_line" stroke-width="$w" stroke-linejoin="round" stroke-linecap="round"';

const _headD =
    'M500,205 C650,205 744,288 744,406 C744,528 640,602 500,602 C360,602 256,528 256,406 C256,288 350,205 500,205 Z';

const _teeD =
    'M424,574 Q500,600 576,574 Q622,590 628,650 L634,808 Q500,842 366,808 L372,650 Q378,590 424,574 Z';

String _blush(double x, double y, [double r = 32, double o = .55]) =>
    '<circle cx="$x" cy="$y" r="$r" fill="#ff8f7a" opacity="$o"/><circle cx="${1000 - x}" cy="$y" r="$r" fill="#ff8f7a" opacity="$o"/>';

String _mirrored(String svg) => svg.replaceAllMapped(
  RegExp(r'd="([^"]*)"'),
  (m) => 'd="${mx(m[1]!)}"',
);

/// One big baby eye with the same parts as [eye]: the white, the pupil group and the lid.
String _babyEye(
  String p,
  String side,
  double cx,
  double cy,
  double r, {
  required String lid,
  String lash = _line,
}) {
  final clip = side == 'left' ? 'clipL' : 'clipR';
  final hidden = 2 * r + 12;
  String spark(double x, double y, double s) =>
      '<path d="M$x,${y - s} Q$x,$y ${x + s},$y Q$x,$y $x,${y + s} Q$x,$y ${x - s},$y Q$x,$y $x,${y - s} Z" fill="#fff"/>';
  return '<g id="$p-eye-$side">'
      '<circle cx="$cx" cy="$cy" r="${r + 2}" fill="#fffdf8" ${_soft(8)}/>'
      '<g clip-path="url(#$clip)">'
      '<g id="$p-pupil-$side">'
      '<circle cx="$cx" cy="${cy + 3}" r="${r * 0.84}" fill="url(#iris)"/>'
      '<circle cx="$cx" cy="${cy + 3}" r="${r * 0.5}" fill="#2a1206"/>'
      '<circle cx="${cx - r * 0.27}" cy="${cy - r * 0.27}" r="${r * 0.23}" fill="#fff"/>'
      '${spark(cx + r * 0.32, cy + r * 0.32, r * 0.24)}'
      '</g></g>'
      '<g id="$p-eyelid-$side"><g clip-path="url(#$clip)"><g class="lid" transform="translate(0,-$hidden)">'
      '<circle cx="$cx" cy="$cy" r="${r + 8}" fill="$lid"/>'
      '<path d="M${cx - r * 0.8},${cy + r * 0.35} Q$cx,${cy + r * 0.9} ${cx + r * 0.8},${cy + r * 0.35}" fill="none" stroke="$lash" stroke-width="9" stroke-linecap="round"/>'
      '</g></g></g>'
      '</g>';
}

/// The two short legs with their sneakers (`leg-left` and `leg-right`).
List<String> _babyLegs(
  String p,
  String fur, {
  String upper = '#fffaf0',
  String sole = '#f5a623',
}) {
  const leg = 'M424,846 L478,846 L476,922 L426,922 Z';
  const shoe =
      'M398,946 C394,914 418,900 446,900 C478,900 494,918 492,946 Q446,962 398,946 Z';
  final left = [
    path(leg, fur, extra: _soft(8)),
    path(shoe, upper, extra: _soft(8)),
    path('M398,944 Q446,960 492,944 L492,950 Q446,972 398,950 Z', sole, extra: _soft(6)),
    lines('M434,916 L458,926 M446,910 L468,920', _line, 5),
  ].join();
  return [part(p, 'leg-left', left), part(p, 'leg-right', _mirrored(left))];
}

/// Shorts and a round little tee, with [print] on its front.
String _babyBody({String print = ''}) => [
  path(
    'M376,806 L624,806 Q634,850 626,884 Q570,896 512,884 L500,850 L488,884 Q430,896 374,884 Q366,850 376,806 Z',
    'url(#shorts)',
    extra: _soft(),
  ),
  path(_teeD, 'url(#tee)', extra: _soft()),
  print,
  // the head casts a soft shadow on the tee
  ao(500, 600, 130, 30),
].join();

/// A chubby arm with a short sleeve. [paw] colours the hand and [cuff] trims the sleeve. Drawn for
/// the left side; [right] mirrors it.
String _babyArm({
  required String fur,
  String? paw,
  String? cuff,
  bool right = false,
}) {
  const arm =
      'M404,614 C368,622 332,676 322,742 C314,792 332,816 354,806 C362,826 386,822 392,800 C414,806 424,784 418,756 C412,712 424,668 436,636 Z';
  final parts = [
    path(arm, fur, extra: _soft()),
    if (paw != null)
      path(
        'M322,748 C316,792 332,816 354,806 C362,826 386,822 392,800 C414,806 424,784 418,752 Q370,734 322,748 Z',
        paw,
        extra: _soft(7),
      ),
    lines('M350,772 L346,798 M376,774 L378,800', _line, 5, opacity: .7),
    path(
      'M406,604 Q362,616 342,684 Q372,708 420,696 Q424,656 442,626 Z',
      'url(#tee)',
      extra: _soft(),
    ),
    if (cuff != null) lines('M346,676 Q376,698 420,686', cuff, 12),
  ].join();
  return right ? _mirrored(parts) : parts;
}

/// A fringe of soft round bumps along an ellipse, from angle [from] to [to] in degrees.
String _bumps(
  double cx,
  double cy,
  double rx,
  double ry,
  double len,
  int count,
  double from,
  double to,
) {
  String at(double deg, double extra) =>
      '${(cx + (rx + extra) * cos(deg * pi / 180)).toStringAsFixed(1)},${(cy + (ry + extra) * sin(deg * pi / 180)).toStringAsFixed(1)}';
  final step = (to - from) / count;
  return 'M$cx,$cy L${at(from, 0)} '
      '${[for (var i = 0; i < count; i++) 'Q${at(from + step * (i + 0.5), len)} ${at(from + step * (i + 1), 0)}'].join(' ')} Z';
}

// ================================================================== Ollie the owl (math)
// A baby owl: round ear tufts, a pale heart-shaped face, golden glasses, a tiny beak over a happy
// open mouth and a graduation cap. An abacus sits on the sweater and math symbols float around.
String owl() {
  const p = 'owl';
  const fur = 'url(#fur)';
  final defs =
      baseDefs(
        iris: irisOf('#ffd45e', '#f29a14', '#a8520a'),
        tee1: '#5566b8',
        tee2: '#37458f',
        sh1: '#7a5442',
        sh2: '#5c3b2d',
      ) +
      lin('fur', '#b5794a', '#9a6038');
  const tuft = 'M306,318 Q268,236 292,196 Q304,184 322,192 Q372,208 408,232 Z';
  String sym(String d) => '<g>${lines(d, '#42a5f5', 13)}</g>';
  final beads = [
    for (final (row, y, from, color) in [
      (1, 682, 464, '#ef5350'),
      (2, 701, 488, '#ffd54f'),
      (3, 720, 464, '#66bb6a'),
      (4, 739, 488, '#42a5f5'),
    ])
      '<g id="owl-abacus-row-$row">${lines('M450,$y L550,$y', '#6d4c41', 4)}<g class="beads">'
          '${[for (var i = 0; i < 4; i++) '<circle cx="${from + i * 16}" cy="$y" r="8" fill="$color" stroke="$_line" stroke-width="3"/>'].join()}</g></g>',
  ];
  return doc(
    p,
    defs,
    [
      part(
        p,
        'symbols',
        [
          sym('M150,166 L150,222 M122,194 L178,194'),
          sym('M834,176 L874,216 M874,176 L834,216'),
          sym('M118,440 L174,440'),
          '<g>${lines('M828,440 L884,440', '#42a5f5', 13)}<circle cx="856" cy="414" r="8" fill="#42a5f5"/><circle cx="856" cy="466" r="8" fill="#42a5f5"/></g>',
          sym('M772,82 L828,82 M772,108 L828,108'),
        ].join(),
      ),
      ..._babyLegs(p, fur),
      part(
        p,
        'tufts',
        path(tuft, fur, extra: _soft()) +
            path(mx(tuft), fur, extra: _soft()) +
            bothLines('M312,224 Q336,232 362,252', '#7a4a2a', 7, opacity: .7),
      ),
      part(p, 'body', _babyBody()),
      part(
        p,
        'abacus',
        path('M438,662 L562,662 L562,760 L438,760 Z', '#fff3d6', extra: _soft(7)) +
            path(
              'M438,662 L562,662 L562,671 L438,671 Z M438,751 L562,751 L562,760 L438,760 Z',
              '#a0693a',
            ) +
            beads.join(),
      ),
      part(
        p,
        'head',
        [
          path(_headD, fur, extra: _soft(10)),
          // the pale, heart-shaped face
          path(
            'M500,350 C524,312 566,298 610,306 C690,320 722,384 710,454 C694,546 600,586 500,586 C400,586 306,546 290,454 C278,384 310,320 390,306 C434,298 476,312 500,350 Z',
            '#f6dcb4',
          ),
          lines('M470,250 L484,266 L498,250 M504,250 L518,266 L532,250', '#7a4a2a', 7, opacity: .6),
        ].join(),
      ),
      _babyEye(p, 'left', 418, 404, 62, lid: '#c08a58'),
      _babyEye(p, 'right', 582, 404, 62, lid: '#c08a58'),
      part(
        p,
        'glasses',
        '<circle cx="418" cy="404" r="74" fill="none" stroke="$_line" stroke-width="19"/>'
            '<circle cx="582" cy="404" r="74" fill="none" stroke="$_line" stroke-width="19"/>'
            '${bothLines('M344,400 L270,388', _line, 19)}${lines('M492,396 Q500,384 508,396', _line, 19)}'
            '<circle cx="418" cy="404" r="74" fill="none" stroke="#f0a92e" stroke-width="11"/>'
            '<circle cx="582" cy="404" r="74" fill="none" stroke="#f0a92e" stroke-width="11"/>'
            '${bothLines('M344,400 L270,388', '#f0a92e', 11)}${lines('M492,396 Q500,384 508,396', '#f0a92e', 11)}',
      ),
      part(
        p,
        'beak',
        [
          // the happy open mouth with its tongue, then the little beak on top
          path('M468,488 Q500,566 532,488 Q500,502 468,488 Z', '#7b2d23', extra: _soft(6)),
          path('M482,522 Q500,506 518,522 Q500,544 482,522 Z', '#ff8a80'),
          path(
            'M472,478 Q500,456 528,478 Q516,500 500,510 Q484,500 472,478 Z',
            '#ff9f2e',
            extra: _soft(6),
          ),
        ].join(),
      ),
      part(p, 'cheeks', _blush(340, 500)),
      part(p, 'brows', bothLines('M388,300 Q416,284 446,298', '#6b3f22', 11)),
      // the graduation cap, with its tassel as its own part
      part(
        p,
        'cap',
        path(
              'M400,196 Q500,168 600,196 L596,244 Q500,220 404,244 Z',
              '#3b3f46',
              extra: _soft(),
            ) +
            path(
              'M500,96 L670,160 L500,214 L330,160 Z',
              '#33363c',
              extra: _soft(),
            ) +
            '<g id="owl-tassel">${lines('M500,154 L632,178 L642,244', '#f5b52e', 8)}'
                '${path('M630,240 L654,240 L664,290 L620,290 Z', '#f5b52e', extra: _soft(5))}</g>'
                '<circle cx="500" cy="154" r="11" fill="#f5b52e" stroke="$_line" stroke-width="5"/>',
      ),
      for (final side in ['left', 'right'])
        part(p, 'wing-$side', _babyArm(fur: fur, right: side == 'right')),
    ],
    eyeL: (418, 404),
    eyeR: (582, 404),
    eyeR0: 62,
  );
}

// ================================================================== Pip the hedgehog (spelling)
// A baby hedgehog: a cap of soft round quills, a cream face with a button nose, a pencil tucked
// behind one ear, a striped scarf and ABC on the tee.
String hedgehog() {
  const p = 'hog';
  const fur = 'url(#fur)';
  final defs =
      baseDefs(
        iris: irisOf('#a1745c', '#5d4037', '#2a140c'),
        tee1: '#ffe082',
        tee2: '#ffc233',
        sh1: '#546e7a',
        sh2: '#37474f',
      ) +
      lin('fur', '#dcb98e', '#c49a6e') +
      lin('quill', '#9a6b52', '#6d4535') +
      rad('face', [(0, '#fff8ea'), (1, '#f2d9b4')], cy: 0.45, r: 0.65);
  const face =
      'M500,268 C628,268 718,338 718,436 C718,538 624,602 500,602 C376,602 282,538 282,436 C282,338 372,268 500,268 Z';
  const scarf = 'M408,586 Q500,626 592,586 L600,630 Q500,672 400,630 Z';
  String letter(double x, String color, String d) =>
      path(
        'M${x - 22},682 L${x + 22},682 L${x + 22},726 L${x - 22},726 Z',
        color,
        extra: _soft(4),
      ) +
      lines(d, '#fff', 6);
  return doc(
    p,
    defs,
    [
      part(
        p,
        'quills-back',
        path(_bumps(500, 408, 262, 226, 62, 18, 140, 400), 'url(#quill)', extra: _soft(8)) +
            path(_bumps(500, 706, 168, 124, 44, 10, 140, 400), 'url(#quill)', extra: _soft(7)),
      ),
      ..._babyLegs(p, fur, sole: '#66bb6a'),
      part(
        p,
        'pencil',
        '<g transform="rotate(42 712 232)">'
            '${path('M692,158 L732,158 L732,290 L692,290 Z', '#ffca28', extra: _soft(6))}'
            '${path('M692,290 L732,290 L712,330 Z', '#f5deb3', extra: _soft(6))}${path('M705,316 L719,316 L712,330 Z', '#37474f')}'
            '${path('M692,136 L732,136 L732,160 L692,160 Z', '#f48fb1', extra: _soft(6))}</g>',
      ),
      part(
        p,
        'ears',
        '<circle cx="306" cy="292" r="50" fill="$fur" ${_soft()}/><circle cx="694" cy="292" r="50" fill="$fur" ${_soft()}/>'
            '<circle cx="310" cy="296" r="24" fill="#f2a7a7"/><circle cx="690" cy="296" r="24" fill="#f2a7a7"/>',
      ),
      part(
        p,
        'body',
        _babyBody(
          print:
              letter(452, '#ef5350', 'M440,718 L452,688 L464,718 M445,708 L459,708') +
              letter(
                500,
                '#66bb6a',
                'M492,690 L492,718 M492,690 Q510,690 508,702 Q506,704 492,704 M492,704 Q512,704 510,712 Q510,718 492,718',
              ) +
              letter(548, '#42a5f5', 'M558,692 Q540,682 538,704 Q540,724 558,716'),
        ),
      ),
      for (final side in ['left', 'right'])
        part(p, 'arm-$side', _babyArm(fur: fur, paw: '#c9a891', right: side == 'right')),
      part(
        p,
        'scarf',
        path(scarf, '#ef5350', extra: _soft(7)) +
            lines('M432,610 Q500,636 568,610', '#fff', 8, opacity: .85) +
            '<g id="hog-scarf-tail">${path('M544,628 L590,618 L608,706 L564,716 Z', '#ef5350', extra: _soft(7))}'
                '${lines('M554,654 L596,646 M560,682 L602,674', '#fff', 8, opacity: .85)}</g>',
      ),
      part(
        p,
        'quills-front',
        path(_bumps(500, 396, 236, 196, 44, 11, 176, 364), 'url(#quill)', extra: _soft(8)),
      ),
      part(
        p,
        'head',
        path(face, 'url(#face)', extra: _soft(10)) +
            bothLines('M388,328 Q414,314 442,324', '#8a6440', 9),
      ),
      _babyEye(p, 'left', 418, 404, 54, lid: '#e8c9a0'),
      _babyEye(p, 'right', 582, 404, 54, lid: '#e8c9a0'),
      part(
        p,
        'snout',
        '<ellipse cx="500" cy="466" rx="30" ry="22" fill="#4a2a1c" ${_soft(5)}/>'
            '<ellipse cx="490" cy="458" rx="9" ry="6" fill="#fff" opacity=".8"/>',
      ),
      part(
        p,
        'mouth',
        path('M470,505 Q500,556 530,505 Q500,518 470,505 Z', '#7b2d23', extra: _soft(6)) +
            '<ellipse cx="500" cy="526" rx="14" ry="7" fill="#ff8a80"/>',
      ),
      part(p, 'cheeks', _blush(344, 482)),
    ],
    eyeL: (418, 404),
    eyeR: (582, 404),
    eyeR0: 54,
  );
}

// ================================================================== Tilly the turtle (culture)
// A baby turtle: a round green head, a domed shell, a safari hat and backpack straps. A rolled map
// is in her left hand and a spinning globe in her right.
String turtle() {
  const p = 'turtle';
  const fur = 'url(#fur)';
  final defs =
      baseDefs(
        iris: irisOf('#c98a4e', '#8a521f', '#3f2008'),
        tee1: '#ecdcaa',
        tee2: '#d3ba76',
        sh1: '#7d7a5a',
        sh2: '#5c5a40',
      ) +
      lin('fur', '#b5e07c', '#8cc152') +
      lin('shell', '#a98a50', '#7a6230') +
      rad('ocean', [(0, '#81d4fa'), (1, '#0288d1')], cy: 0.35, r: 0.7);
  const strap = 'M414,590 L446,596 L450,816 L418,812 Z';
  final continents = [
    for (final dx in [0, 136])
      [
        'M${632 + dx},712 Q${650 + dx},700 ${664 + dx},716 Q${670 + dx},736 ${652 + dx},744 Q${636 + dx},742 ${632 + dx},712 Z',
        'M${680 + dx},740 Q${700 + dx},728 ${716 + dx},748 Q${712 + dx},772 ${694 + dx},770 Q${680 + dx},760 ${680 + dx},740 Z',
        'M${700 + dx},700 Q${716 + dx},694 ${726 + dx},708 Q${718 + dx},720 ${704 + dx},716 Z',
        'M${746 + dx},726 Q${760 + dx},716 ${768 + dx},732 Q${762 + dx},748 ${748 + dx},744 Z',
      ].map((d) => path(d, '#66bb6a', extra: _soft(3))).join(),
  ].join();
  return doc(
    p,
    defs,
    [
      part(
        p,
        'shell',
        '<ellipse cx="500" cy="718" rx="204" ry="172" fill="url(#shell)" ${_soft(10)}/>',
      ),
      part(
        p,
        'motifs',
        lines(
          'M320,670 Q354,720 330,780 M680,670 Q646,720 670,780 M306,726 L350,728 M694,726 L650,728 M364,832 Q390,806 392,780 M636,832 Q610,806 608,780',
          '#e6c66a',
          8,
        ),
      ),
      ..._babyLegs(p, fur, upper: '#a1887f', sole: '#6d4c41'),
      part(p, 'body', _babyBody()),
      part(
        p,
        'straps',
        path(strap, '#8d6e63', extra: _soft(6)) +
            path(mx(strap), '#8d6e63', extra: _soft(6)) +
            both('M416,700 L450,702 L449,724 L417,722 Z', '#ffca28', extra: _soft(4)),
      ),
      part(
        p,
        'head',
        [
          path(_headD, fur, extra: _soft(10)),
          // the pale chin and a few round spots
          path('M330,500 Q500,566 670,500 Q640,590 500,590 Q360,590 330,500 Z', '#eef4b8'),
          '<circle cx="318" cy="352" r="18" fill="#7cb342" opacity=".6"/><circle cx="682" cy="352" r="18" fill="#7cb342" opacity=".6"/>'
              '<circle cx="300" cy="402" r="10" fill="#7cb342" opacity=".6"/><circle cx="700" cy="402" r="10" fill="#7cb342" opacity=".6"/>',
          bothLines('M388,322 Q414,308 444,320', '#4e7a22', 9),
        ].join(),
      ),
      _babyEye(p, 'left', 418, 404, 58, lid: '#8cc152'),
      _babyEye(p, 'right', 582, 404, 58, lid: '#8cc152'),
      part(
        p,
        'mouth',
        path('M464,496 Q500,562 536,496 Q500,512 464,496 Z', '#7b2d23', extra: _soft(6)) +
            '<ellipse cx="500" cy="524" rx="16" ry="8" fill="#ff8a80"/>' +
            '<circle cx="486" cy="466" r="5" fill="#4e7a22"/><circle cx="514" cy="466" r="5" fill="#4e7a22"/>',
      ),
      part(p, 'cheeks', _blush(340, 494)),
      part(
        p,
        'hat',
        '<ellipse cx="500" cy="262" rx="214" ry="36" fill="#d4b97a" ${_soft()}/>'
            '${path('M364,262 Q368,138 500,134 Q632,138 636,262 Q500,284 364,262 Z', '#e6d098', extra: _soft())}'
            '<g id="turtle-hatband">${path('M367,230 Q500,210 633,230 L636,260 Q500,242 364,260 Z', '#8d6e63')}</g>'
            '${lines('M418,170 Q452,150 500,150', '#fff', 9, opacity: .55)}',
      ),
      // a rolled map in the left hand
      part(
        p,
        'scroll',
        '<g transform="translate(-22 30) rotate(-18 362 794)">'
            '${path('M308,778 L416,778 L416,812 L308,812 Z', '#f3e0b5', extra: _soft(6))}'
            '<ellipse cx="308" cy="795" rx="10" ry="18" fill="#d7b87a" ${_soft(5)}/>'
            '<ellipse cx="416" cy="795" rx="10" ry="18" fill="#d7b87a" ${_soft(5)}/>'
            '${lines('M326,790 Q346,802 368,788 Q386,780 400,794', '#c62828', 4, opacity: .7)}</g>',
      ),
      part(p, 'arm-left', _babyArm(fur: fur)),
      part(
        p,
        'arm-right',
        _babyArm(fur: fur, right: true) +
            '<g id="turtle-globe"><circle cx="660" cy="762" r="44" fill="url(#ocean)" ${_soft(7)}/></g>' +
            '<g id="turtle-continents"><g transform="translate(-12,26)">$continents</g></g>',
      ),
    ],
    eyeL: (418, 404),
    eyeR: (582, 404),
    eyeR0: 58,
  );
}

// ================================================================== Finn the penguin (science)
// A baby penguin: a round dark head with a pale face and golden patches, a tiny beak, lab goggles
// pushed up, a lab coat with a bow tie and a bubbling flask in his flipper.
String penguin() {
  const p = 'penguin';
  const fur = 'url(#fur)';
  final defs =
      baseDefs(
        iris: irisOf('#8d6e63', '#4e342e', '#1c100a'),
        tee1: '#ffffff',
        tee2: '#e4ebf1',
        sh1: '#546e7a',
        sh2: '#37474f',
      ) +
      lin('fur', '#52626e', '#33404a');
  const patch =
      'M262,420 C258,500 300,558 366,584 C330,530 318,490 322,444 C306,426 282,416 262,420 Z';
  final flask =
      '<g id="penguin-flask">'
      '${path('M646,720 L666,720 L666,752 L698,818 Q698,830 686,830 L626,830 Q614,830 614,818 L646,752 Z', '#e0f7fa', extra: _soft(6))}'
      '${path('M633,786 L679,786 L692,814 Q692,822 684,822 L628,822 Q620,822 620,814 Z', '#76ff03')}'
      '${lines('M638,798 L652,798', '#fff', 5, opacity: .8)}</g>';
  const bubbles =
      '<g id="penguin-bubbles">'
      '<circle cx="656" cy="704" r="9" fill="#b2ff59" stroke="#33691e" stroke-width="3"/>'
      '<circle cx="668" cy="684" r="7" fill="#b2ff59" stroke="#33691e" stroke-width="3"/>'
      '<circle cx="652" cy="668" r="8" fill="#b2ff59" stroke="#33691e" stroke-width="3"/></g>';
  return doc(
    p,
    defs,
    [
      ..._babyLegs(p, '#ff9f2e', upper: '#ffffff', sole: '#29b6f6'),
      part(
        p,
        'body',
        _babyBody(
          // the lab coat: lapels, a pocket with a pen and a name badge
          print:
              path('M428,578 L476,668 L500,628 L524,668 L572,578 Q500,600 428,578 Z', '#fff8e1', extra: _soft(5)) +
              path('M540,706 L596,706 L596,754 L540,754 Z', '#eceff1', extra: _soft(5)) +
              lines('M558,688 L560,728', '#1e88e5', 8) +
              path('M406,712 L458,712 L458,740 L406,740 Z', '#29b6f6', extra: _soft(4)) +
              lines('M500,690 L500,800', _line, 4, opacity: .35),
        ),
      ),
      part(
        p,
        'head',
        [
          path(_headD, fur, extra: _soft(10)),
          path(
            'M500,356 C524,318 566,300 610,308 C690,322 722,384 710,454 C694,546 600,586 500,586 C400,586 306,546 290,454 C278,384 310,322 390,308 C434,300 476,318 500,356 Z',
            '#fffdf6',
          ),
          path(patch, '#ffc933') + path(mx(patch), '#ffc933'),
        ].join(),
      ),
      part(
        p,
        'goggles',
        path('M286,270 Q500,214 714,270 L708,296 Q500,246 292,296 Z', '#546e7a', extra: _soft(6)) +
            '<circle cx="438" cy="258" r="46" fill="#80deea" stroke="#ff9800" stroke-width="14"/>'
                '<circle cx="562" cy="258" r="46" fill="#80deea" stroke="#ff9800" stroke-width="14"/>'
                '${lines('M418,244 L436,230 M542,244 L560,230', '#fff', 9, opacity: .85)}',
      ),
      _babyEye(p, 'left', 418, 404, 58, lid: '#d9e2e8'),
      _babyEye(p, 'right', 582, 404, 58, lid: '#d9e2e8'),
      part(p, 'brows', bothLines('M390,328 Q416,316 444,326', '#52626e', 9)),
      part(
        p,
        'beak',
        path('M468,488 Q500,566 532,488 Q500,502 468,488 Z', '#e8662a', extra: _soft(6)) +
            '<ellipse cx="500" cy="524" rx="15" ry="8" fill="#ff8a80"/>' +
            path('M464,478 Q500,448 536,478 Q522,504 500,512 Q478,504 464,478 Z', '#ff9f2e', extra: _soft(6)),
      ),
      part(p, 'cheeks', _blush(346, 496)),
      part(
        p,
        'bowtie',
        path('M500,618 L450,596 L450,642 Z', '#ef5350', extra: _soft(6)) +
            path('M500,618 L550,596 L550,642 Z', '#ef5350', extra: _soft(6)) +
            '<circle cx="500" cy="618" r="13" fill="#d32f2f" ${_soft(5)}/>',
      ),
      part(p, 'flipper-left', _babyArm(fur: fur)),
      part(p, 'flipper-right', _babyArm(fur: fur, right: true) + flask + bubbles),
    ],
    eyeL: (418, 404),
    eyeR: (582, 404),
    eyeR0: 58,
  );
}

// ================================================================== Inky the octopus (painting)
// A baby octopus: a big round head, short chubby tentacles and a beret. One arm holds the palette,
// another the brush, four curl on the ground.
String octopus() {
  const p = 'octopus';
  final defs =
      baseDefs(iris: irisOf('#ffe27a', '#f2a814', '#8a5a00')) +
      lin('skin', '#ff9a76', '#f2663c');
  const mantle =
      'M500,186 C660,186 756,290 752,420 C748,540 650,620 500,620 C350,620 252,540 248,420 C244,290 340,186 500,186 Z';
  String tentacle(String name, List<(double, double)> c, {String hold = ''}) {
    final suckers = along(c, [0.34, 0.5, 0.66, 0.82]);
    return part(
      p,
      name,
      path(taper(c, 78, 30), 'url(#skin)', extra: _soft()) +
          suckers.indexed
              .map(
                (e) =>
                    '<circle cx="${e.$2.$1.toStringAsFixed(1)}" cy="${e.$2.$2.toStringAsFixed(1)}" r="${11 - e.$1 * 2}" fill="#ffe0d6"/>',
              )
              .join() +
          hold,
    );
  }

  return doc(
    p,
    defs,
    [
      tentacle('tentacle-3', [(472, 660), (458, 760), (410, 880), (456, 930)]),
      tentacle('tentacle-4', [(528, 660), (542, 760), (590, 880), (544, 930)]),
      tentacle('tentacle-2', [(430, 650), (370, 740), (300, 880), (372, 926)]),
      tentacle('tentacle-5', [(570, 650), (630, 740), (700, 880), (628, 926)]),
      tentacle(
        'tentacle-1',
        [(404, 640), (330, 668), (264, 640), (236, 566)],
        hold:
            '<g id="octopus-palette"><g transform="translate(12,84)">${path('M150,430 Q200,380 270,410 Q300,430 282,462 Q262,470 268,492 Q260,520 210,514 Q140,500 150,430 Z', '#f3d9a4', extra: _soft(7))}'
            '<circle cx="190" cy="440" r="13" fill="#ef5350"/><circle cx="226" cy="426" r="12" fill="#fdd835"/>'
            '<circle cx="176" cy="476" r="12" fill="#42a5f5"/><circle cx="214" cy="490" r="11" fill="#66bb6a"/>'
            '<circle cx="256" cy="440" r="10" fill="#ab47bc"/></g></g>',
      ),
      tentacle(
        'tentacle-6',
        [(596, 640), (672, 668), (740, 636), (764, 552)],
        hold:
            '<g id="octopus-brush"><g transform="translate(6,96)">${lines('M752,500 L806,318', '#8d5a2b', 14)}${path('M798,330 L816,334 L822,310 L804,306 Z', '#b0bec5', extra: _soft(4))}'
            '${path('M804,306 L822,310 Q830,270 818,256 Q800,272 804,306 Z', '#ef5350', extra: _soft(4))}</g></g>',
      ),
      part(
        p,
        'base',
        '<ellipse cx="500" cy="636" rx="146" ry="62" fill="url(#skin)" ${_soft()}/>'
            '${path('M386,610 Q500,664 614,610 L620,644 Q500,700 380,644 Z', '#42b8f5', extra: _soft(7))}'
            '${path('M500,664 L470,712 L500,704 L530,712 Z', '#42b8f5', extra: _soft(6))}',
      ),
      part(
        p,
        'head',
        [
          path(mantle, 'url(#skin)', extra: _soft(10)),
          for (final (x, y, r) in [(370, 280, 18), (630, 276, 14), (672, 340, 20), (322, 356, 12)])
            '<circle cx="$x" cy="$y" r="$r" fill="#ffd0c0" opacity=".7"/>',
        ].join(),
      ),
      _babyEye(p, 'left', 418, 420, 60, lid: '#f4764c'),
      _babyEye(p, 'right', 582, 420, 60, lid: '#f4764c'),
      part(p, 'brows', bothLines('M388,338 Q416,324 446,336', '#a8391a', 10)),
      part(
        p,
        'mouth',
        path('M464,506 Q500,572 536,506 Q500,522 464,506 Z', '#7b2d23', extra: _soft(6)) +
            '<ellipse cx="500" cy="534" rx="16" ry="8" fill="#ff8a80"/>',
      ),
      part(p, 'cheeks', _blush(338, 506)),
      part(
        p,
        'beret',
        path('M338,228 Q350,142 500,134 Q650,138 664,228 Q590,258 500,252 Q410,258 338,228 Z', '#e53935', extra: _soft()) +
            lines('M500,134 L508,106', _line, 12) +
            lines('M386,186 Q438,160 500,160', '#fff', 9, opacity: .35),
      ),
    ],
    eyeL: (418, 420),
    eyeR: (582, 420),
    eyeR0: 60,
  );
}

// ================================================================== Rex the crow (memory)
// A baby crow: round feather tufts, a little grey beak, sunglasses pushed up, a purple scarf, a
// playing card hanging from one wing and a thought bubble.
String crow() {
  const p = 'crow';
  const fur = 'url(#fur)';
  final defs =
      baseDefs(
        iris: irisOf('#8d725a', '#4a3424', '#180e08'),
        tee1: '#9575cd',
        tee2: '#6a47b8',
        sh1: '#546e7a',
        sh2: '#37474f',
      ) +
      lin('fur', '#5a6391', '#363d62');
  return doc(
    p,
    defs,
    [
      part(
        p,
        'tail',
        path('M430,800 L570,800 Q610,890 574,910 Q550,926 524,906 Q500,934 476,906 Q450,926 426,910 Q390,890 430,800 Z', '#363d62', extra: _soft()),
      ),
      ..._babyLegs(p, '#4a4f6b', upper: '#546e7a', sole: '#ffd54f'),
      part(
        p,
        'body',
        _babyBody(
          // a playing card with a question mark
          print:
              '<g transform="rotate(-8 500 712)">${path('M466,666 L534,666 L534,764 L466,764 Z', '#ffffff', extra: _soft(6))}'
              '${lines('M486,702 Q486,686 500,686 Q516,686 516,702 Q516,714 502,720 L500,732', '#ef5350', 8)}'
              '<circle cx="500" cy="748" r="6" fill="#ef5350"/></g>',
        ),
      ),
      for (final side in ['left', 'right'])
        part(p, 'wing-$side', _babyArm(fur: fur, right: side == 'right')),
      // the face-down memory card hanging from the left wing
      part(
        p,
        'card-left',
        path('M336,798 L400,798 L400,886 L336,886 Z', '#3f51b5', extra: _soft(6)) +
            star(368, 842, 16, '#ffd54f'),
      ),
      part(
        p,
        'head-tufts',
        path(
          'M420,230 Q380,160 428,150 Q452,156 462,196 Q462,110 506,108 Q548,114 538,196 Q552,152 580,150 Q626,162 580,230 Z',
          fur,
          extra: _soft(),
        ),
      ),
      part(
        p,
        'head',
        [
          path(_headD, fur, extra: _soft(10)),
          // sunglasses pushed up on the forehead
          '<ellipse cx="438" cy="262" rx="52" ry="34" fill="#2b2f45" ${_soft(8)}/>',
          '<ellipse cx="562" cy="262" rx="52" ry="34" fill="#2b2f45" ${_soft(8)}/>',
          lines('M488,258 Q500,246 512,258', _line, 9),
          lines('M414,252 L436,240 M538,252 L560,240', '#bbdefb', 8),
        ].join(),
      ),
      _babyEye(p, 'left', 418, 404, 58, lid: '#4a527c'),
      _babyEye(p, 'right', 582, 404, 58, lid: '#4a527c'),
      part(p, 'brows', bothLines('M388,326 Q416,316 446,332', '#1d2038', 11)),
      part(
        p,
        'beak',
        path('M468,492 Q500,560 532,492 Q500,508 468,492 Z', '#7b2d23', extra: _soft(6)) +
            '<ellipse cx="500" cy="522" rx="14" ry="8" fill="#ff8a80"/>' +
            path('M456,478 Q500,440 544,478 Q526,508 500,520 Q474,508 456,478 Z', '#9a9ca8', extra: _soft(6)),
      ),
      part(p, 'cheeks', _blush(346, 494, 30, .45)),
      part(
        p,
        'scarf',
        path('M408,586 Q500,626 592,586 L600,628 Q500,670 400,628 Z', '#b39ddb', extra: _soft(7)) +
            lines('M430,606 L434,638 M468,618 L470,650 M532,618 L530,650 M570,606 L566,638', '#fff', 8, opacity: .75),
      ),
      part(
        p,
        'thought',
        '<circle cx="172" cy="162" r="66" fill="#fff" ${_soft(7)}/><circle cx="238" cy="252" r="18" fill="#fff" ${_soft(6)}/>'
            '<circle cx="266" cy="296" r="10" fill="#fff" ${_soft(5)}/>'
            '${lines('M148,142 Q148,114 174,114 Q200,114 200,138 Q200,156 178,164 L176,180', '#7e57c2', 13)}'
            '<circle cx="176" cy="206" r="10" fill="#7e57c2"/>',
      ),
    ],
    eyeL: (418, 404),
    eyeR: (582, 404),
    eyeR0: 58,
  );
}

// ================================================================== Bao the panda (football)
// A baby panda in a light-blue and white hooped jersey, black shorts and boots. Teal eyes in black
// patches, a fluffy white head with a little tuft, and a football that is always at his feet.
String panda() {
  const p = 'panda';
  const fur = 'url(#fur)';
  final defs =
      baseDefs(
        iris: irisOf('#a8f4ff', '#2fc4d6', '#066b78'),
        tee1: '#ffffff',
        tee2: '#e6edf4',
        sh1: '#3c4048',
        sh2: '#24262c',
      ) +
      lin('fur', '#52545c', '#2c2e34') +
      lin('furW', '#ffffff', '#eef1f4') +
      '<clipPath id="jclip"><path d="$_teeD"/></clipPath>';

  String pent(double cx, double cy, double r, double rot) {
    final pts = [
      for (var i = 0; i < 5; i++)
        '${(cx + r * cos(rot + i * 2 * pi / 5)).toStringAsFixed(1)},${(cy + r * sin(rot + i * 2 * pi / 5)).toStringAsFixed(1)}',
    ];
    return '<polygon points="${pts.join(' ')}" fill="#2c2e34" stroke="$_line" stroke-width="3" stroke-linejoin="round"/>';
  }

  // the football
  const bx = 678.0, by = 904.0, br = 56.0;
  final ball =
      ao(bx, 962, 56, 10) +
      '<circle cx="$bx" cy="$by" r="$br" fill="#ffffff" ${_soft(8)}/>' +
      pent(bx, by, 20, -pi / 2) +
      [
        for (var i = 0; i < 5; i++)
          pent(
            bx + 40 * cos(-pi / 2 + (i + 0.5) * 2 * pi / 5),
            by + 40 * sin(-pi / 2 + (i + 0.5) * 2 * pi / 5),
            11,
            -pi / 2 + (i + 0.5) * 2 * pi / 5 + pi,
          ),
      ].join();

  // plain hoops: no crest, and not any team's kit
  final jersey =
      '<g clip-path="url(#jclip)">'
          '<rect x="360" y="640" width="280" height="42" fill="#78c8f5"/>'
          '<rect x="360" y="724" width="280" height="42" fill="#78c8f5"/>'
          '</g>' +
      '<path d="$_teeD" fill="none" ${_soft()}/>';

  return doc(
    p,
    defs,
    [
      ..._babyLegs(p, fur, upper: '#3c4048', sole: '#78c8f5'),
      part(p, 'ball', ball),
      part(p, 'body', _babyBody(print: jersey)),
      part(
        p,
        'ears',
        '<circle cx="312" cy="256" r="78" fill="$fur" ${_soft(10)}/><circle cx="688" cy="256" r="78" fill="$fur" ${_soft(10)}/>'
            '<circle cx="320" cy="264" r="32" fill="#6a6c75"/><circle cx="680" cy="264" r="32" fill="#6a6c75"/>',
      ),
      part(
        p,
        'head',
        [
          // a little tuft of fur on top
          path('M466,226 Q440,176 470,154 Q490,168 498,190 Q508,150 536,146 Q550,180 536,226 Z', 'url(#furW)', extra: _soft(8)),
          path(_headD, 'url(#furW)', extra: _soft(10)),
          '<ellipse cx="404" cy="412" rx="88" ry="104" transform="rotate(28 404 412)" fill="#35373e"/>',
          '<ellipse cx="596" cy="412" rx="88" ry="104" transform="rotate(-28 596 412)" fill="#35373e"/>',
        ].join(),
      ),
      _babyEye(p, 'left', 418, 404, 56, lid: '#35373e', lash: '#b8bac2'),
      _babyEye(p, 'right', 582, 404, 56, lid: '#35373e', lash: '#b8bac2'),
      part(
        p,
        'nose',
        path('M470,468 Q500,452 530,468 Q522,492 500,500 Q478,492 470,468 Z', '#2c2e34', extra: _soft(5)) +
            '<ellipse cx="488" cy="469" rx="10" ry="5" fill="#fff" opacity=".7"/>',
      ),
      part(
        p,
        'mouth',
        path('M468,514 Q500,574 532,514 Q500,528 468,514 Z', '#7b2d23', extra: _soft(6)) +
            '<ellipse cx="500" cy="539" rx="15" ry="8" fill="#ff8a98"/>',
      ),
      part(p, 'cheeks', _blush(334, 508)),
      part(p, 'arm-left', _babyArm(fur: fur, cuff: '#78c8f5')),
      part(p, 'arm-right', _babyArm(fur: fur, cuff: '#78c8f5', right: true)),
    ],
    eyeL: (418, 404),
    eyeR: (582, 404),
    eyeR0: 56,
  );
}

// ================================================================== Coco the cat (echo & stories)
// A baby orange tabby: the forehead "M", a white muzzle and paws and big round green eyes.
String cat() {
  const p = 'cat';
  const fur = 'url(#fur)';
  final defs =
      baseDefs(
        iris: irisOf('#e8f58a', '#8fc42a', '#356312'),
        tee1: '#ffffff',
        tee2: '#e4e8ee',
      ) +
      lin('fur', '#ffb35c', '#f08c32') +
      lin('gold', '#ffe08a', '#e0a52b', x2: '1');

  const earL = 'M284,364 C262,272 262,196 288,168 Q300,156 318,164 C372,186 424,222 450,248 Z';
  const earInL = 'M310,318 C298,264 296,220 308,200 C342,216 374,238 398,262 Z';
  const tail =
      'M600,826 C668,838 734,812 756,756 C776,704 764,660 732,642 C708,632 692,654 708,674 '
      'C728,700 724,736 700,758 C674,780 638,780 598,772 Z';

  return doc(
    p,
    defs,
    [
      part(
        p,
        'echo',
        [
          echoRing(285, .85, cy: 404),
          echoRing(330, .6, cy: 404),
          echoRing(372, .38, cy: 404),
        ].join(),
      ),
      part(
        p,
        'stars',
        [
          star(880, 120, 28, '#ffc94d'),
          star(848, 224, 18, '#ffe08a'),
          star(104, 126, 22, '#ffc94d'),
          star(140, 250, 15, '#ffe08a'),
        ].join(),
      ),
      part(
        p,
        'tail',
        path(tail, fur, extra: _soft()) +
            lines('M668,800 L660,774 M718,770 L698,752 M744,714 L718,710', '#d9701f', 12),
      ),
      ..._babyLegs(p, fur, sole: '#ef5350'),
      part(
        p,
        'body',
        _babyBody(
          // a speech bubble with a music note: Coco repeats what you say
          print:
              path(
                'M446,678 Q446,654 472,654 L528,654 Q554,654 554,678 L554,724 Q554,748 528,748 L494,748 L470,770 L476,748 Q446,748 446,724 Z',
                '#ff7043',
                extra: _soft(6),
              ) +
              lines('M488,722 L488,682 L522,674 L522,714', '#fff', 7) +
              '<circle cx="480" cy="724" r="10" fill="#fff"/><circle cx="514" cy="716" r="10" fill="#fff"/>',
        ),
      ),
      part(
        p,
        'collar',
        path('M420,590 Q500,630 580,590 L584,618 Q500,660 416,618 Z', '#ef5350', extra: _soft(6)) +
            '<circle cx="500" cy="646" r="19" fill="url(#gold)" ${_soft(5)}/>',
      ),
      part(
        p,
        'ears',
        path(earL, fur, extra: _soft(10)) +
            path(mx(earL), fur, extra: _soft(10)) +
            both(earInL, '#ffadb5'),
      ),
      part(
        p,
        'head',
        [
          path(_headD, fur, extra: _soft(10)),
          lines('M462,230 Q472,258 466,292 M500,220 L500,288 M538,230 Q528,258 534,292', '#d9701f', 14),
          bothLines('M262,386 Q292,390 316,404 M264,428 Q290,428 312,438', '#d9701f', 12),
          // the white muzzle
          path('M500,446 C560,446 626,478 624,528 C616,574 560,590 500,590 C440,590 384,574 376,528 C374,478 440,446 500,446 Z', '#fffaf0'),
        ].join(),
      ),
      _babyEye(p, 'left', 418, 404, 60, lid: '#f59c42'),
      _babyEye(p, 'right', 582, 404, 60, lid: '#f59c42'),
      part(
        p,
        'nose',
        path('M478,470 Q500,458 522,470 Q516,488 500,494 Q484,488 478,470 Z', '#ff8fa3', extra: _soft(5)) +
            '<ellipse cx="492" cy="470" rx="7" ry="4" fill="#fff" opacity=".8"/>',
      ),
      part(
        p,
        'mouth',
        path('M470,504 Q500,566 530,504 Q500,520 470,504 Z', '#7b2d23', extra: _soft(6)) +
            '<ellipse cx="500" cy="531" rx="14" ry="8" fill="#ff8a80"/>',
      ),
      part(p, 'whiskers', bothLines('M356,494 L262,482 M356,516 L266,530', _line, 5, opacity: .55)),
      part(p, 'cheeks', _blush(336, 486, 28, .5)),
      // the storybook, held in the left paw
      part(
        p,
        'book',
        '<g transform="translate(-34 14) rotate(-12 360 790)">'
            '${path('M316,748 L400,748 L400,842 L316,842 Z', '#3f51b5', extra: _soft(7))}'
            '${path('M390,752 L408,756 L408,846 L390,842 Z', '#fff6e0', extra: _soft(5))}'
            '${star(354, 786, 17, '#ffe27a')}'
            '${lines('M334,820 L376,820', '#ffe27a', 5)}'
            '</g>',
      ),
      part(p, 'arm-left', _babyArm(fur: fur, paw: '#fffaf0')),
      part(p, 'arm-right', _babyArm(fur: fur, paw: '#fffaf0', right: true)),
    ],
    eyeL: (418, 404),
    eyeR: (582, 404),
    eyeR0: 60,
  );
}
