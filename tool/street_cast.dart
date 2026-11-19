// The seven characters, drawn with the shared skeleton in street_art.dart.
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

String _blush(double x, double y, [double r = 20, double o = .35]) =>
    '<circle cx="$x" cy="$y" r="$r" fill="#ff8f7a" opacity="$o"/><circle cx="${1000 - x}" cy="$y" r="$r" fill="#ff8f7a" opacity="$o"/>';

// ================================================================== Ollie the owl (math)
// A great horned owl: ear tufts, a pale facial disc, amber eyes behind round glasses, a hooked
// beak and a graduation cap. An abacus is clipped to the sweater and math symbols float around.
String owl() {
  const p = 'owl';
  const fur = 'url(#fur)';
  final defs =
      baseDefs(
        iris: irisOf('#fff59d', '#ffb300', '#d84315'),
        tee1: '#5c6bc0',
        tee2: '#283593',
        sh1: '#6d4c41',
        sh2: '#3e2723',
      ) +
      lin('fur', '#a87645', '#6b4220') +
      rad('disc', [(0, '#fbeedd'), (1, '#d9b98c')], cy: 0.5, r: 0.6);
  const head =
      'M500,172 C600,172 672,234 676,322 C680,410 612,480 500,484 C388,480 320,410 324,322 C328,234 400,172 500,172 Z';
  const tuft = 'M382,236 L326,112 Q366,128 384,150 L396,118 Q418,160 430,214 Z';
  String sym(String d) => '<g>${lines(d, '#1e88e5', 11)}</g>';
  final beads = [
    for (final (row, y, from, color) in [
      (1, 618, 462, '#e53935'),
      (2, 641, 490, '#fdd835'),
      (3, 664, 462, '#43a047'),
      (4, 687, 490, '#1e88e5'),
    ])
      '<g id="owl-abacus-row-$row">${lines('M446,$y L554,$y', '#5d4037', 4)}<g class="beads">'
          '${[for (var i = 0; i < 4; i++) '<circle cx="${from + i * 16}" cy="$y" r="8" fill="$color" stroke="$ink" stroke-width="3"/>'].join()}</g></g>',
  ];
  return doc(
    p,
    defs,
    [
      part(
        p,
        'symbols',
        [
          sym('M170,170 L170,226 M142,198 L198,198'),
          sym('M810,180 L854,224 M854,180 L810,224'),
          sym('M128,420 L184,420'),
          '<g>${lines('M816,430 L872,430', '#1e88e5', 11)}<circle cx="844" cy="406" r="7" fill="#1e88e5"/><circle cx="844" cy="454" r="7" fill="#1e88e5"/></g>',
          sym('M770,96 L826,96 M770,120 L826,120'),
        ].join(),
      ),
      ...legParts(p, fur, sole: '#3949ab', stripe: '#ffb300'),
      part(
        p,
        'tufts',
        path(tuft, fur, extra: ol()) +
            path(mx(tuft), fur, extra: ol()) +
            bothLines(
              'M360,170 L392,214 M380,150 L404,200',
              '#3e2415',
              5,
              opacity: .7,
            ),
      ),
      part(
        p,
        'body',
        torso(
          fur: fur,
          print: lines(
            'M424,548 L476,640 M576,548 L524,640',
            '#fff',
            6,
            opacity: .5,
          ),
        ),
      ),
      part(
        p,
        'abacus',
        path('M436,596 L564,596 L564,708 L436,708 Z', '#fff8e1', extra: ol(6)) +
            path(
              'M436,596 L564,596 L564,606 L436,606 Z M436,698 L564,698 L564,708 L436,708 Z',
              '#8d5a2b',
            ) +
            beads.join(),
      ),
      for (final side in ['left', 'right'])
        part(
          p,
          'wing-$side',
          arm(
            fur: fur,
            right: side == 'right',
            hand:
                path(featherHand, '#5a3519', extra: ol(6)) +
                lines(
                  'M358,806 L356,836 M378,806 L376,842',
                  '#2d1a0c',
                  4,
                  opacity: .7,
                ),
          ),
        ),
      part(
        p,
        'head',
        [
          path(head, fur, extra: ol()),
          // feather chevrons on the crown and the chest-coloured chin
          for (final (x, y) in [
            (470, 200),
            (500, 192),
            (530, 200),
            (446, 222),
            (486, 216),
            (524, 216),
            (560, 222),
          ])
            lines(
              'M${x - 10},$y L$x,${y + 9} L${x + 10},$y',
              '#3e2415',
              4,
              opacity: .55,
            ),
          '<circle cx="446" cy="330" r="78" fill="#5d3a1a"/><circle cx="554" cy="330" r="78" fill="#5d3a1a"/>',
          '<circle cx="446" cy="330" r="72" fill="url(#disc)"/><circle cx="554" cy="330" r="72" fill="url(#disc)"/>',
          bothLines(
            'M386,300 L404,306 M380,330 L400,332 M386,362 L404,356',
            '#b08a5c',
            4,
          ),
          path(
            'M430,420 Q500,470 570,420 Q560,476 500,482 Q440,476 430,420 Z',
            '#e9d2ad',
          ),
        ].join(),
      ),
      eye(p, 'left', 446, 330, 42, iris: '', lid: '#8d5a2b'),
      eye(p, 'right', 554, 330, 42, iris: '', lid: '#8d5a2b'),
      part(
        p,
        'glasses',
        '<circle cx="446" cy="330" r="54" fill="#bbdefb" fill-opacity=".12" stroke="#3e2723" stroke-width="8"/>'
            '<circle cx="554" cy="330" r="54" fill="#bbdefb" fill-opacity=".12" stroke="#3e2723" stroke-width="8"/>'
            '${lines('M492,322 Q500,312 508,322', '#3e2723', 8)}${bothLines('M396,312 L330,300', '#3e2723', 7)}'
            '${bothLines('M420,300 L438,292', '#fff', 5, opacity: .8)}',
      ),
      part(
        p,
        'beak',
        path(
              'M482,372 Q500,358 518,372 Q518,404 500,426 Q482,404 482,372 Z',
              '#57524c',
              extra: ol(5),
            ) +
            lines('M492,374 Q496,368 504,368', '#fff', 4, opacity: .6),
      ),
      part(p, 'cheeks', _blush(398, 404, 18, .3)),
      part(p, 'brows', bothLines('M388,262 Q438,236 486,268', '#3e2415', 11)),
      // the graduation cap, with its tassel as its own part
      part(
        p,
        'cap',
        path(
              'M416,206 Q500,180 584,206 L580,236 Q500,214 420,236 Z',
              '#263238',
              extra: ol(6),
            ) +
            path(
              'M500,116 L652,158 L500,200 L348,158 Z',
              '#212121',
              extra: ol(6),
            ) +
            lines('M380,160 L500,192 L620,160', '#fff', 3, opacity: .15) +
            '<g id="owl-tassel">${lines('M500,158 L604,176 L610,234', '#ffb300', 6)}'
                '${path('M600,232 L620,232 L626,268 L594,268 Z', '#ffb300', extra: ol(4))}</g>'
                '<circle cx="500" cy="158" r="9" fill="#ffb300" stroke="$ink" stroke-width="4"/>',
      ),
    ],
    eyeL: (446, 330),
    eyeR: (554, 330),
    eyeR0: 42,
  );
}

