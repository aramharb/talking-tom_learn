import 'dart:math';

import 'content.dart';
import 'data.dart';
import 'question_banks.dart';
import 'question_banks_a.dart';
import 'question_banks_b.dart';
import 'question_banks_c.dart';
import 'question_banks_d.dart';
import 'question_banks_e.dart';

/// Question makers for the character topics (animals, geometry, memory flashes, rhymes...).
class TopicRounds {
  static Random _r = Random();

  /// The random source used by every maker. A group sets its own seeded one, so a group always has
  /// the same questions (see [Content.groupRound]).
  // ignore: unnecessary_getters_setters
  static Random get rng => _r;
  // ignore: unnecessary_getters_setters
  static set rng(Random r) => _r = r;

  static final _banks = <Subject, List<List<String>>>{
    Subject.animals: [...kAnimals, ...kAnimals2, ...kAnimals3],
    Subject.plants: [...kPlants, ...kPlants2, ...kPlants3],
    Subject.chemistry: [...kChemistry, ...kChemistry2, ...kChemistry3],
    Subject.space: [...kSpace, ...kSpace2, ...kSpace3],
    Subject.body: [...kBody, ...kBody2, ...kBody3],
    Subject.geometry: [...kGeometry, ...kGeometry2, ...kGeometry3],
    Subject.teasers: [...kTeasers, ...kTeasers2, ...kTeasers3],
    Subject.landmarks: [...kLandmarks, ...kLandmarks2, ...kLandmarks3],
    Subject.traditions: [...kTraditions, ...kTraditions2, ...kTraditions3],
    Subject.atlas: [...kContinents, ...kContinents2, ...kContinents3],
    Subject.sentences: [...kSentences, ...kSentences2, ...kSentences3],
    Subject.colorLab: [...kColorLab, ...kColorLab2, ...kColorLab3],
    Subject.artists: [...kArt, ...kArt2, ...kArt3],
    Subject.symmetry: [...kSymmetry, ...kSymmetry2, ...kSymmetry3],
    Subject.grammar: [...kGrammar, ...kGrammar2, ...kGrammar3],
    Subject.football: [...kFootball, ...kFootball3],
    Subject.rules: [...kFootRules, ...kFootRules3],
    Subject.worldCup: [...kWorldCup, ...kWorldCup3],
    Subject.legends: [...kLegends, ...kLegends3],
  };

  /// Every question of a topic that comes from a written bank (empty for the made-up topics).
  static List<List<String>> bank(Subject s) => _banks[s] ?? const [];

  static bool hasBank(Subject s) => _banks.containsKey(s);

  /// How many questions one group of a banked topic holds.
  static const groupSize = 5;

  /// Group [g] of a banked topic: its own fixed set of questions. The bank is put in a fixed
  /// shuffled order (the same for everyone) and cut into groups, so easy and hard questions are
  /// mixed and no question appears in two groups while the bank is big enough.
  static List<Question> group(Subject s, int g, {int? band}) {
    final rows = _banks[s]!;
    final order = List<int>.generate(rows.length, (i) => i)
      ..shuffle(Random(s.index * 31 + 7));
    return [
      for (var i = 0; i < groupSize; i++)
        fromRow(rows[order[(g * groupSize + i) % rows.length]],
            choices: band == null ? 4 :
                (Content.levelOf(g) + band + 1).clamp(2, 4)),
    ];
  }

  /// True when [s] is made by this class.
  static bool handles(Subject s) =>
      _banks.containsKey(s) || _makers.containsKey(s);

  static List<Question> round(Subject s, int difficulty, {int n = 8}) {
    final bank = _banks[s];
    if (bank != null) {
      final rows = List<List<String>>.of(bank)..shuffle(_r);
      return [for (final row in rows.take(n)) fromRow(row)];
    }
    final make = _makers[s]!;
    final out = <Question>[];
    var tries = 0;
    while (out.length < n && tries < 200) {
      tries++;
      final q = make(difficulty);
      // (some topics ask the same thing every time, so the answers must count too)
      String key(Question x) =>
          '${x.prompt}|${x.big}|${x.flash}|${([...x.options]..sort()).join(',')}';
      if (!out.any((o) => key(o) == key(q))) out.add(q);
    }
    return out;
  }

  /// [question, right, wrong, wrong, wrong, explanation, picture]
  static Question fromRow(List<String> p, {int choices = 4}) {
    final wrong = [p[2], p[3], p[4]]..shuffle(_r);
    final opts = [p[1], ...wrong.take(choices - 1)]..shuffle(_r);
    return Question(
      prompt: p[0],
      speak: p[0].replaceAll('___', 'blank'),
      options: opts,
      answer: opts.indexOf(p[1]),
      explain: p[5],
      big: p.length > 6 ? p[6] : '',
    );
  }

