import 'dart:math';

import 'data.dart';
import 'group_data.dart';
import 'math_lesson.dart';
import 'topic_rounds.dart';

export 'math_lesson.dart';

enum Subject {
  math,
  science,
  language,
  counting,
  clock,
  spelling,
  memory,
  echo,
  // character topics
  animals,
  plants,
  chemistry,
  space,
  body,
  bigMath,
  geometry,
  teasers,
  landmarks,
  traditions,
  atlas,
  flags,
  sentences,
  opposites,
  rhymes,
  colorLab,
  artists,
  symmetry,
  patterns,
  numberRecall,
  missing,
  oddOne,
  wordRecall,
  missingLetter,
  grammar,
  abcOrder,
  wordMatch,
  // features with groups of their own
  painting,
  stories,
  // football (Bao the panda)
  football,
  rules,
  worldCup,
  legends,
  penalty,
}

extension SubjectInfo on Subject {
  static const _info = <Subject, (String, String)>{
    Subject.math: ('Math Kitchen', '🍎'),
    Subject.science: ('Science & World', '🔬'),
    Subject.language: ('Language Lab', '🗣️'),
    Subject.counting: ('Counting Safari', '🦁'),
    Subject.clock: ('Clock Class', '🕒'),
    Subject.spelling: ('Spelling Bee', '🔤'),
    Subject.memory: ('Memory Match', '🧠'),
    Subject.echo: ('Echo & Speak', '🎤'),
    Subject.animals: ('Animal Field', '🦁'),
    Subject.plants: ('Plant Garden', '🌱'),
    Subject.chemistry: ('Chemistry Lab', '🧪'),
    Subject.space: ('Space & Earth', '🪐'),
    Subject.body: ('Human Body', '🫀'),
    Subject.bigMath: ('Big Math', '➗'),
    Subject.geometry: ('Geometry', '📐'),
    Subject.teasers: ('Brain Teasers', '🧩'),
    Subject.landmarks: ('Landmarks', '🗼'),
    Subject.traditions: ('Food & Festivals', '🎎'),
    Subject.atlas: ('World Atlas', '🗺️'),
    Subject.flags: ('Flag Quiz', '🏳️'),
    Subject.sentences: ('Finish the Sentence', '✍️'),
    Subject.opposites: ('Opposites', '↔️'),
    Subject.rhymes: ('Rhyme Time', '🎵'),
    Subject.colorLab: ('Color Lab', '🎨'),
    Subject.artists: ('Art Gallery', '🖼️'),
    Subject.symmetry: ('Mirror Shapes', '🪞'),
    Subject.patterns: ('Pattern Maker', '🔷'),
    Subject.numberRecall: ('Number Recall', '🔢'),
    Subject.missing: ("What's Missing?", '🔍'),
    Subject.oddOne: ('Odd One Out', '🤔'),
    Subject.wordRecall: ('Word Recall', '💭'),
    Subject.missingLetter: ('Missing Letter', '🔡'),
    Subject.grammar: ('Grammar Garden', '📝'),
    Subject.abcOrder: ('ABC Order', '🔠'),
    Subject.wordMatch: ('Word Match', '🖼️'),
    Subject.painting: ('Painting Challenges', '🎨'),
    Subject.stories: ('Story Groups', '📚'),
    Subject.football: ('Football Quiz', '⚽'),
    Subject.rules: ('Football Rules', '📋'),
    Subject.worldCup: ('World Cup', '🏆'),
    Subject.legends: ('Football Legends', '🌟'),
    Subject.penalty: ('Penalty Shootout', '🥅'),
  };

  String get title => _info[this]!.$1;
  String get emoji => _info[this]!.$2;
}

/// A sum the cat can teach with pictures: counting on fingers and objects, a number line and a
/// clock (see visuals.dart). [op] is '+', '−' or '×'.
class MathTrick {
  final int a, b;
  final String op;
  const MathTrick._(this.a, this.b, this.op);

  /// The trick for `a op b`, or null when the numbers are too big to draw.
  static MathTrick? of(int a, int b, String op) {
    final ok = switch (op) {
      '+' => a >= 1 && b >= 1 && a + b <= 20,
      '−' => b >= 1 && b < a && a <= 20,
      '×' => a >= 2 && b >= 2 && a * b <= 30,
      _ => false,
    };
    return ok ? MathTrick._(a, b, op) : null;
  }

  /// Reads sums written like "7 + 5".
  static MathTrick? parse(String text) {
    final m = RegExp(r'^(\d+) ([+−×]) (\d+)$').firstMatch(text);
    return m == null ? null : of(int.parse(m[1]!), int.parse(m[3]!), m[2]!);
  }