// ================================================================== Pip the hedgehog (spelling)
// Banded quills (dark at the root, cream at the tip), a pale pointed face, a shiny black nose,
// beady eyes, a pencil tucked behind one ear and a striped scarf.
String hedgehog() {
  const p = 'hog';
  const fur = 'url(#fur)';
  final defs =
      baseDefs(
        iris: irisOf('#8d6e63', '#4e342e', '#140c08'),
        tee1: '#ffe082',
        tee2: '#ffb300',
        sh1: '#455a64',
        sh2: '#263238',
      ) +
      lin('fur', '#dcb98e', '#a8784e') +
      rad(
        'quill',
        [
          (0.42, '#3e2723'),
          (0.72, '#795548'),
          (0.9, '#d7c2a0'),
          (1, '#f6ecdc'),
        ],
        cx: 500,
        cy: 380,
        r: 300,
        user: true,
      ) +
      rad('face', [(0, '#fff6e6'), (1, '#e3c49c')], cy: 0.45, r: 0.65);
  const face =
      'M500,232 C582,232 642,284 646,352 C650,414 596,480 500,514 C404,480 350,414 354,352 C358,284 418,232 500,232 Z';
  const fringe =
      'M376,306 L362,252 L402,272 L404,218 L438,256 L458,200 L480,248 L500,194 L520,248 L542,200 L562,256 L596,218 L598,272 L638,252 L624,306 Q500,262 376,306 Z';
  const scarf = 'M418,500 Q500,536 582,500 L592,546 Q500,588 408,546 Z';
  String letter(double x, String color, String d) =>
      path(
        'M${x - 22},612 L${x + 22},612 L${x + 22},656 L${x - 22},656 Z',
        color,
        extra: ol(4),
      ) +
      lines(d, '#fff', 6);
  return doc(
    p,
    defs,
    [
      part(
        p,
        'quills-back',
        path(
              spikes(500, 370, 178, 160, 104, 24, 140, 400),
              'url(#quill)',
              extra: ol(5),
            ) +
            path(
              spikes(500, 560, 160, 90, 64, 12, 170, 370),
              'url(#quill)',
              extra: ol(5),
            ),
      ),
      ...legParts(p, fur, sole: '#43a047', stripe: '#43a047'),
      part(
        p,
        'pencil',
        '<g transform="rotate(40 650 230)">'
            '${path('M630,160 L670,160 L670,300 L630,300 Z', '#ffca28', extra: ol(5))}'
            '${path('M630,300 L670,300 L650,340 Z', '#f5deb3', extra: ol(5))}${path('M643,326 L657,326 L650,340 Z', '#37474f')}'
            '${path('M630,140 L670,140 L670,162 L630,162 Z', '#f48fb1', extra: ol(5))}${lines('M650,170 L650,296', '#f9a825', 4)}</g>',
      ),
      part(
        p,
        'ears',
        both(
              'M352,262 Q350,222 384,220 Q414,224 410,262 Z',
              fur,
              extra: ol(6),
            ) +
            both('M366,254 Q366,234 384,234 Q398,238 398,256 Z', '#e8a3a3'),
      ),
      part(
        p,
        'body',
        torso(
          fur: fur,
          print:
              letter(
                452,
                '#e53935',
                'M440,648 L452,618 L464,648 M445,638 L459,638',
              ) +
              letter(
                500,
                '#43a047',
                'M492,620 L492,648 M492,620 Q510,620 508,632 Q506,634 492,634 M492,634 Q512,634 510,642 Q510,648 492,648',
              ) +
              letter(
                548,
                '#1e88e5',
                'M558,622 Q540,612 538,634 Q540,654 558,646',
              ),
        ),
      ),
      for (final side in ['left', 'right'])
        part(
          p,
          'arm-$side',
          arm(fur: fur, paw: '#a1887f', right: side == 'right'),
        ),
      part(
        p,
        'scarf',
        path(scarf, '#e53935', extra: ol(6)) +
            lines('M440,522 Q500,548 560,522', '#fff', 7, opacity: .85) +
            '<g id="hog-scarf-tail">${path('M552,536 L594,530 L614,642 L574,650 Z', '#e53935', extra: ol(6))}'
                '${lines('M562,580 L602,574 M568,612 L608,606', '#fff', 7, opacity: .85)}'
                '${lines('M578,652 L576,668 M590,650 L590,666 M602,648 L604,664', '#e53935', 5)}</g>',
      ),
      part(p, 'quills-front', path(fringe, 'url(#quill)', extra: ol(5))),
      part(
        p,
        'head',
        path(face, 'url(#face)', extra: ol()) +
            path(
              'M360,380 C380,450 430,494 500,514 C570,494 620,450 640,380 C630,470 570,520 500,528 C430,520 370,470 360,380 Z',
              '#000',
              extra: 'opacity=".08"',
            ) +
            brow(456, 352, 30, '#8a6440') +
            brow(544, 352, 30, '#8a6440'),
      ),
      eye(p, 'left', 456, 352, 30, iris: '', lid: '#d2a979'),
      eye(p, 'right', 544, 352, 30, iris: '', lid: '#d2a979'),
      part(
        p,
        'snout',
        path(
              'M466,404 Q500,390 534,404 Q532,446 500,474 Q468,446 466,404 Z',
              '#f3dfc3',
            ) +
            '<ellipse cx="500" cy="466" rx="20" ry="14" fill="#1c1c1c" stroke="$ink" stroke-width="4"/>'
                '<ellipse cx="493" cy="461" rx="7" ry="4" fill="#fff" opacity=".8"/>',
      ),
      part(
        p,
        'mouth',
        path(
              'M482,486 Q500,498 518,486 Q514,508 500,510 Q486,508 482,486 Z',
              '#5a1f1f',
              extra: ol(4),
            ) +
            '<ellipse cx="500" cy="503" rx="8" ry="4" fill="#e57373"/>',
      ),
      part(p, 'cheeks', _blush(418, 420, 18)),
    ],
    eyeL: (456, 352),
    eyeR: (544, 352),
    eyeR0: 30,
  );
}

