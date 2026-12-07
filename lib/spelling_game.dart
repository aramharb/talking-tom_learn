import 'dart:async';

import 'package:flutter/material.dart';

import 'content.dart';
import 'data.dart';
import 'group_banner.dart';
import 'howto.dart';
import 'mimo_cat.dart';
import 'widgets.dart';

// ===================================================================================
// Find the word by picture. A big picture is shown and the child finds its word:
//   Easy   - pick the right word out of four,
//   Medium - build the word from letter tiles (just the right letters),
//   Hard   - build it from letter tiles with two extra letters to be careful about.
// After a wrong try a letter is given as a hint, and the word is said aloud when it is solved.
// ===================================================================================
class SpellingScreen extends StatefulWidget implements LearningScreen {
  final AppCtx app;
  const SpellingScreen(this.app, {super.key});
  @override
  State<SpellingScreen> createState() => _SpellingScreenState();
}

class _SpellingScreenState extends State<SpellingScreen> {
  AppCtx get app => widget.app;
  late List<SpellData> words;
  int group = 0;
  int? lastGroup, earned;
  int idx = 0, score = 0, reactKey = 0;
  Mood mood = Mood.normal;
  bool _finished = false;
  int _shownAt = 0;

  // the current word
  bool solved = false;
  int attempts = 0; // wrong tries on this word
  List<String> tiles = []; // the letters on offer (tiles mode)
  List<int?> slots = []; // slot -> index into [tiles]
  int hinted = 0; // how many leading letters were given as hints
  List<String> options = []; // the words on offer (choice mode)
  final Set<String> _out = {}; // wrong options already tried

  bool get done => idx >= words.length;
  SpellData? get w => done ? null : words[idx];

  /// 1 = choose the word, 2 = letter tiles, 3 = tiles with extra letters.
  int get level => Content.levelOf(group);

  @override
  void initState() {
    super.initState();
    _newRound();
  }

  @override
  void dispose() {
    app.voice.stop(notify: false);
    super.dispose();
  }

  void _newRound() {
    group = app.game.pickGroup(Subject.spelling, not: lastGroup);
    lastGroup = group;
    earned = null;
    words = Content.spellingGroup(group, band: app.game.ageBand);
    idx = 0;
    score = 0;
    mood = Mood.normal;
    _finished = false;
    _setupWord();
  }

  void _setupWord() {
    solved = false;
    attempts = 0;
    hinted = 0;
    _out.clear();
    _shownAt = DateTime.now().millisecondsSinceEpoch;
    final cur = w;
    if (cur == null) return;
    if (level == 1) {
      final others =
          kSpellWords
              .where(
                (s) =>
                    s.word != cur.word &&
                    (s.word.length - cur.word.length).abs() <= 1,
              )
              .toList()
            ..shuffle();
      options = [cur.word, ...others.take(3).map((s) => s.word)]..shuffle();
    } else {
      tiles = Content.tiles(cur.word, level);
      slots = List<int?>.filled(cur.word.length, null);
    }
    scheduleMicrotask(() {
      if (mounted && !solved) app.voice.say('What is this? Find the word!');
    });
  }

  // ---- wrong and right ----