  int get result => switch (op) {
    '+' => a + b,
    '−' => a - b,
    _ => a * b,
  };

  /// How many counting steps the picture takes.
  int get steps => op == '×' ? a : b;

  /// Whether the sum can be shown on a clock face (7 + 5: move 5 hours on from 7 and land on 12).
  bool get onClock => switch (op) {
    '+' => a <= 12 && a + b <= 12,
    '−' => a <= 12 && a - b >= 1,
    _ => false,
  };
}

/// One multiple-choice question. [speak] is read aloud when it appears, [reveal] after answering.
class Question {
  final String prompt;
  final String speak;
  final List<String> options;
  final int answer;
  final String big;
  final String explain;
  final List<int>? clock; // [hour, minute]
  final String speakLang;
  final String reveal;
  final String revealLang;

  /// A memory flash: shown for [flashSecs] seconds, then hidden before the answers appear.
  final String flash;
  final int flashSecs;

  /// A picture lesson for a math question, and the time in words for a clock question.
  final MathTrick? trick;
  final String timeText;

  /// The step-by-step "Show me how" for a Big Math question (columns, splitting, counting in jumps).
  final MathLesson? lesson;

  /// Whether the cat (or the owl) can show how this question is solved.
  bool get canShowHow => trick != null || lesson != null;

  const Question({
    this.trick,
    this.lesson,
    this.timeText = '',
    this.flash = '',
    this.flashSecs = 4,
    required this.prompt,
    required this.speak,
    required this.options,
    required this.answer,
    this.big = '',
    this.explain = '',
    this.clock,
    this.speakLang = 'en',
    this.reveal = '',
    this.revealLang = 'en',
  });
}

class MemoryCard {
  final int pair;
  final String face;
  final bool isText;
  final String speakText;
  final String speakLang;
  const MemoryCard(
    this.pair,
    this.face,
    this.isText,
    this.speakText,
    this.speakLang,
  );
}

extension WordX on WordData {
  String word(String lang) {
    switch (lang) {
      case 'fr':
        return fr;
      case 'es':
        return es;
      case 'ar':
        return ar;
      default:
        return en;
    }
  }

  String shown(String lang) => lang == 'ar' ? '$ar · $arTr' : word(lang);
}

class Content {
  static Random _r = Random();

  static const langNames = {
    'fr': 'French',
    'es': 'Spanish',
    'ar': 'Arabic',
    'en': 'English',
    'it': 'Italian',
  };
  static const langFlags = {
    'fr': '🇫🇷',
    'es': '🇪🇸',
    'ar': '🇸🇦',
    'en': '🇬🇧',
    'it': '🇮🇹',
  };
  static const sttLocales = {
    'fr': 'fr_FR',
    'es': 'es_ES',
    'ar': 'ar_SA',
    'en': 'en_US',
    'it': 'it_IT',
  };
  static const ttsLocales = {
    'fr': 'fr-FR',
    'es': 'es-ES',
    'ar': 'ar-SA',
    'en': 'en-US',
    'it': 'it-IT',
  };

  static const praise = [
    'Purr-fect!',
    'Meow-velous!',
    'You are so smart!',
    'Yay! Correct!',
    'Great job!',
    'Wow, you did it!',
    'Brilliant!',
    'High five!',
    'Super star!',
    "That's right!",
  ];
  static const oops = [
    "Oops! Let's learn from it.",
    "Not quite, but you're trying!",
    'Almost! Here is why.',
    'Good try! Listen.',
    'Every mistake helps us learn.',
  ];

  static const songs = <String, List<String>>{
    'ABC song': [
      'A, B, C, D, E, F, G.',
      'H, I, J, K, L, M, N, O, P.',
      'Q, R, S, T, U and V.',
      'W, X, Y and Z.',
      "Now I know my A, B, C's. Next time won't you sing with me?",
    ],
    'Counting song': [
      'One, two, three, four, five.',
      'Once I caught a fish alive.',
      'Six, seven, eight, nine, ten.',
      'Then I let it go again!',
    ],
    'Twinkle twinkle': [
      'Twinkle, twinkle, little star.',
      'How I wonder what you are.',
      'Up above the world so high.',
      'Like a diamond in the sky.',
    ],
    'Days of the week': [
      'Sunday, Monday, Tuesday, Wednesday.',
      'Thursday, Friday, Saturday.',
      'Seven days, seven days, seven days in a week!',
    ],
  };