// ================================================================== Tilly the turtle (culture)
// A green sea turtle: scaly head, beak-like mouth, a domed olive shell with pale scute lines,
// a safari hat and backpack straps. A map is in her left hand and a spinning globe in her right.
String turtle() {
  const p = 'turtle';
  const fur = 'url(#fur)';
  final defs =
      baseDefs(
        iris: irisOf('#ffe0b2', '#a1662f', '#4e2a0e'),
        tee1: '#e6d4a0',
        tee2: '#b89d5c',
        sh1: '#6d6a4e',
        sh2: '#45432f',
      ) +
      lin('fur', '#a5d46a', '#5b8f2c') +
      rad(
        'shell',
        [(0, '#9a7a45'), (0.7, '#6d5a2b'), (1, '#4a3b1a')],
        cx: 500,
        cy: 560,
        r: 300,
        user: true,
      ) +
      rad('ocean', [(0, '#81d4fa'), (1, '#0277bd')], cy: 0.35, r: 0.7);
  const head =
      'M500,184 C584,184 640,238 644,312 C648,386 612,448 562,474 C542,484 522,488 500,488 C478,488 458,484 438,474 C388,448 352,386 356,312 C360,238 416,184 500,184 Z';
  const strap = 'M418,556 L446,552 L456,772 L430,774 Z';
  final continents = [
    for (final dx in [0, 136])
      [
        path(
          'M${632 + dx},712 Q${650 + dx},700 ${664 + dx},716 Q${670 + dx},736 ${652 + dx},744 Q${636 + dx},742 ${632 + dx},712 Z',
          '#66bb6a',
          extra: ol(3),
        ),
        path(
          'M${680 + dx},740 Q${700 + dx},728 ${716 + dx},748 Q${712 + dx},772 ${694 + dx},770 Q${680 + dx},760 ${680 + dx},740 Z',
          '#66bb6a',
          extra: ol(3),
        ),
        path(
          'M${700 + dx},700 Q${716 + dx},694 ${726 + dx},708 Q${718 + dx},720 ${704 + dx},716 Z',
          '#66bb6a',
          extra: ol(3),
        ),
        path(
          'M${746 + dx},726 Q${760 + dx},716 ${768 + dx},732 Q${762 + dx},748 ${748 + dx},744 Z',
          '#66bb6a',
          extra: ol(3),
        ),
      ].join(),
  ].join();
  return doc(
    p,
    defs,
    [
      part(
        p,
        'shell',
        '<ellipse cx="500" cy="640" rx="196" ry="236" fill="url(#shell)" ${ol()}/>',
      ),
      part(
        p,
        'motifs',
        [
          lines(
            'M500,404 L500,876 M320,560 Q500,600 680,560 M330,720 Q500,760 670,720',
            '#e6c66a',
            6,
            opacity: .8,
          ),
          lines(
            'M370,450 Q420,520 410,600 M630,450 Q580,520 590,600 M360,800 Q420,760 430,700 M640,800 Q580,760 570,700',
            '#e6c66a',
            5,
            opacity: .7,
          ),
        ].join(),
      ),
      ...legParts(p, fur, upper: '#8d6e63', sole: '#3e2723', stripe: '#ffb300'),
      part(
        p,
        'body',
        torso(
          fur: fur,
          print:
              both(
                'M404,600 L456,600 L456,640 L404,640 Z',
                '#c9b27a',
                extra: ol(4),
              ) +
              bothLines('M404,612 L456,612', ink, 3, opacity: .4),
        ),
      ),
      part(
        p,
        'straps',
        path(strap, '#795548', extra: ol(5)) +
            path(mx(strap), '#795548', extra: ol(5)) +
            both(
              'M422,680 L452,680 L452,700 L422,700 Z',
              '#ffca28',
              extra: ol(3),
            ),
      ),
      // a rolled map in the left hand
      part(
        p,
        'scroll',
        '<g transform="rotate(-18 366 806)">'
            '${path('M312,790 L420,790 L420,822 L312,822 Z', '#f3e0b5', extra: ol(5))}'
            '<ellipse cx="312" cy="806" rx="9" ry="17" fill="#d7b87a" stroke="$ink" stroke-width="4"/>'
            '<ellipse cx="420" cy="806" rx="9" ry="17" fill="#d7b87a" stroke="$ink" stroke-width="4"/>'
            '${lines('M330,800 Q350,812 372,798 Q390,790 404,804', '#c62828', 3, opacity: .7)}</g>',
      ),
      part(p, 'arm-left', arm(fur: fur, sleeve: 'url(#tee)', paw: '#8bc34a')),
      part(
        p,
        'arm-right',
        arm(fur: fur, sleeve: 'url(#tee)', paw: '#8bc34a', right: true) +
            '<g id="turtle-globe"><circle cx="672" cy="736" r="44" fill="url(#ocean)" ${ol(6)}/></g>' +
            '<g id="turtle-continents">$continents</g>',
      ),
      part(
        p,
        'head',
        [
          path(head, fur, extra: ol()),
          // big scales on the crown, like a real sea turtle
          path(
            'M440,206 L480,198 L500,226 L476,254 L438,246 Z M520,226 L560,206 L578,240 L552,262 L500,226 Z',
            '#c5e1a5',
            extra: 'stroke="#33691e" stroke-width="4" stroke-linejoin="round" opacity=".9"',
          ),
          path(
            'M380,266 L420,260 L430,292 L396,308 Z M620,266 L580,260 L570,292 L604,308 Z',
            '#c5e1a5',
            extra: 'stroke="#33691e" stroke-width="4" stroke-linejoin="round" opacity=".8"',
          ),
          path(
            'M418,436 Q500,490 582,436 Q566,484 500,492 Q434,484 418,436 Z',
            '#f0e6b0',
          ),
          brow(448, 340, 36, '#33691e'),
          brow(552, 340, 36, '#33691e'),
        ].join(),
      ),
      eye(p, 'left', 448, 340, 36, iris: '', lid: '#7cb342'),
      eye(p, 'right', 552, 340, 36, iris: '', lid: '#7cb342'),
      part(
        p,
        'mouth',
        path(
              'M452,428 Q500,456 548,428 Q540,462 500,466 Q460,462 452,428 Z',
              '#4e2323',
              extra: ol(4),
            ) +
            '<ellipse cx="500" cy="456" rx="12" ry="5" fill="#e57373"/>' +
            '<circle cx="488" cy="404" r="3" fill="#33691e"/><circle cx="512" cy="404" r="3" fill="#33691e"/>',
      ),
      part(p, 'cheeks', _blush(408, 410, 18, .3)),
      part(
        p,
        'hat',
        '<ellipse cx="500" cy="210" rx="156" ry="28" fill="#c9ae6f" ${ol(6)}/>'
            '${path('M408,210 Q414,146 500,140 Q586,146 592,210 Q500,224 408,210 Z', '#dcc68f', extra: ol(6))}'
            '<g id="turtle-hatband">${path('M410,190 Q500,176 590,190 L592,206 Q500,194 408,206 Z', '#6d4c41')}</g>'
            '${lines('M440,160 Q470,150 500,150', '#fff', 5, opacity: .5)}',
      ),
    ],
    eyeL: (448, 340),
    eyeR: (552, 340),
    eyeR0: 36,
  );
}