  static Question _build(
    String prompt,
    String right,
    List<String> wrong,
    String explain, {
    String big = '',
    String flash = '',
    int flashSecs = 4,
    String? speak,
    MathLesson? lesson,
  }) {
    final opts = <String>[
      right,
      ...wrong.where((w) => w != right).toSet().take(3),
    ]..shuffle(_r);
    return Question(
      prompt: prompt,
      speak: speak ?? prompt,
      options: opts,
      answer: opts.indexOf(right),
      explain: explain,
      big: big,
      flash: flash,
      flashSecs: flashSecs,
      lesson: lesson,
    );
  }

  static final _makers = <Subject, Question Function(int)>{
    Subject.bigMath: _bigMath,
    Subject.flags: _flag,
    Subject.opposites: _opposite,
    Subject.rhymes: _rhyme,
    Subject.patterns: _pattern,
    Subject.numberRecall: _numberRecall,
    Subject.missing: _missing,
    Subject.wordRecall: _wordRecall,
    Subject.oddOne: _oddOne,
    Subject.missingLetter: _missingLetter,
    Subject.abcOrder: _abcOrder,
    Subject.wordMatch: _wordMatch,
  };

  static T _pick<T>(List<T> l) => l[_r.nextInt(l.length)];

  static List<String> _numbers(int right, int spread) {
    final s = <int>{right};
    var guard = 0;
    while (s.length < 4 && guard++ < 200) {
      final c = right + _r.nextInt(spread * 2 + 1) - spread;
      if (c >= 0) s.add(c);
    }
    var k = 1;
    while (s.length < 4) {
      s.add(right + k++);
    }
    return s.map((e) => '$e').toList();
  }

  // ---------------------------------------------------------------- big math
  static Question _bigMath(int d) {
    switch (_r.nextInt(6)) {
      case 0: // division
        final b = 2 + _r.nextInt(d >= 3 ? 10 : 6);
        final a = b * (2 + _r.nextInt(d >= 3 ? 11 : 7));
        return _build(
          '$a ÷ $b = ?',
          '${a ~/ b}',
          _numbers(a ~/ b, 4),
          '$b times ${a ~/ b} is $a, so $a ÷ $b = ${a ~/ b}.',
          big: '➗',
          speak: '$a divided by $b',
          lesson: MathLesson.div(a, b),
        );
      case 1: // multiplication
        final a = 3 + _r.nextInt(d >= 3 ? 10 : 7),
            b = 3 + _r.nextInt(d >= 3 ? 10 : 7);
        return _build(
          '$a × $b = ?',
          '${a * b}',
          _numbers(a * b, 6),
          '$a groups of $b make ${a * b}.',
          big: '✖️',
          speak: '$a times $b',
          lesson: MathLesson.mul(a, b),
        );
      case 2: // two-digit addition
        final a = 20 + _r.nextInt(70), b = 11 + _r.nextInt(60);
        return _build(
          '$a + $b = ?',
          '${a + b}',
          _numbers(a + b, 10),
          'Add the ones, then the tens: ${a + b}.',
          big: '➕',
          speak: '$a plus $b',
          lesson: MathLesson.add(a, b),
        );
      case 3: // two-digit subtraction
        final a = 50 + _r.nextInt(50), b = 11 + _r.nextInt(39);
        return _build(
          '$a − $b = ?',
          '${a - b}',
          _numbers(a - b, 10),
          '$a take away $b leaves ${a - b}.',
          big: '➖',
          speak: '$a minus $b',
          lesson: MathLesson.sub(a, b),
        );
      case 4: // half / double / fractions
        final n = 2 * (3 + _r.nextInt(20));
        if (_r.nextBool()) {
          return _build(
            'What is half of $n?',
            '${n ~/ 2}',
            _numbers(n ~/ 2, 5),
            'Half means share between two: ${n ~/ 2}.',
            big: '½',
            lesson: MathLesson.halfOrDouble(n, half: true),
          );
        }
        return _build(
          'What is double $n?',
          '${n * 2}',
          _numbers(n * 2, 8),
          'Double means two times: ${n * 2}.',
          big: '2️⃣',
          lesson: MathLesson.halfOrDouble(n, half: false),
        );
      default: // missing number
        final b = 2 + _r.nextInt(8), x = 2 + _r.nextInt(9);
        return _build(
          '$b × ? = ${b * x}',
          '$x',
          _numbers(x, 3),
          'Because $b × $x = ${b * x}.',
          big: '❓',
          speak: '$b times what makes ${b * x}',
          lesson: MathLesson.div(b * x, b, missing: true),
        );
    }
  }