  static const storyCategories = [
    ['Science', '🔬'],
    ['Nature', '🌿'],
    ['Space', '🚀'],
    ['Kindness', '🤝'],
    ['Adventure', '🏰'],
    ['World', '🌍'],
    ['Math', '🧮'],
    ['Bedtime', '🌙'],
    ['Art', '🎨'],
  ];

  static const _countThings = [
    ['🐟', 'fish'],
    ['🍎', 'apples'],
    ['⭐', 'stars'],
    ['🎈', 'balloons'],
    ['🐞', 'ladybugs'],
    ['🌸', 'flowers'],
    ['🦋', 'butterflies'],
    ['🍪', 'cookies'],
  ];

  static T pick<T>(List<T> l) => l[_r.nextInt(l.length)];

  static StoryData storyOfTheDay() =>
      kStories[(DateTime.now().millisecondsSinceEpoch ~/ 86400000) %
          kStories.length];

  // ---------------- rounds ----------------

  // ---------------- groups ----------------

  /// Every topic has this many groups. A group is a fixed set of questions that is saved when you
  /// finish it. Each time you play, a group is chosen at random (see [GameState.pickGroup]).
  static const groups = 10;

  static const groupNames = [
    'Sprout',
    'Explorer',
    'Adventurer',
    'Navigator',
    'Detective',
    'Champion',
    'Wizard',
    'Hero',
    'Legend',
    'Grand Master',
  ];
  static const groupEmojis = [
    '🌱',
    '🧭',
    '🎒',
    '⛵',
    '🔍',
    '🏅',
    '🧙',
    '🦸',
    '👑',
    '🏆',
  ];

  /// How hard group [g] is (1 to 3). Made-up topics (math, clock...) get harder with the group.
  static int levelOf(int g) => g < 4 ? 1 : (g < 7 ? 2 : 3);

  /// The fixed questions of group [group] of subject [s]. Always the same for the same group
  /// (the language topic differs per language).
  static List<Question> groupRound(
    Subject s,
    int group,
    String lang, {
    int band = 1,
  }) => _seeded(s, group, lang, band: band, () {
    if (TopicRounds.hasBank(s)) return TopicRounds.group(s, group, band: band);
    // the recall games use all three levels (longer sequences, shorter time); the others keep
    // the age-band scale
    final d = bandLevel(group, band);
    return round(s, d, lang, n: 6);
  });

  /// Content challenge for the selected age slice, capped at the generator's
  /// three supported levels. Older children receive harder content earlier.
  static int bandLevel(int g, int band) => (levelOf(g) + band - 1).clamp(1, 3);

  /// Runs [make] with a random source that is fixed by the group, so the group never changes.
  /// (Only the language topic, the memory cards and Echo depend on the language too.)
  static T _seeded<T>(
    Subject s,
    int group,
    String lang,
    T Function() make, {
    int band = 1,
  }) {
    final usesLang =
        s == Subject.language || s == Subject.memory || s == Subject.echo;
    final langSeed = usesLang
        ? lang.codeUnits.fold<int>(0, (a, c) => (a * 31 + c) & 0xFFFFF)
        : 0;
    final seed = s.index * 7919 + group * 104729 + langSeed + band * 1299709;
    final oldR = _r, oldT = TopicRounds.rng;
    _r = Random(seed);
    TopicRounds.rng = Random(seed + 1);
    try {
      return make();
    } finally {
      _r = oldR;
      TopicRounds.rng = oldT;
    }
  }

  /// The six words of spelling group [g]; they get longer as the group number grows.
  static List<SpellData> spellingGroup(int g, {int band = 1}) => _seeded(
    Subject.spelling,
    g,
    '',
    band: band,
    () => spellingRound(bandLevel(g, band), 6),
  );

  /// The picture cards of memory group [g]: more cards the higher the level (and the older the
  /// child), and pictures that only go together (a bee and honey) at the higher levels.
  static List<MemoryCard> memoryGroup(int g, String lang, {int band = 1}) =>
      _seeded(
        Subject.memory,
        g,
        '',
        band: band,
        () => memoryCards(levelOf(g), lang, band: band),
      );

  /// The five phrases of Echo group [g]. English has written phrases; for the other languages the
  /// group is five words of the vocabulary said in that language.
  static List<String> echoGroup(String lang, int g) {
    if (lang == 'en') return kEchoGroups[g % kEchoGroups.length];
    return _seeded(Subject.echo, g, lang, () {
      final words = (kVocab.toList()..shuffle(_r)).take(5).toList();
      return [for (final w in words) w.word(lang)];
    });
  }