// ================================================================== Finn the penguin (science)
// An emperor penguin: glossy black head with golden ear patches, a long dark beak with an orange
// stripe, a lab coat with a bow tie, lab goggles pushed up, and a bubbling flask in his flipper.
String penguin() {
  const p = 'penguin';
  const fur = 'url(#fur)';
  final defs =
      baseDefs(
        iris: irisOf('#a1887f', '#5d4037', '#21140d'),
        tee1: '#ffffff',
        tee2: '#e1e8ee',
        sh1: '#455a64',
        sh2: '#263238',
      ) +
      lin('fur', '#3e4b55', '#11171c') +
      lin('gold', '#ffb300', '#fff59d');
  const head =
      'M500,182 C590,182 650,242 652,322 C654,410 590,478 500,482 C410,478 346,410 348,322 C350,242 410,182 500,182 Z';
  const patch =
      'M354,356 C350,404 378,452 424,476 C404,436 396,404 400,372 C390,360 370,352 354,356 Z';
  final flask =
      '<g id="penguin-flask">'
      '${path('M660,690 L678,690 L678,726 L708,790 Q708,800 698,800 L640,800 Q630,800 630,790 L660,726 Z', '#e0f7fa', extra: '${ol(5)} fill-opacity=".85"')}'
      '${path('M646,758 L692,758 L704,786 Q704,794 696,794 L642,794 Q634,794 634,786 Z', '#76ff03')}'
      '${lines('M650,770 L664,770', '#fff', 4, opacity: .8)}</g>';
  const bubbles =
      '<g id="penguin-bubbles">'
      '<circle cx="668" cy="676" r="8" fill="#b2ff59" stroke="#33691e" stroke-width="3"/>'
      '<circle cx="680" cy="658" r="6" fill="#b2ff59" stroke="#33691e" stroke-width="3"/>'
      '<circle cx="664" cy="644" r="7" fill="#b2ff59" stroke="#33691e" stroke-width="3"/></g>';
  const flipperHand = 'M342,772 Q336,834 368,856 Q394,826 394,772 Z';
  return doc(
    p,
    defs,
    [
      ...legParts(p, fur, sole: '#ff9800', stripe: '#29b6f6'),
      part(
        p,
        'body',
        torso(
          fur: fur,
          // the lab coat: lapels, a pocket with a pen and a name badge
          print:
              path(
                'M424,542 L474,646 L500,600 L526,646 L576,542 Q500,566 424,542 Z',
                '#fff8e1',
                extra: ol(4),
              ) +
              bothLines('M424,542 L474,646 L500,600', ink, 5, opacity: .5) +
              path(
                'M536,680 L590,680 L590,724 L536,724 Z',
                '#eceff1',
                extra: ol(4),
              ) +
              lines('M552,666 L554,700', '#1e88e5', 6) +
              path(
                'M414,690 L462,690 L462,714 L414,714 Z',
                '#29b6f6',
                extra: ol(3),
              ) +
              lines('M500,660 L500,760', ink, 4, opacity: .4),
        ),
      ),
      part(
        p,
        'flipper-left',
        arm(
          fur: fur,
          hand: path(flipperHand, '#11171c', extra: ol(6)),
        ),
      ),
      part(
        p,
        'flipper-right',
        arm(
              fur: fur,
              hand: path(flipperHand, '#11171c', extra: ol(6)),
              right: true,
            ) +
            flask +
            bubbles,
      ),
      part(
        p,
        'head',
        [
          path(head, fur, extra: ol()),
          path(patch, 'url(#gold)') + path(mx(patch), 'url(#gold)'),
          // a soft sheen on the glossy feathers
          path(
            'M420,214 Q470,196 520,200 Q470,212 434,240 Z',
            '#fff',
            extra: 'opacity=".18"',
          ),
          path(
            'M408,420 Q500,500 592,420 Q570,470 500,482 Q430,470 408,420 Z',
            '#fff',
            extra: 'opacity=".07"',
          ),
        ].join(),
      ),
      part(
        p,
        'goggles',
        path(
              'M350,262 Q500,226 650,262 L650,284 Q500,250 350,284 Z',
              '#455a64',
              extra: ol(5),
            ) +
            '<circle cx="452" cy="250" r="34" fill="#80deea" fill-opacity=".9" stroke="#ff9800" stroke-width="9"/>'
                '<circle cx="548" cy="250" r="34" fill="#80deea" fill-opacity=".9" stroke="#ff9800" stroke-width="9"/>'
                '${lines('M436,238 L448,228 M532,238 L544,228', '#fff', 6, opacity: .8)}',
      ),
      eye(p, 'left', 452, 334, 34, iris: '', lid: '#2b343b'),
      eye(p, 'right', 548, 334, 34, iris: '', lid: '#2b343b'),
      part(p, 'brows', bothLines('M412,294 Q450,282 484,300', '#78909c', 6)),
      part(
        p,
        'beak',
        path(
              'M468,378 Q500,360 532,378 L510,460 Q500,472 490,460 Z',
              '#2a2a2a',
              extra: ol(5),
            ) +
            path(
              'M480,406 L520,406 L507,450 L493,450 Z',
              '#ff8a65',
              extra: ol(3),
            ) +
            lines('M488,384 Q496,378 506,378', '#fff', 3, opacity: .5),
      ),
      part(p, 'cheeks', _blush(402, 404, 16, .22)),
      part(
        p,
        'bowtie',
        path('M500,538 L458,520 L458,556 Z', '#e53935', extra: ol(5)) +
            path('M500,538 L542,520 L542,556 Z', '#e53935', extra: ol(5)) +
            '<circle cx="500" cy="538" r="10" fill="#c62828" stroke="$ink" stroke-width="4"/>',
      ),
    ],
    eyeL: (452, 334),
    eyeR: (548, 334),
    eyeR0: 34,
  );
}