  // ---------------------------------------------------------------- flags
  static const _flags = [
    ['🇫🇷', 'France'],
    ['🇪🇸', 'Spain'],
    ['🇮🇹', 'Italy'],
    ['🇩🇪', 'Germany'],
    ['🇬🇧', 'United Kingdom'],
    ['🇧🇷', 'Brazil'],
    ['🇯🇵', 'Japan'],
    ['🇨🇳', 'China'],
    ['🇮🇳', 'India'],
    ['🇪🇬', 'Egypt'],
    ['🇲🇦', 'Morocco'],
    ['🇸🇦', 'Saudi Arabia'],
    ['🇺🇸', 'USA'],
    ['🇨🇦', 'Canada'],
    ['🇲🇽', 'Mexico'],
    ['🇦🇷', 'Argentina'],
    ['🇹🇷', 'Turkey'],
    ['🇰🇷', 'South Korea'],
    ['🇦🇺', 'Australia'],
    ['🇿🇦', 'South Africa'],
    ['🇩🇿', 'Algeria'],
    ['🇹🇳', 'Tunisia'],
    ['🇵🇹', 'Portugal'],
    ['🇬🇷', 'Greece'],
    ['🇳🇬', 'Nigeria'],
    ['🇰🇪', 'Kenya'],
    ['🇸🇪', 'Sweden'],
    ['🇳🇴', 'Norway'],
    ['🇳🇱', 'Netherlands'],
    ['🇨🇭', 'Switzerland'],
    ['🇵🇱', 'Poland'],
    ['🇮🇪', 'Ireland'],
    ['🇮🇩', 'Indonesia'],
    ['🇱🇧', 'Lebanon'],
    ['🇯🇴', 'Jordan'],
    ['🇸🇳', 'Senegal'],
  ];

  static Question _flag(int d) {
    final f = _pick(_flags);
    final wrong = _flags.where((o) => o[1] != f[1]).map((o) => o[1]).toList()
      ..shuffle(_r);
    return _build(
      'Which country has this flag?',
      f[1],
      wrong.take(3).toList(),
      'This is the flag of ${f[1]}.',
      big: f[0],
    );
  }

  // ---------------------------------------------------------------- opposites
  static const _opposites = [
    ['hot', 'cold'],
    ['big', 'small'],
    ['up', 'down'],
    ['happy', 'sad'],
    ['fast', 'slow'],
    ['day', 'night'],
    ['open', 'closed'],
    ['full', 'empty'],
    ['old', 'new'],
    ['tall', 'short'],
    ['hard', 'soft'],
    ['light', 'dark'],
    ['wet', 'dry'],
    ['clean', 'dirty'],
    ['early', 'late'],
    ['near', 'far'],
    ['loud', 'quiet'],
    ['heavy', 'light weight'],
    ['young', 'old'],
    ['strong', 'weak'],
    ['love', 'hate'],
    ['in', 'out'],
    ['empty', 'full'],
    ['sweet', 'sour'],
    ['rich', 'poor'],
    ['inside', 'outside'],
    ['top', 'bottom'],
    ['push', 'pull'],
    ['laugh', 'cry'],
    ['brave', 'scared'],
    ['win', 'lose'],
    ['smooth', 'rough'],
    ['thick', 'thin'],
    ['begin', 'end'],
    ['buy', 'sell'],
    ['always', 'never'],
  ];

  static Question _opposite(int d) {
    final pair = _pick(_opposites);
    final flip = _r.nextBool();
    final word = flip ? pair[1] : pair[0], right = flip ? pair[0] : pair[1];
    final wrong =
        _opposites
            .expand((p) => p)
            .where((w) => w != word && w != right)
            .toSet()
            .toList()
          ..shuffle(_r);
    return _build(
      'What is the opposite of "$word"?',
      right,
      wrong.take(3).toList(),
      '"$word" and "$right" are opposites.',
      big: '↔️',
    );
  }