  /// The five things to paint in painting group [g]: [emoji, what].
  static List<List<String>> paintGroup(int g) =>
      kPaintGroups[g % kPaintGroups.length];

  static List<Question> round(Subject s, int d, String lang, {int n = 8}) {
    if (TopicRounds.handles(s)) return TopicRounds.round(s, d, n: n);
    if (s == Subject.science) {
      final pool = kScience.where((q) => int.parse(q[0]) <= d).toList()
        ..shuffle(_r);
      return pool.take(n).map(_science).toList();
    }
    final out = <Question>[];
    var tries = 0;
    while (out.length < n && tries < 100) {
      tries++;
      final Question q;
      switch (s) {
        case Subject.counting:
          q = counting(d);
        case Subject.clock:
          q = clock(d);
        case Subject.language:
          q = language(d, lang);
        default:
          q = math(d);
      }
      // (clock questions all read alike, so the time on the clock must count too)
      if (!out.any(
        (o) =>
            o.prompt == q.prompt &&
            o.big == q.big &&
            o.clock?.join(':') == q.clock?.join(':'),
      ))
        out.add(q);
    }
    return out;
  }

  static Question _science(List<String> p) {
    final opts = [p[2], p[3], p[4], p[5]]..shuffle(_r);
    return Question(
      prompt: p[1],
      speak: p[1],
      options: opts,
      answer: opts.indexOf(p[2]),
      explain: p[6],
    );
  }

  static (List<String>, int) _numberOptions(int ans, int spread) {
    final set = <int>{ans};
    var guard = 0;
    while (set.length < 4 && guard < 200) {
      guard++;
      final c = ans + _r.nextInt(spread * 2 + 1) - spread;
      if (c >= 0) set.add(c);
    }
    var k = 1;
    while (set.length < 4) {
      set.add(ans + k);
      k++;
    }
    final list = set.toList()..shuffle(_r);
    return (list.map((e) => e.toString()).toList(), list.indexOf(ans));
  }

  static int _between(int a, int b) => a + _r.nextInt(b - a); // [a, b)

  static Question math(int d) {
    if (d <= 2 && _r.nextInt(100) < 35) {
      final a = _between(3, 10 + 6 * (d - 1));
      final b = _between(1, a);
      if (_r.nextBool()) {
        final (o, i) = _numberOptions(a + b, 3);
        return Question(
          prompt: 'Mimo has $a 🐟 and catches $b more. How many fish now?',
          speak: 'Mimo has $a fish and catches $b more. How many fish now?',
          options: o,
          answer: i,
          big: '🐟 $a + 🐟 $b',
          explain: '$a plus $b equals ${a + b}.',
          trick: MathTrick.of(a, b, '+'),
        );
      } else {
        final (o, i) = _numberOptions(a - b, 3);
        return Question(
          prompt: 'Mimo has $a 🍪 and eats $b. How many cookies are left?',
          speak: 'Mimo has $a cookies and eats $b. How many cookies are left?',
          options: o,
          answer: i,
          big: '🍪 $a − 🍪 $b',
          explain: '$a minus $b equals ${a - b}.',
          trick: MathTrick.of(a, b, '−'),
        );
      }
    }
    String text;
    int ans;
    if (d == 1) {
      if (_r.nextBool()) {
        final a = _between(1, 10), b = _between(1, 10);
        text = '$a + $b';
        ans = a + b;
      } else {
        final a = _between(5, 17), b = _between(1, a);
        text = '$a − $b';
        ans = a - b;
      }
    } else if (d == 2) {
      switch (_r.nextInt(3)) {
        case 0:
          final a = _between(10, 61), b = _between(10, 41);
          text = '$a + $b';
          ans = a + b;
        case 1:
          final a = _between(30, 100), b = _between(5, a - 4);
          text = '$a − $b';
          ans = a - b;
        default:
          final a = _between(2, 7), b = _between(2, 11);
          text = '$a × $b';
          ans = a * b;
      }
    } else {
      switch (_r.nextInt(4)) {
        case 0:
          final a = _between(3, 13), b = _between(3, 13);
          text = '$a × $b';
          ans = a * b;
        case 1:
          final b = _between(2, 13), q = _between(2, 13);
          text = '${b * q} ÷ $b';
          ans = q;
        case 2:
          final a = _between(100, 500), b = _between(50, 400);
          text = '$a + $b';
          ans = a + b;
        default:
          final a = _between(200, 900), b = _between(20, 190);
          text = '$a − $b';
          ans = a - b;
      }
    }
    final spoken =
        'What is ${text.replaceAll('+', ' plus ').replaceAll('−', ' minus ').replaceAll('×', ' times ').replaceAll('÷', ' divided by ')}?';
    final spread = d == 1 ? 3 : (d == 2 ? 8 : 15);
    final (o, i) = _numberOptions(ans, spread);
    return Question(
      prompt: 'What is $text ?',
      speak: spoken,
      options: o,
      answer: i,
      explain: '$text equals $ans.',
      trick: MathTrick.parse(text),
    );
  }