// ================================================================== Inky the octopus (painting)
// A common octopus: mottled red-orange skin, pale suckers under the arms, golden eyes and a beret.
// One arm holds the palette, another the brush, four curl on the ground.
String octopus() {
  const p = 'octopus';
  final defs =
      baseDefs(iris: irisOf('#fff9c4', '#fbc02d', '#8d6e00')) +
      lin('skin', '#ff8a65', '#c43e1a') +
      rad(
        'mantle',
        [(0, '#ffab91'), (0.6, '#f4511e'), (1, '#b23312')],
        cx: 0.45,
        cy: 0.3,
        r: 0.8,
      );
  const mantle =
      'M500,118 C640,118 702,230 692,360 C684,452 640,524 600,566 L400,566 C360,524 316,452 308,360 C298,230 360,118 500,118 Z';
  String tentacle(String name, List<(double, double)> c, {String hold = ''}) {
    final suckers = along(c, [0.3, 0.42, 0.54, 0.66, 0.78, 0.88]);
    return part(
      p,
      name,
      path(taper(c, 62, 16), 'url(#skin)', extra: ol()) +
          suckers.indexed
              .map(
                (e) =>
                    '<circle cx="${e.$2.$1.toStringAsFixed(1)}" cy="${e.$2.$2.toStringAsFixed(1)}" r="${(9 - e.$1).clamp(4, 9)}" fill="#ffe0d6" stroke="#c43e1a" stroke-width="3"/>',
              )
              .join() +
          hold,
    );
  }

  return doc(
    p,
    defs,
    [
      tentacle('tentacle-3', [(472, 640), (450, 760), (420, 880), (468, 950)]),
      tentacle('tentacle-4', [(528, 640), (550, 760), (580, 880), (532, 950)]),
      tentacle('tentacle-2', [(430, 630), (360, 740), (300, 900), (386, 948)]),
      tentacle('tentacle-5', [(570, 630), (640, 740), (700, 900), (614, 948)]),
      tentacle(
        'tentacle-1',
        [(404, 610), (330, 610), (262, 570), (232, 474)],
        hold:
            '<g id="octopus-palette">${path('M150,430 Q200,380 270,410 Q300,430 282,462 Q262,470 268,492 Q260,520 210,514 Q140,500 150,430 Z', '#f3d9a4', extra: ol(6))}'
            '<circle cx="190" cy="440" r="13" fill="#e53935"/><circle cx="226" cy="426" r="12" fill="#fdd835"/>'
            '<circle cx="176" cy="476" r="12" fill="#1e88e5"/><circle cx="214" cy="490" r="11" fill="#43a047"/>'
            '<circle cx="256" cy="440" r="10" fill="#ab47bc"/></g>',
      ),
      tentacle(
        'tentacle-6',
        [(596, 610), (676, 600), (742, 540), (760, 452)],
        hold:
            '<g id="octopus-brush">${lines('M752,500 L806,318', '#8d5a2b', 12)}${path('M798,330 L816,334 L822,310 L804,306 Z', '#b0bec5', extra: ol(4))}'
            '${path('M804,306 L822,310 Q830,270 818,256 Q800,272 804,306 Z', '#e53935', extra: ol(4))}</g>',
      ),
      part(
        p,
        'base',
        '<ellipse cx="500" cy="604" rx="150" ry="66" fill="url(#skin)" ${ol()}/>'
            '${path('M380,560 Q500,606 620,560 L626,592 Q500,640 374,592 Z', '#29b6f6', extra: ol(6))}'
            '${path('M496,600 L470,660 L500,650 L530,662 L506,600 Z', '#29b6f6', extra: ol(5))}'
            '${lines('M400,578 Q500,616 600,578', '#fff', 5, opacity: .6)}',
      ),
      part(
        p,
        'head',
        [
          path(mantle, 'url(#mantle)', extra: ol()),
          // mottled spots, like real octopus skin
          for (final (x, y, r) in [
            (420, 200, 16),
            (560, 180, 12),
            (610, 260, 18),
            (380, 290, 12),
            (470, 260, 10),
            (640, 380, 12),
            (350, 400, 14),
            (540, 300, 9),
          ])
            '<circle cx="$x" cy="$y" r="$r" fill="#8e2a10" opacity=".35"/>',
          for (final (x, y, r) in [
            (450, 170, 8),
            (590, 220, 6),
            (400, 240, 6),
            (650, 320, 7),
          ])
            '<circle cx="$x" cy="$y" r="$r" fill="#ffe0d6" opacity=".6"/>',
          path(
            'M410,150 Q450,128 500,130 Q450,150 424,190 Z',
            '#fff',
            extra: 'opacity=".3"',
          ),
          brow(430, 452, 44, '#8e2a10'),
          brow(570, 452, 44, '#8e2a10'),
        ].join(),
      ),
      eye(p, 'left', 430, 452, 44, iris: '', lid: '#e65a30'),
      eye(p, 'right', 570, 452, 44, iris: '', lid: '#e65a30'),
      part(p, 'brows', bothLines('M380,388 Q426,370 472,388', '#7a2410', 9)),
      part(
        p,
        'mouth',
        path(
              'M474,520 Q500,532 526,520 Q522,546 500,548 Q478,546 474,520 Z',
              '#5a1f1f',
              extra: ol(4),
            ) +
            '<ellipse cx="500" cy="540" rx="10" ry="5" fill="#ff8a80"/>',
      ),
      part(p, 'cheeks', _blush(390, 520, 22, .4)),
      part(
        p,
        'beret',
        path(
              'M362,160 Q372,94 500,86 Q644,90 654,160 Q600,182 500,178 Q404,182 362,160 Z',
              '#c62828',
              extra: ol(6),
            ) +
            lines('M500,86 L506,64', ink, 8) +
            lines('M400,120 Q450,100 500,100', '#fff', 5, opacity: .3),
      ),
    ],
    eyeL: (430, 452),
    eyeR: (570, 452),
    eyeR0: 44,
  );
}