  // ---------------------------------------------------------------- rhymes
  static const _rhymes = [
    ['cat', 'hat', 'bat', 'mat'],
    ['dog', 'log', 'frog', 'fog'],
    ['sun', 'run', 'fun', 'bun'],
    ['star', 'car', 'jar', 'far'],
    ['bee', 'tree', 'see', 'key'],
    ['moon', 'spoon', 'soon', 'noon'],
    ['cake', 'lake', 'snake', 'bake'],
    ['ball', 'wall', 'tall', 'fall'],
    ['night', 'light', 'kite', 'bright'],
    ['boat', 'coat', 'goat', 'float'],
    ['rain', 'train', 'plane', 'brain'],
    ['fish', 'dish', 'wish'],
    ['bear', 'chair', 'hair', 'pear'],
    ['book', 'cook', 'look', 'hook'],
    ['king', 'ring', 'sing', 'wing'],
    ['pen', 'ten', 'hen', 'men'],
    ['bed', 'red', 'head', 'sled'],
    ['hop', 'top', 'stop', 'shop'],
    ['mail', 'tail', 'snail', 'nail'],
    ['bug', 'hug', 'mug', 'rug'],
    ['sock', 'clock', 'rock', 'block'],
    ['hand', 'sand', 'band', 'land'],
    ['bell', 'shell', 'well', 'tell'],
    ['ship', 'lip', 'chip', 'trip'],
  ];

  static Question _rhyme(int d) {
    final g = _pick(_rhymes);
    final ws = List<String>.of(g)..shuffle(_r);
    final word = ws.first, right = ws[1];
    final wrong = _rhymes.where((o) => o != g).map((o) => _pick(o)).toList()
      ..shuffle(_r);
    return _build(
      'Which word rhymes with "$word"?',
      right,
      wrong.take(3).toList(),
      '"$word" and "$right" end with the same sound.',
      big: '🎵',
    );
  }

  // ---------------------------------------------------------------- patterns
  static const _shapes = [
    '🔴',
    '🔵',
    '🟢',
    '🟡',
    '🟣',
    '⭐',
    '🍎',
    '🐟',
    '🌸',
    '🔺',
  ];

  static Question _pattern(int d) {
    final items = List<String>.of(_shapes)..shuffle(_r);
    final unit = items.take(d >= 3 ? 3 : 2).toList();
    final shown = <String>[for (var i = 0; i < 6; i++) unit[i % unit.length]];
    final next = unit[6 % unit.length];
    return _build(
      'What comes next in the pattern?',
      next,
      items.where((e) => e != next).take(3).toList(),
      'The pattern repeats ${unit.join(' ')} again and again.',
      big: '${shown.join(' ')} ❓',
    );
  }

  // ---------------------------------------------------------------- memory flashes
  static Question _numberRecall(int d) {
    // easy: 3 numbers for 6 seconds, medium: 4 for 4, hard: 6 numbers for only 3 seconds
    final level = d.clamp(1, 3);
    final len = const [3, 4, 6][level - 1];
    final digits = List.generate(len, (_) => _r.nextInt(10));
    final right = digits.join(' ');
    final wrong = <String>{};
    var guard = 0;
    while (wrong.length < 3 && guard++ < 100) {
      final c = List<int>.of(digits);
      c[_r.nextInt(len)] = _r.nextInt(10);
      final s = c.join(' ');
      if (s != right) wrong.add(s);
    }
    var k = 0;
    while (wrong.length < 3) {
      wrong.add('${k++} ${digits.skip(1).join(' ')}');
      wrong.remove(right);
    }
    return _build(
      'Which numbers did you see?',
      right,
      wrong.toList(),
      'The numbers were $right.',
      flash: right,
      flashSecs: const [6, 4, 3][level - 1],
      speak: 'Remember these numbers!',
    );
  }

  static const _things = [
    '🍎',
    '🐶',
    '🚗',
    '⚽',
    '🌟',
    '🎈',
    '🐟',
    '🌸',
    '🍌',
    '🚀',
    '🎸',
    '🦋',
    '🍪',
    '🐢',
    '🍉',
    '🚲',
    '🎂',
    '🐘',
    '🍕',
    '🎨',
    '🌈',
    '🦁',
    '⌚',
    '🎁',
  ];

  static Question _missing(int d) {
    final items = List<String>.of(_things)..shuffle(_r);
    final count = 4 + (d >= 3 ? 1 : 0);
    final shown = items.take(count).toList();
    final gone = shown.removeAt(_r.nextInt(count));
    final q = _build(
      'Which picture disappeared?',
      gone,
      items.skip(count).take(3).toList(),
      'The $gone was gone!',
      big: shown.join(' '),
      flash: ([...shown, gone]..shuffle(_r)).join(' '),
      flashSecs: 3 + count ~/ 2,
      speak: 'Look carefully, then tell me what disappears!',
    );
    return q;
  }