  static const _numberWords = [
    'zero',
    'one',
    'two',
    'three',
    'four',
    'five',
    'six',
    'seven',
    'eight',
    'nine',
    'ten',
    'eleven',
    'twelve',
  ];
  static const _minuteWords = {
    5: 'five',
    10: 'ten',
    20: 'twenty',
    25: 'twenty five',
  };

  /// A clock time said the way people say it: "a quarter past three", "five to nine".
  static String timeInWords(int h, int m) {
    String hour(int x) => _numberWords[(x - 1) % 12 + 1];
    if (m == 0) return "${hour(h)} o'clock";
    if (m == 15) return 'a quarter past ${hour(h)}';
    if (m == 30) return 'half past ${hour(h)}';
    if (m == 45) return 'a quarter to ${hour(h + 1)}';
    if (m < 30) return '${_minuteWords[m] ?? m} past ${hour(h)}';
    final left = 60 - m;
    return '${_minuteWords[left] ?? left} to ${hour(h + 1)}';
  }

  static Question counting(int d) {
    final max = d == 1 ? 6 : (d == 2 ? 12 : 20);
    final n = _between(1, max + 1);
    final t = pick(_countThings);
    final (o, i) = _numberOptions(n, 2);
    return Question(
      prompt: 'How many ${t[1]} can you count?',
      speak: 'How many ${t[1]} can you count?',
      options: o,
      answer: i,
      big: List.filled(n, t[0]).join(' '),
      explain: 'There are $n ${t[1]}!',
    );
  }

  static int _minute(int d) {
    if (d == 1) return pick([0, 30]);
    if (d == 2) return pick([0, 15, 30, 45]);
    return _r.nextInt(12) * 5;
  }

  static Question clock(int d) {
    final h = _between(1, 13);
    final m = _minute(d);
    String fmt(int hh, int mm) => '$hh:${mm.toString().padLeft(2, '0')}';
    final ans = fmt(h, m);
    final set = <String>{ans};
    var guard = 0;
    while (set.length < 4 && guard < 100) {
      guard++;
      set.add(fmt(_r.nextBool() ? h : _between(1, 13), _minute(d)));
    }
    var extra = 1;
    while (set.length < 4) {
      set.add(fmt((h + extra - 1) % 12 + 1, 0));
      extra++;
    }
    final opts = set.toList()..shuffle(_r);
    final words = timeInWords(h, m);
    return Question(
      prompt: 'What time does the clock show?',
      speak: 'What time does the clock show?',
      options: opts,
      answer: opts.indexOf(ans),
      explain:
          "It's $words. The short hand points to $h and the long hand shows $m minutes.",
      clock: [h, m],
      timeText: "It's $words",
    );
  }

  static Question language(int d, String lang) {
    final w = pick(kVocab);
    final name = langNames[lang] ?? 'French';
    final type = d == 1 ? _r.nextInt(2) : _r.nextInt(3);
    final others = (kVocab.where((x) => x != w).toList()..shuffle(_r))
        .take(3)
        .toList();
    if (type == 0) {
      final opts = [...others.map((x) => x.shown(lang)), w.shown(lang)]
        ..shuffle(_r);
      return Question(
        prompt: 'How do you say "${w.en}" in $name?',
        speak: 'How do you say ${w.en} in $name?',
        options: opts,
        answer: opts.indexOf(w.shown(lang)),
        big: w.emoji,
        explain: 'In $name, ${w.en} is ${w.shown(lang)}.',
        reveal: w.word(lang),
        revealLang: lang,
      );
    } else if (type == 1) {
      final opts = [...others.map((x) => x.emoji), w.emoji]..shuffle(_r);
      return Question(
        prompt: 'Listen and pick the picture! ${langFlags[lang]}',
        speak: w.word(lang),
        options: opts,
        answer: opts.indexOf(w.emoji),
        explain: '${w.word(lang)} means ${w.en} in $name.',
        speakLang: lang,
      );
    } else {
      final opts = [...others.map((x) => x.en), w.en]..shuffle(_r);
      return Question(
        prompt: 'What does "${w.shown(lang)}" mean?',
        speak: w.word(lang),
        options: opts,
        answer: opts.indexOf(w.en),
        big: langFlags[lang] ?? '',
        explain: '${w.word(lang)} means ${w.en}.',
        speakLang: lang,
      );
    }
  }