// ================================================================== Rex the crow (memory)
// A glossy blue-black crow with a heavy beak and dark clever eyes, sunglasses pushed up on his
// head, a purple scarf, a playing card hanging from one wing and a thought bubble.
String crow() {
  const p = 'crow';
  const fur = 'url(#fur)';
  final defs =
      baseDefs(
        iris: irisOf('#7a6450', '#3e2c20', '#100a06'),
        tee1: '#7e57c2',
        tee2: '#3f1f8f',
        sh1: '#37474f',
        sh2: '#1c262b',
      ) +
      lin('fur', '#3d4466', '#0d0f17');
  const head =
      'M500,172 C590,172 650,232 652,314 C654,402 598,472 500,480 C402,472 346,402 348,314 C350,232 410,172 500,172 Z';
  return doc(
    p,
    defs,
    [
      part(
        p,
        'tail',
        path(
              'M440,770 L560,770 L604,912 L500,934 L396,912 Z',
              '#1a1d2b',
              extra: ol(6),
            ) +
            lines(
              'M470,800 L446,916 M500,800 L500,928 M530,800 L554,916',
              '#5c6bc0',
              3,
              opacity: .5,
            ),
      ),
      ...legParts(p, fur, upper: '#263238', sole: '#ffffff', stripe: '#ffd600'),
      part(
        p,
        'body',
        torso(
          fur: fur,
          // a playing card with a question mark
          print:
              '<g transform="rotate(-8 500 640)">${path('M470,598 L530,598 L530,684 L470,684 Z', '#ffffff', extra: ol(5))}'
              '${lines('M488,626 Q488,612 500,612 Q514,612 514,626 Q514,636 502,642 L500,656', '#e53935', 6)}'
              '<circle cx="500" cy="670" r="4" fill="#e53935"/></g>',
        ),
      ),
      for (final side in ['left', 'right'])
        part(
          p,
          'wing-$side',
          arm(
            fur: fur,
            right: side == 'right',
            hand:
                path(featherHand, '#161925', extra: ol(6)) +
                lines(
                  'M358,806 L356,836 M378,806 L376,842',
                  '#5c6bc0',
                  3,
                  opacity: .6,
                ),
          ),
        ),
      // the face-down memory card hanging from the left wing
      part(
        p,
        'card-left',
        path('M334,846 L398,846 L398,934 L334,934 Z', '#3949ab', extra: ol(5)) +
            path(
              'M344,856 L388,856 L388,924 L344,924 Z',
              'none',
              extra: 'stroke="#ffd600" stroke-width="3"',
            ) +
            star(366, 890, 12, '#ffd600'),
      ),
      part(
        p,
        'head-tufts',
        path(
          'M414,206 L414,132 L452,184 L470,108 L496,178 L524,106 L540,180 L578,128 L588,206 Z',
          fur,
          extra: ol(6),
        ),
      ),
      part(
        p,
        'head',
        [
          path(head, fur, extra: ol()),
          path(
            'M410,220 Q470,190 540,196 Q470,212 428,250 Z',
            '#7986cb',
            extra: 'opacity=".35"',
          ),
          // sunglasses pushed up on the forehead
          '<ellipse cx="452" cy="236" rx="42" ry="26" fill="#111" stroke="$ink" stroke-width="5"/>',
          '<ellipse cx="548" cy="236" rx="42" ry="26" fill="#111" stroke="$ink" stroke-width="5"/>',
          lines('M494,232 Q500,226 506,232', '#111', 6),
          lines(
            'M428,226 L446,218 M524,226 L542,218',
            '#90caf9',
            5,
            opacity: .9,
          ),
        ].join(),
      ),
      eye(p, 'left', 450, 322, 36, iris: '', lid: '#2b3048'),
      eye(p, 'right', 550, 322, 36, iris: '', lid: '#2b3048'),
      part(p, 'brows', bothLines('M404,282 L486,296', '#05060a', 11)),
      part(
        p,
        'beak',
        path(
              'M452,358 Q500,332 548,358 Q546,404 500,456 Q454,404 452,358 Z',
              '#3b3b40',
              extra: ol(5),
            ) +
            lines('M466,384 Q500,400 534,384', ink, 4) +
            lines('M476,360 Q490,352 504,352', '#fff', 4, opacity: .4) +
            lines(
              'M470,366 L462,352 M480,360 L476,346 M530,366 L538,352 M520,360 L524,346',
              '#05060a',
              3,
            ),
      ),
      part(p, 'cheeks', _blush(404, 396, 16, .18)),
      part(
        p,
        'scarf',
        path(
              'M418,496 Q500,528 582,496 L590,538 Q500,574 410,538 Z',
              '#9575cd',
              extra: ol(6),
            ) +
            lines(
              'M432,512 L436,548 M468,522 L470,556 M532,522 L530,556 M568,512 L564,548',
              '#fff',
              6,
              opacity: .7,
            ),
      ),
      part(
        p,
        'thought',
        '<circle cx="215" cy="150" r="70" fill="#fff" ${ol(6)}/><circle cx="290" cy="244" r="18" fill="#fff" ${ol(5)}/>'
            '<circle cx="320" cy="288" r="10" fill="#fff" ${ol(4)}/>'
            '${lines('M190,126 Q190,98 216,98 Q242,98 242,122 Q242,140 220,148 L218,170', '#5e35b1', 11)}'
            '<circle cx="218" cy="192" r="8" fill="#5e35b1"/>',
      ),
    ],
    eyeL: (450, 322),
    eyeR: (550, 322),
    eyeR0: 36,
  );
}