  static const _wordList = [
    'cat',
    'sun',
    'tree',
    'milk',
    'blue',
    'book',
    'frog',
    'moon',
    'ship',
    'cake',
    'lion',
    'rain',
    'star',
    'door',
    'bird',
    'fish',
    'bread',
    'apple',
    'hand',
    'shoe',
    'king',
    'pen',
    'ball',
    'bus',
    'duck',
    'rose',
  ];

  static Question _wordRecall(int d) {
    final ws = List<String>.of(_wordList)..shuffle(_r);
    final level = d.clamp(1, 3);
    final n = 2 + level; // 3, 4 or 5 words
    final seen = ws.take(n).toList();
    final right = _pick(seen);
    return _build(
      'Which word was in the list?',
      right,
      ws.skip(n).take(3).toList(),
      'The list was ${seen.join(', ')}.',
      flash: seen.join('  ·  '),
      flashSecs: const [6, 5, 4][level - 1],
      speak: 'Remember these words!',
    );
  }

  // ---------------------------------------------------------------- odd one out
  static const _groups = <String, List<String>>{
    'fruit': ['🍎', '🍌', '🍇', '🍓', '🍊'],
    'animals': ['🐶', '🐱', '🐰', '🐻', '🦁'],
    'vehicles': ['🚗', '🚌', '🚲', '✈️', '🚂'],
    'sports': ['⚽', '🏀', '🎾', '🏈', '🏐'],
    'weather': ['☀️', '🌧️', '❄️', '⛈️', '🌈'],
    'food': ['🍕', '🍔', '🌭', '🍟', '🥪'],
    'tools': ['🔨', '🔧', '🪚', '🪛', '🧰'],
    'music': ['🎸', '🥁', '🎹', '🎺', '🎻'],
    'flowers': ['🌹', '🌻', '🌷', '🌼', '🌸'],
    'sea life': ['🐟', '🐬', '🐙', '🦀', '🐳'],
    'clothes': ['👕', '👖', '🧦', '🧢', '👗'],
    'space things': ['🚀', '🌙', '⭐', '🪐', '☄️'],
    'drinks': ['🥛', '🧃', '☕', '🥤', '🍵'],
    'buildings': ['🏠', '🏫', '🏰', '🏥', '⛪'],
  };

  static Question _oddOne(int d) {
    final keys = _groups.keys.toList()..shuffle(_r);
    final a = _groups[keys[0]]!, b = _groups[keys[1]]!;
    final same = (List<String>.of(a)..shuffle(_r)).take(3).toList();
    final odd = _pick(b);
    return _build(
      'Which one does not belong?',
      odd,
      same,
      'The others are all ${keys[0]}. The $odd is ${keys[1]}.',
      big: '🤔',
    );
  }

  // ---------------------------------------------------------------- letters
  static Question _missingLetter(int d) {
    final w = _pick(
      kSpellWords
          .where((w) => w.word.length >= 3 && w.word.length <= 6)
          .toList(),
    );
    final word = w.word.toLowerCase();
    final i = _r.nextInt(word.length);
    final right = word[i];
    const abc = 'abcdefghijklmnopqrstuvwxyz';
    final wrong = (abc.split('').where((c) => c != right).toList()..shuffle(_r))
        .take(3)
        .toList();
    final shown = [for (var k = 0; k < word.length; k++) k == i ? '_' : word[k]]
        .join(' ');
    return _build(
      'Fill the gap:  $shown',
      right,
      wrong,
      'It spells "$word".',
      big: w.emoji,
      speak: 'Which letter is missing?',
    );
  }

  static Question _abcOrder(int d) {
    const abc = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    if (_r.nextBool()) {
      final i = _r.nextInt(24);
      final right = abc[i + 1];
      final wrong =
          (abc.split('').where((c) => c != right && c != abc[i]).toList()
                ..shuffle(_r))
              .take(3)
              .toList();
      return _build(
        'Which letter comes right after ${abc[i]}?',
        right,
        wrong,
        '${abc[i]} then $right.',
        big: '🔤',
      );
    }
    final pick = (abc.split('')..shuffle(_r)).take(4).toList();
    final right = (List<String>.of(pick)..sort()).first;
    return _build(
      'Which letter comes FIRST in the alphabet?',
      right,
      pick.where((c) => c != right).toList(),
      '$right comes before the others in A B C...',
      big: '🔤',
    );
  }

  static Question _wordMatch(int d) {
    final w = _pick(kVocab);
    final wrong =
        (kVocab.where((o) => o.en != w.en).map((o) => o.en).toList()
              ..shuffle(_r))
            .take(3)
            .toList();
    return _build(
      'Which word matches the picture?',
      w.en,
      wrong,
      'This is a ${w.en}.',
      big: w.emoji,
    );
  }
}