  // ---------------- spelling ----------------

  static List<SpellData> spellingRound(int d, int n) {
    final pool = kSpellWords.where((w) {
      if (d == 1) return w.word.length <= 4;
      if (d == 2) return w.word.length >= 4 && w.word.length <= 5;
      return w.word.length >= 5;
    }).toList()..shuffle(_r);
    return pool.take(n).toList();
  }

  static List<String> tiles(String word, int d) {
    final list = word.split('');
    if (d >= 3) {
      final abc =
          'abcdefghijklmnopqrstuvwxyz'
              .split('')
              .where((c) => !word.contains(c))
              .toList()
            ..shuffle(_r);
      list.addAll(abc.take(2));
    }
    var out = [...list]..shuffle(_r);
    var guard = 0;
    while (out.join() == word && guard < 10) {
      out = [...list]..shuffle(_r);
      guard++;
    }
    return out;
  }

  // ---------------- memory ----------------

  /// Picture-to-picture cards, no text. Level 1: two identical pictures; level 2: half of the pairs
  /// are pictures that belong together; level 3: all of them. 4, 6 or 8 pairs (one more for 10 to
  /// 12 year olds).
  static List<MemoryCard> memoryCards(int d, String lang, {int band = 1}) {
    final pairs = (d == 1 ? 4 : (d == 2 ? 6 : 8)) + (band == 2 ? 1 : 0);
    final related = d == 1 ? 0 : (d == 2 ? pairs ~/ 2 : pairs);
    final same = (kVocab.toList()..shuffle(_r)).take(pairs - related).toList();
    final friends = (kPicturePairs.toList()..shuffle(_r))
        .take(related)
        .toList();
    final cards = <MemoryCard>[];
    var i = 0;
    for (final w in same) {
      cards.add(MemoryCard(i, w.emoji, false, w.en, 'en'));
      cards.add(MemoryCard(i, w.emoji, false, w.en, 'en'));
      i++;
    }
    for (final p in friends) {
      cards.add(MemoryCard(i, p.$1, false, p.$2, 'en'));
      cards.add(MemoryCard(i, p.$3, false, p.$4, 'en'));
      i++;
    }
    return cards..shuffle(_r);
  }

  /// Pictures that belong together: (picture, name, partner picture, partner name).
  static const kPicturePairs = <(String, String, String, String)>[
    ('🐝', 'bee', '🍯', 'honey'),
    ('🐱', 'cat', '🐟', 'fish'),
    ('🐒', 'monkey', '🍌', 'banana'),
    ('🐰', 'rabbit', '🥕', 'carrot'),
    ('🐶', 'dog', '🦴', 'bone'),
    ('🌧️', 'rain', '☂️', 'umbrella'),
    ('☀️', 'sun', '🕶️', 'sunglasses'),
    ('🦷', 'tooth', '🪥', 'toothbrush'),
    ('🔑', 'key', '🔒', 'lock'),
    ('✏️', 'pencil', '📒', 'notebook'),
    ('🧦', 'sock', '👟', 'shoe'),
    ('🌙', 'moon', '⭐', 'star'),
    ('🍞', 'bread', '🧈', 'butter'),
    ('🚗', 'car', '⛽', 'fuel'),
    ('🐄', 'cow', '🥛', 'milk'),
    ('🔨', 'hammer', '🔩', 'screw'),
    ('🎣', 'fishing rod', '🐟', 'fish'),
    ('🐔', 'hen', '🥚', 'egg'),
  ];

  // ---------------- speech challenge ----------------

  static List<String> phrases(String lang, int d) {
    switch (lang) {
      case 'fr':
        return [
          'Bonjour',
          'Merci beaucoup',
          "Je m'appelle Mimo",
          'Comment ça va',
          'Bonne nuit',
          "J'aime apprendre",
        ];
      case 'es':
        return [
          'Hola',
          'Gracias',
          'Buenos días',
          'Me gusta aprender',
          'Buenas noches',
          'Mucho gusto',
        ];
      case 'ar':
        return [
          'مرحبا',
          'شكرا',
          'صباح الخير',
          'كيف حالك',
          'مع السلامة',
          'أنا أحب التعلم',
        ];
      default:
        if (d == 1)
          return [
            'apple',
            'banana',
            'elephant',
            'butterfly',
            'rainbow',
            'computer',
          ];
        if (d == 2) {
          return [
            'Good morning my friend',
            'I love learning new things',
            'The cat sits on the mat',
            'Where is my red ball',
            'Reading makes me happy',
          ];
        }
        return [
          'She sells seashells by the seashore',
          'Red lorry yellow lorry',
          'How much wood would a woodchuck chuck',
          'Peter Piper picked a peck of pickled peppers',
        ];
    }
  }