// ================================================================== Bao the panda (football)
// A chubby giant panda in a light-blue and white striped jersey with a crest, black shorts and
// boots. Big teal eyes in black patches, a fluffy white head with a little tuft, black arms and
// legs, and a football that is always at his feet.
String panda() {
  const p = 'panda';
  const fur = 'url(#fur)';
  const teeD =
      'M424,540 Q500,566 576,540 L606,556 Q630,568 630,604 L622,772 Q500,792 378,772 L370,604 Q370,568 394,556 Z';
  final defs =
      baseDefs(
        iris: irisOf('#c9fbff', '#33c8d8', '#07707f'),
        tee1: '#ffffff',
        tee2: '#dde5ee',
        sh1: '#2c3038',
        sh2: '#101216',
      ) +
      lin('fur', '#4a4c53', '#0f1013') +
      lin('furW', '#ffffff', '#e0e4e9') +
      rad(
        'ballg',
        [(0, '#ffffff'), (1, '#d3d9e0')],
        cx: 0.4,
        cy: 0.35,
        r: 0.8,
      ) +
      '<clipPath id="jclip"><path d="$teeD"/></clipPath>';

  String pent(double cx, double cy, double r, double rot, String fill) {
    final pts = [
      for (var i = 0; i < 5; i++)
        '${(cx + r * cos(rot + i * 2 * pi / 5)).toStringAsFixed(1)},${(cy + r * sin(rot + i * 2 * pi / 5)).toStringAsFixed(1)}',
    ];
    return '<polygon points="${pts.join(' ')}" fill="$fill" stroke="$ink" stroke-width="2.5" stroke-linejoin="round"/>';
  }

  // the football: black pentagons on white, with seams
  const bx = 700.0, by = 905.0, br = 56.0;
  final ball =
      ao(bx, 962, 56, 10) +
      '<circle cx="$bx" cy="$by" r="$br" fill="url(#ballg)" ${ol()}/>' +
      [
        for (var i = 0; i < 5; i++)
          lines(
            'M${(bx + 18 * cos(-pi / 2 + i * 2 * pi / 5)).toStringAsFixed(1)},${(by + 18 * sin(-pi / 2 + i * 2 * pi / 5)).toStringAsFixed(1)} '
            'L${(bx + 36 * cos(-pi / 2 + i * 2 * pi / 5)).toStringAsFixed(1)},${(by + 36 * sin(-pi / 2 + i * 2 * pi / 5)).toStringAsFixed(1)}',
            ink,
            3,
          ),
      ].join() +
      pent(bx, by, 19, -pi / 2, '#17181b') +
      [
        for (var i = 0; i < 5; i++)
          pent(
            bx + 41 * cos(-pi / 2 + (i + 0.5) * 2 * pi / 5),
            by + 41 * sin(-pi / 2 + (i + 0.5) * 2 * pi / 5),
            10,
            -pi / 2 + (i + 0.5) * 2 * pi / 5 + pi,
            '#17181b',
          ),
      ].join();

  // the jersey: light-blue stripes, a crest on the chest and a white collar
  final jersey =
      '<g clip-path="url(#jclip)">'
          '<rect x="372" y="540" width="52" height="260" fill="#78c8f5"/>'
          '<rect x="476" y="540" width="48" height="260" fill="#78c8f5"/>'
          '<rect x="576" y="540" width="54" height="260" fill="#78c8f5"/>'
          '</g>' +
      path(
        'M446,596 L486,596 L486,630 Q486,652 466,660 Q446,652 446,630 Z',
        '#fafafa',
        extra: ol(3.5),
      ) +
      '<path d="M452,602 L480,602 L480,630 Q480,646 466,652 Q452,646 452,630 Z" fill="#78c8f5"/>' +
      '<circle cx="466" cy="622" r="8" fill="#ffd54f" stroke="$ink" stroke-width="2"/>' +
      lines('M430,548 Q500,580 570,548', '#ffffff', 9) +
      // white stripes on the black shorts
      bothLines('M384,806 L382,866', '#ffffff', 7);

  const cuffs = 'M360,648 Q394,660 426,646';
  return doc(
    p,
    defs,
    [
      ...legParts(p, fur, upper: '#1b1d22', sole: '#ffffff', stripe: '#5bb8ee'),
      part(p, 'ball', ball),
      part(p, 'body', torso(fur: fur, neckFur: 'url(#furW)', print: jersey)),
      part(
        p,
        'ears',
        '<circle cx="352" cy="205" r="64" fill="url(#fur)" ${ol()}/><circle cx="648" cy="205" r="64" fill="url(#fur)" ${ol()}/>'
            '<circle cx="358" cy="212" r="26" fill="#2a2b30"/><circle cx="642" cy="212" r="26" fill="#2a2b30"/>',
      ),
      part(
        p,
        'head',
        [
          path(
            'M500,162 C640,162 714,250 714,340 C714,440 622,500 500,500 C378,500 286,440 286,340 C286,250 360,162 500,162 Z',
            'url(#furW)',
            extra: ol(),
          ),
          // a little tuft of fur on top
          path(
            'M470,180 Q444,146 466,118 Q486,134 496,156 Q504,120 528,110 Q540,142 536,182 Z',
            'url(#furW)',
            extra: ol(5),
          ),
          // soft fluffy shading round the face
          lines(
            'M300,360 Q304,420 360,468 M700,360 Q696,420 640,468',
            '#9aa3ad',
            6,
            opacity: .35,
          ),
          // the black eye patches
          '<ellipse cx="426" cy="344" rx="64" ry="84" transform="rotate(24 426 344)" fill="#17181b"/>',
          '<ellipse cx="574" cy="344" rx="64" ry="84" transform="rotate(-24 574 344)" fill="#17181b"/>',
        ].join(),
      ),
      eye(p, 'left', 435, 342, 42, iris: '', lid: '#17181b', lash: '#17181b'),
      eye(p, 'right', 565, 342, 42, iris: '', lid: '#17181b', lash: '#17181b'),
      part(
        p,
        'nose',
        path(
              'M468,392 Q500,376 532,392 Q528,418 500,428 Q472,418 468,392 Z',
              '#17181b',
              extra: ol(4),
            ) +
            '<ellipse cx="488" cy="392" rx="12" ry="5" fill="#fff" opacity=".6"/>' +
            lines('M500,428 L500,440', ink, 5),
      ),
      part(
        p,
        'mouth',
        path(
              'M474,440 Q500,452 526,440 Q522,470 500,472 Q478,470 474,440 Z',
              '#4a1a1f',
              extra: ol(4),
            ) +
            '<ellipse cx="500" cy="463" rx="13" ry="7" fill="#ff8a98"/>',
      ),
      part(
        p,
        'cheeks',
        '<circle cx="372" cy="430" r="24" fill="#ff9aa8" opacity=".3"/><circle cx="628" cy="430" r="24" fill="#ff9aa8" opacity=".3"/>',
      ),
      part(
        p,
        'arm-left',
        arm(
          fur: fur,
          sleeve: 'url(#tee)',
          paw: '#1e1f24',
          extra: lines(cuffs, '#78c8f5', 8),
        ),
      ),
      part(
        p,
        'arm-right',
        arm(
          fur: fur,
          sleeve: 'url(#tee)',
          paw: '#1e1f24',
          right: true,
          extra: lines(cuffs, '#78c8f5', 8),
        ),
      ),
    ],
    eyeL: (435, 342),
    eyeR: (565, 342),
    eyeR0: 42,
  );
}