  void _right() {
    final cur = w!;
    solved = true;
    final first = attempts == 0;
    if (first) score++;
    app.game.recordAnswer(Subject.spelling, first);
    final coach = app.game.coach(
      Subject.spelling,
      first,
      DateTime.now().millisecondsSinceEpoch - _shownAt,
    );
    setState(() {
      mood = Mood.happy;
      reactKey++;
    });
    // the word is said aloud, once, clearly
    app.voice.say(
      '${cur.word}! ${Content.pick(Content.praise)}${coach == null ? '' : ' $coach'}',
    );
    if (coach != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('💛 $coach'),
            duration: const Duration(seconds: 6),
          ),
        );
    }
  }

  void _wrong() {
    attempts++;
    app.game.recordAnswer(Subject.spelling, false);
    final coach = app.game.coach(
      Subject.spelling,
      false,
      DateTime.now().millisecondsSinceEpoch - _shownAt,
    );
    setState(() {
      mood = Mood.think;
      reactKey++;
    });
    final cur = w!;
    if (level == 1) {
      app.voice.say(
        attempts >= 2
            ? 'Hint! It starts with ${cur.word[0].toUpperCase()}.'
            : 'Almost! Try another one.',
      );
    } else {
      // one more letter is given for free after each wrong try
      hinted = (hinted + 1).clamp(0, cur.word.length - 1);
      _applyHints();
      app.voice.say(
        'Almost! I gave you a letter. It is ${cur.word[hinted - 1].toUpperCase()}.',
      );
    }
    if (coach != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('💛 $coach'),
            duration: const Duration(seconds: 6),
          ),
        );
    }
  }

  // ---- choose the word (easy) ----

  void _pickOption(String o) {
    if (solved || _out.contains(o)) return;
    if (o == w!.word) {
      _right();
    } else {
      _out.add(o);
      _wrong();
    }
  }

  // ---- letter tiles (medium, hard) ----

  void _applyHints() {
    final cur = w!;
    for (var i = 0; i < slots.length; i++) {
      slots[i] = null;
    }
    for (var i = 0; i < hinted; i++) {
      final t = [
        for (var k = 0; k < tiles.length; k++)
          if (tiles[k] == cur.word[i] && !slots.contains(k)) k,
      ];
      if (t.isNotEmpty) slots[i] = t.first;
    }
    setState(() {});
  }

  void _tapTile(int k) {
    if (solved || slots.contains(k)) return;
    final at = slots.indexOf(null, hinted);
    if (at < 0) return;
    setState(() => slots[at] = k);
    if (!slots.contains(null)) {
      final built = slots.map((k) => tiles[k!]).join();
      if (built == w!.word) {
        _right();
      } else {
        // let the wrong word show for a moment, then clear it and give a letter
        Future.delayed(const Duration(milliseconds: 700), () {
          if (mounted && !solved) _wrong();
        });
      }
    }
  }

  void _tapSlot(int i) {
    if (solved || i < hinted || slots[i] == null) return;
    setState(() => slots[i] = null);
  }

  void _next() {
    app.voice.stop();
    setState(() {
      idx++;
      mood = Mood.normal;
    });
    if (done) {
      if (_finished) return;
      _finished = true;
      app.game.finishRound(Subject.spelling, score, words.length);
      earned = app.game.saveGroup(Subject.spelling, group, score, words.length);
      setState(() {
        mood = Mood.happy;
        reactKey++;
      });
      app.voice.say('Well done! You found $score words on the first try!');
    } else {
      setState(_setupWord);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cur = w;
    return ScreenScaffold(
      'Find the Word',
      '🔤',
      app,
      howTo: ('spelling', HowTo.spelling),
      [
        MimoTalk(app, mood, reactKey: reactKey),
        const SizedBox(height: 8),
        GroupBanner(app.game, Subject.spelling, group),
        const SizedBox(height: 8),
        if (cur != null) ...[
          Row(
            children: [
              Text(
                'Picture ${idx + 1}/${words.length}',
                style: const TextStyle(fontSize: 13, color: kInk),
              ),
              const SizedBox(width: 8),
              Expanded(child: ProgressBar(idx / words.length, kOrange)),
            ],
          ),
          const SizedBox(height: 8),
          Material(
            color: Colors.white,
            elevation: 3,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    cur.emoji,
                    key: const ValueKey('spell-picture'),
                    style: const TextStyle(fontSize: 96),
                  ),
                  const SizedBox(height: 6),
                  if (level == 1) ..._choice(cur) else ..._tilesUi(cur),
                  if (solved)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '✅ ${cur.word.toUpperCase()}',
                        key: const ValueKey('spell-solved'),
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: kInk,
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  MChip(
                    '🔁 Hear a clue',
                    onTap: () => app.voice.say(
                      kSpellClues[cur.word] ??
                          'It starts with ${cur.word[0].toUpperCase()}.',
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (solved) ...[
            const SizedBox(height: 12),
            BigButton(
              idx == words.length - 1 ? 'Finish 🏁' : 'Next picture ▶',
              _next,
            ),
          ],
        ] else ...[
          Material(
            color: Colors.white,
            elevation: 3,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    score == words.length ? '🏆' : '🐝',
                    style: const TextStyle(fontSize: 56),
                  ),
                  Text(
                    '$score / ${words.length} on the first try',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: kInk,
                    ),
                  ),
                  if (earned != null)
                    Text(
                      'Group ${group + 1} saved: ${'⭐' * earned!}${'☆' * (3 - earned!)}',
                      style: const TextStyle(fontSize: 14, color: kInk),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          BigButton('Next random group 🎲', () => setState(_newRound)),
          const SizedBox(height: 8),
          BigButton(
            'Back home 🏠',
            () => Navigator.of(context).maybePop(),
            color: kTeal,
          ),
        ],
      ],
    );
  }

  /// Easy: four words, tap the one that goes with the picture.
  List<Widget> _choice(SpellData cur) => [
    for (var a = 0; a < options.length; a += 2)
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            for (var i = a; i < a + 2 && i < options.length; i++) ...[
              if (i > a) const SizedBox(width: 10),
              Expanded(
                child: KeyedSubtree(
                  key: ValueKey('spell-option-$i'),
                  child: OptionButton(
                    options[i],
                    solved
                        ? (options[i] == cur.word ? 1 : 3)
                        : (_out.contains(options[i]) ? 2 : 0),
                    () => _pickOption(options[i]),
                    fontSize: 22,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
  ];

  /// Medium and hard: empty boxes for the letters of the word and big letter tiles below.
  List<Widget> _tilesUi(SpellData cur) => [
    Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (var i = 0; i < cur.word.length; i++)
          InkWell(
            key: ValueKey('spell-slot-$i'),
            borderRadius: BorderRadius.circular(12),
            onTap: () => _tapSlot(i),
            child: Container(
              width: 46,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: solved
                    ? kMint
                    : (i < hinted
                          ? const Color(0xFFFFF59D)
                          : const Color(0xFFFFF3E0)),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: kOrange,
                  width: slots[i] == null ? 2 : 0,
                ),
              ),
              child: Text(
                slots[i] == null ? '' : tiles[slots[i]!].toUpperCase(),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: kInk,
                ),
              ),
            ),
          ),
      ],
    ),
    const SizedBox(height: 12),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        for (var k = 0; k < tiles.length; k++)
          Opacity(
            opacity: slots.contains(k) ? 0.25 : 1,
            child: Material(
              color: kOrange,
              elevation: slots.contains(k) ? 0 : 3,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                key: ValueKey('spell-tile-$k'),
                borderRadius: BorderRadius.circular(14),
                onTap: () => _tapTile(k),
                child: Container(
                  width: 52,
                  height: 56,
                  alignment: Alignment.center,
                  child: Text(
                    tiles[k].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  ];
}
