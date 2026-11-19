import 'dart:math';

import 'voice.dart';

/// One piece of speech: some words at a pitch and speed.
class Utterance {
  final String text;
  final double pitch, rate;
  const Utterance(this.text, this.pitch, this.rate);
}

/// A silly way of repeating what someone said. Each one changes the words, the pitch, the speed
/// or all three.
class FunnyVoice {
  final String id, name, emoji;
  final List<Utterance> Function(String heard) plan;
  const FunnyVoice(this.id, this.name, this.emoji, this.plan);
}

List<String> _words(String text, [int max = 8]) =>
    text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(max).toList();

/// "hello" becomes "helloooo": the last vowel of every word is stretched.
String _stretch(String text) => _words(text, 12)
    .map(
      (w) => w.replaceAllMapped(
        RegExp(r'([aeiou])([^aeiou]*)$', caseSensitive: false),
        (m) => '${m[1]! * 4}${m[2]}',
      ),
    )
    .join(' ');

/// "really little" becomes "weawwy wittwe".
String _baby(String text) => text.toLowerCase().replaceAll(RegExp('[rl]'), 'w');

class FunnyEcho {
  FunnyEcho([Random? rnd]) : _rnd = rnd ?? Random();
  final Random _rnd;
  final List<String> _recent = [];

  static final all = <FunnyVoice>[
    FunnyVoice(
      'squeaky',
      'Squeaky mouse',
      '🐭',
      (h) => [Utterance(h, 2.0, 1.5)],
    ),
    FunnyVoice('giant', 'Giant', '🦣', (h) => [Utterance(h, 0.5, 0.5)]),
    FunnyVoice(
      'robot',
      'Robot',
      '🤖',
      (h) => [
        const Utterance('Beep boop.', 0.8, 0.6),
        for (final w in _words(h)) Utterance(w, 0.7, 0.45),
      ],
    ),
    FunnyVoice(
      'opera',
      'Opera singer',
      '🎭',
      (h) => [Utterance(_stretch(h), 1.6, 0.5)],
    ),
    FunnyVoice(
      'whisper',
      'Secret agent',
      '🤫',
      (h) => [Utterance('Psst. $h', 0.9, 0.55)],
    ),
    FunnyVoice('baby', 'Baby', '👶', (h) => [Utterance(_baby(h), 2.0, 0.75)]),
    FunnyVoice('cave', 'Echo cave', '⛰️', (h) {
      final last = _words(h, 40).last;
      return [
        Utterance(h, 1.1, 0.9),
        Utterance(last, 0.9, 0.8),
        Utterance(last, 0.75, 0.7),
        Utterance(last, 0.6, 0.6),
      ];
    }),
    FunnyVoice('song', 'Singing', '🎵', (h) {
      final w = _words(h);
      return [
        for (var i = 0; i < w.length; i++)
          Utterance(w[i], 1.25 + 0.5 * sin(i * 1.3), 0.7),
      ];
    }),
    FunnyVoice(
      'hyper',
      'Hyper',
      '⚡',
      (h) => [Utterance(h, 1.8, 1.9), Utterance(h, 1.8, 1.9)],
    ),
    FunnyVoice('slow', 'Slow motion', '🐌', (h) => [Utterance(h, 0.6, 0.3)]),
    FunnyVoice(
      'alien',
      'Alien',
      '👽',
      (h) => [
        Utterance(h, 1.9, 0.5),
        const Utterance('Bleep bloop.', 1.9, 0.5),
      ],
    ),
  ];

  /// A random style, never one of the last three that were used, so it sounds new every time.
  FunnyVoice pick() {
    final choices = [
      for (final v in all)
        if (!_recent.contains(v.id)) v,
    ];
    final v = choices[_rnd.nextInt(choices.length)];
    _recent.add(v.id);
    if (_recent.length > 3) _recent.removeAt(0);
    return v;
  }

  /// Repeats [heard] in a new funny style. [alive] can cancel it part way. Returns the style used.
  /// [lang] is the language the words were spoken in, so they are repeated with a matching voice.
  Future<FunnyVoice> say(
    Voice voice,
    String heard, {
    void Function(FunnyVoice voice)? onPick,
    bool Function()? alive,
    String lang = 'en',
  }) async {
    final v = pick();
    onPick?.call(v);
    // a different voice installed on the phone each time makes it sound even more different
    final engine = _rnd.nextInt(4);
    final clean = heard.trim();
    if (clean.isEmpty) return v;
    for (final u in v.plan(clean)) {
      if (alive != null && !alive()) break;
      await voice.sayWait(
        u.text,
        lang: lang,
        pitch: u.pitch,
        rate: u.rate,
        caption: clean,
        engine: engine,
      );
    }
    return v;
  }
}