// ================================================================== Coco the cat (echo & stories)
// An orange tabby: striped forehead "M", white muzzle and paws, green eyes with slit pupils.
String cat() {
  const p = 'cat';
  const fur = 'url(#fur)';
  final defs =
      baseDefs(
        iris: irisOf('#f3f08a', '#9cc23a', '#3f6d18'),
        tee1: '#ffffff',
        tee2: '#dfe3e8',
      ) +
      lin('fur', '#f6a752', '#d4691c') +
      rad('muzzle', [(0, '#fffdf8'), (1, '#f1dcc0')], cy: 0.3, r: 0.8) +
      lin('gold', '#ffe08a', '#e0a52b', x2: '1');

  const head =
      'M500,176 C590,176 652,220 666,288 C674,326 688,352 712,366 L682,378 L704,402 L668,404 '
      'C650,452 586,488 500,490 C414,488 350,452 332,404 L296,402 L318,378 L288,366 C312,352 326,326 334,288 '
      'C348,220 410,176 500,176 Z';
  const earL =
      'M342,270 C326,212 318,160 328,118 C334,106 346,106 356,112 C394,138 428,170 452,206 Z';
  const earInL = 'M356,244 C348,204 345,172 350,144 C376,164 402,188 422,212 Z';
  const muzzle =
      'M500,362 C548,362 592,386 600,422 C604,458 560,482 500,484 C440,482 396,458 400,422 C408,386 452,362 500,362 Z';
  const tail =
      'M600,806 C660,812 716,790 740,740 C762,694 752,640 722,610 C712,600 698,608 704,620 '
      'C726,652 730,694 712,728 C690,768 640,782 596,774 Z';

  return doc(
    p,
    defs,
    [
      part(
        p,
        'echo',
        [echoRing(255, .85), echoRing(305, .6), echoRing(355, .38)].join(),
      ),
      part(
        p,
        'stars',
        [
          star(880, 100, 26, '#ffc94d'),
          star(850, 250, 18, '#ffe08a'),
          star(90, 110, 20, '#ffc94d'),
          star(130, 300, 14, '#ffe08a'),
        ].join(),
      ),
      part(
        p,
        'tail',
        [
          path(tail, fur, extra: ol()),
          lines(
            'M650,790 L660,770 M690,774 L694,752 M716,744 L730,730 M730,706 L748,700 M732,668 L750,660',
            '#b4561a',
            9,
          ),
          path(
            'M716,616 C708,606 700,612 704,620 C714,634 722,648 726,664 L742,652 C738,640 728,626 716,616 Z',
            '#fffaf2',
          ),
        ].join(),
      ),
      ...legParts(p, fur, sole: '#e53935', stripe: '#e53935'),
      part(
        p,
        'body',
        torso(
          fur: fur,
          // a speech bubble with a music note: Coco repeats what you say
          print:
              path(
                'M452,612 Q452,590 476,590 L528,590 Q550,590 550,612 L550,646 Q550,666 528,666 L492,666 L474,684 L478,666 Q452,666 452,646 Z',
                '#ff7043',
                extra: ol(5),
              ) +
              lines('M494,650 L494,612 L522,606 L522,642', '#fff', 6) +
              '<circle cx="488" cy="652" r="8" fill="#fff"/><circle cx="516" cy="644" r="8" fill="#fff"/>',
        ),
      ),
      part(
        p,
        'collar',
        path(
              'M446,512 Q500,536 554,512 L556,530 Q500,556 444,530 Z',
              '#e04a4a',
              extra: ol(5),
            ) +
            '<circle cx="500" cy="548" r="13" fill="url(#gold)" stroke="#8a5a10" stroke-width="4"/>',
      ),
      // the storybook, held in the left paw
      part(
        p,
        'book',
        '<g transform="rotate(-12 360 800)">'
            '${path('M318,760 L398,760 L398,850 L318,850 Z', '#2c3a78', extra: ol(6))}'
            '${path('M326,766 L398,766 L398,844 L326,844 Z', '#3949ab')}'
            '${path('M390,760 L404,764 L404,854 L390,850 Z', '#fff6e0', extra: ol(4))}'
            '${star(358, 796, 14, '#ffe27a')}'
            '${lines('M334,826 L384,826', '#ffe27a', 4)}'
            '</g>',
      ),
      part(
        p,
        'ears',
        path(earL, fur, extra: ol()) +
            path(mx(earL), fur, extra: ol()) +
            both(earInL, '#f2a0a8') +
            bothLines(
              'M368,232 L378,206 M380,236 L394,214 M392,240 L408,222',
              '#fff',
              3,
              opacity: .8,
            ),
      ),
      part(
        p,
        'head',
        [
          path(head, fur, extra: ol()),
          // the tabby "M" on the forehead and stripes on the cheeks
          lines(
            'M468,200 Q478,230 470,258 M500,190 L500,252 M532,200 Q522,230 530,258',
            '#b4561a',
            10,
          ),
          bothLines(
            'M318,320 Q346,326 368,340 M314,350 Q340,352 362,362',
            '#b4561a',
            9,
          ),
          // shading under the brow and on the jaw
          path(
            'M340,420 C372,470 430,488 500,490 C570,488 628,470 660,420 C640,470 580,500 500,500 C420,500 360,470 340,420 Z',
            '#000',
            extra: 'opacity=".08"',
          ),
          path(muzzle, 'url(#muzzle)'),
          path(
            'M455,470 Q500,500 545,470 Q530,492 500,494 Q470,492 455,470 Z',
            '#fffaf2',
          ),
          // whisker pads
          for (final x in [462, 476, 524, 538])
            '<circle cx="$x" cy="${x < 500 ? 420 : 420}" r="3" fill="#b88a64"/>',
          brow(440, 322, 40, '#9a4a14'),
          brow(560, 322, 40, '#9a4a14'),
        ].join(),
      ),
      eye(p, 'left', 440, 322, 40, iris: '', lid: '#e8893a', slit: true),
      eye(p, 'right', 560, 322, 40, iris: '', lid: '#e8893a', slit: true),
      part(
        p,
        'nose',
        path(
              'M482,382 Q500,372 518,382 Q514,398 500,404 Q486,398 482,382 Z',
              '#f48fa0',
              extra: ol(5),
            ) +
            '<ellipse cx="494" cy="382" rx="6" ry="3" fill="#fff" opacity=".7"/>' +
            lines(
              'M500,404 L500,414 M476,414 Q488,424 500,414 Q512,424 524,414',
              ink,
              5,
            ),
      ),
      part(
        p,
        'mouth',
        path(
              'M478,420 Q500,430 522,420 Q518,448 500,450 Q482,448 478,420 Z',
              '#5a1f1f',
              extra: ol(4),
            ) +
            '<ellipse cx="500" cy="442" rx="10" ry="5" fill="#e57373"/>',
      ),
      part(
        p,
        'whiskers',
        bothLines(
          'M420,410 L326,392 M420,424 L324,428 M424,438 L336,462',
          '#fffaf0',
          4,
        ),
      ),
      part(
        p,
        'cheeks',
        '<circle cx="384" cy="398" r="20" fill="#ff8f7a" opacity=".35"/><circle cx="616" cy="398" r="20" fill="#ff8f7a" opacity=".35"/>',
      ),
      part(p, 'arm-left', arm(fur: fur)),
      part(p, 'arm-right', arm(fur: fur, right: true)),
    ],
    eyeL: (440, 322),
    eyeR: (560, 322),
  );
}