  static double similarity(String a, String b) {
    String norm(String s) => s
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N} ]', unicode: true), '')
        .trim();
    final x = norm(a), y = norm(b);
    if (x.isEmpty && y.isEmpty) return 1;
    if (x.isEmpty || y.isEmpty) return 0;
    final dp = List.generate(x.length + 1, (_) => List.filled(y.length + 1, 0));
    for (var i = 0; i <= x.length; i++) {
      dp[i][0] = i;
    }
    for (var j = 0; j <= y.length; j++) {
      dp[0][j] = j;
    }
    for (var i = 1; i <= x.length; i++) {
      for (var j = 1; j <= y.length; j++) {
        final cost = x[i - 1] == y[j - 1] ? 0 : 1;
        dp[i][j] = min(
          min(dp[i - 1][j] + 1, dp[i][j - 1] + 1),
          dp[i - 1][j - 1] + cost,
        );
      }
    }
    return 1 - dp[x.length][y.length] / max(x.length, y.length);
  }
}

// =====================================================================
// Spoken commands
// =====================================================================

enum CmdType {
  joke,
  riddle,
  sing,
  dance,
  sleep,
  wave,
  howAreYou,
  name,
  fact,
  help,
  story,
  open,
  spell,
  reply,
  say,
}

/// What Mimo understood from something the child said.
class Cmd {
  final CmdType type;
  final String text; // spell word / reply text / open target / say text
  final String lang;
  final String intro;
  const Cmd(this.type, [this.text = '', this.lang = 'en', this.intro = '']);
  @override
  String toString() => 'Cmd($type, "$text", $lang, "$intro")';
}

class Commands {
  static const _numberWords = {
    'zero': 0,
    'one': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
    'eleven': 11,
    'twelve': 12,
    'thirteen': 13,
    'fourteen': 14,
    'fifteen': 15,
    'sixteen': 16,
    'seventeen': 17,
    'eighteen': 18,
    'nineteen': 19,
    'twenty': 20,
    'thirty': 30,
    'forty': 40,
    'fifty': 50,
    'sixty': 60,
    'seventy': 70,
    'eighty': 80,
    'ninety': 90,
    'hundred': 100,
  };

  static final _math = RegExp(
    r'(\d+)\s*(multiplied by|divided by|plus|minus|times|over|[+\-x*/÷×])\s*(\d+)',
  );
  static final _spell = RegExp(r'spell (?:the word |out )?([a-z]+)');
  static final _translate = RegExp(
    r'(?:how do you say|how do i say|translate|say) ([a-z ]+?) (?:in|to|into) (french|spanish|arabic)',
  );
  static final _say = RegExp(r'^(?:say|repeat after me|repeat|tell me) (.+)$');

  static String _normalize(String raw) {
    var t = raw.toLowerCase().trim().replaceAll(RegExp(r'[?!,]'), '');
    _numberWords.forEach((w, n) {
      t = t.replaceAll(RegExp('\\b$w\\b'), n.toString());
    });
    return t;
  }

  static bool _has(String t, List<String> words) =>
      words.any((w) => RegExp('\\b${RegExp.escape(w)}\\b').hasMatch(t));

  static Cmd parse(String raw) {
    final t = _normalize(raw);
    if (t.isEmpty) return Cmd(CmdType.say, raw);

    final m = _math.firstMatch(t);
    if (m != null) {
      final a = int.tryParse(m.group(1)!);
      final b = int.tryParse(m.group(3)!);
      if (a != null && b != null) {
        final op = m.group(2)!;
        late final String word;
        late final String result;
        if (op == 'plus' || op == '+') {
          word = 'plus';
          result = '${a + b}';
        } else if (op == 'minus' || op == '-') {
          word = 'minus';
          result = '${a - b}';
        } else if (op == 'divided by' ||
            op == 'over' ||
            op == '/' ||
            op == '÷') {
          word = 'divided by';
          if (b == 0)
            return const Cmd(
              CmdType.reply,
              "I can't divide by zero! Nobody can, not even a cat.",
            );
          result = a % b == 0 ? '${a ~/ b}' : '${a ~/ b} remainder ${a % b}';
        } else {
          word = 'times';
          result = '${a * b}';
        }
        return Cmd(
          CmdType.reply,
          '$a $word $b equals $result. Now you try one!',
        );
      }
    }

    final sp = _spell.firstMatch(t);
    if (sp != null) return Cmd(CmdType.spell, sp.group(1)!);

    final tr = _translate.firstMatch(t);
    if (tr != null) {
      var en = tr.group(1)!.trim();
      if (en.startsWith('the ')) en = en.substring(4);
      if (en.startsWith('a ')) en = en.substring(2);
      final lang = switch (tr.group(2)) {
        'french' => 'fr',
        'spanish' => 'es',
        _ => 'ar',
      };
      final langName = Content.langNames[lang]!;
      final idx = kVocab.indexWhere((w) => w.en == en);
      if (idx < 0) {
        return Cmd(
          CmdType.reply,
          "I don't know how to say $en in $langName yet. Try dog, cat, apple or water!",
        );
      }
      return Cmd(
        CmdType.reply,
        kVocab[idx].word(lang),
        lang,
        'In $langName, $en is',
      );
    }

    if (_has(t, ['joke', 'jokes', 'funny', 'make me laugh']))
      return const Cmd(CmdType.joke);
    if (_has(t, ['riddle', 'riddles', 'puzzle']))
      return const Cmd(CmdType.riddle);
    if (_has(t, ['sing', 'song', 'songs'])) return const Cmd(CmdType.sing);
    if (_has(t, ['dance', 'dancing'])) return const Cmd(CmdType.dance);
    if (_has(t, ['story', 'stories', 'read me', 'book']))
      return const Cmd(CmdType.story);
    if (_has(t, [
      'sleep',
      'goodnight',
      'good night',
      'bedtime',
      'go to bed',
      'tired',
    ]))
      return const Cmd(CmdType.sleep);
    if (_has(t, ['how are you', 'how do you feel', 'are you okay']))
      return const Cmd(CmdType.howAreYou);
    if (_has(t, ['your name', 'who are you'])) return const Cmd(CmdType.name);
    if (_has(t, [
      'fact',
      'facts',
      'teach me',
      'something interesting',
      'tell me something',
    ]))
      return const Cmd(CmdType.fact);
    if (_has(t, ['help', 'what can you do', 'commands']))
      return const Cmd(CmdType.help);

    String? open;
    if (_has(t, ['math', 'maths', 'numbers', 'add'])) {
      open = 'math';
    } else if (_has(t, ['science', 'quiz'])) {
      open = 'science';
    } else if (_has(t, [
      'language',
      'languages',
      'french',
      'spanish',
      'arabic',
    ])) {
      open = 'language';
    } else if (_has(t, ['counting', 'count'])) {
      open = 'counting';
    } else if (_has(t, ['clock', 'time'])) {
      open = 'clock';
    } else if (_has(t, ['spelling', 'spelling bee'])) {
      open = 'spelling';
    } else if (_has(t, ['memory', 'cards'])) {
      open = 'memory';
    } else if (_has(t, ['echo', 'parrot'])) {
      open = 'echo';
    } else if (_has(t, ['shop', 'store'])) {
      open = 'shop';
    } else if (_has(t, ['trophies', 'trophy', 'achievements'])) {
      open = 'trophies';
    }
    if (open != null &&
        _has(t, [
          'open',
          'play',
          "let's",
          'lets',
          'start',
          'go to',
          'show',
          'i want',
          'want to',
          'take me',
        ])) {
      return Cmd(CmdType.open, open);
    }

    final s = _say.firstMatch(t);
    if (s != null) return Cmd(CmdType.say, s.group(1)!);

    if (_has(t, [
      'hello',
      'hi',
      'hey',
      'hey mimo',
      'salam',
      'bonjour',
      'hola',
      'good morning',
      'wake up',
      'marhaba',
    ])) {
      return const Cmd(CmdType.wave);
    }
    // Classic Talking-Tom behavior: anything else gets repeated back in a funny voice.
    return Cmd(CmdType.say, raw.trim());
  }

  static const helpText =
      'You can ask me to tell a joke, sing a song, dance, tell a riddle, or read a story. '
      'Ask me math like seven times eight, ask me to spell banana, or ask how do you say dog in French. '
      'Say open spelling to play a game, or say goodnight to put me to bed!';
}
