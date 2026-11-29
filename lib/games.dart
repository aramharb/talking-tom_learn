import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'content.dart';
import 'data.dart';
import 'group_banner.dart';
import 'mimo_cat.dart';
import 'widgets.dart';

// ===================================================================================
// Spelling Bee: the cat describes a word, the child types it into the blanks.
// ===================================================================================
class SpellingScreen extends StatefulWidget {
  final AppCtx app;
  const SpellingScreen(this.app, {super.key});
  @override
  State<SpellingScreen> createState() => _SpellingScreenState();
}

class _SpellingScreenState extends State<SpellingScreen> {
  AppCtx get app => widget.app;
  final TextEditingController _ctl = TextEditingController();
  final FocusNode _focus = FocusNode();
  late List<SpellData> words;
  int group = 0;
  int? lastGroup, earned;

  /// What has been typed so far (lower case). The blanks above fill in as it grows.
  String typed = '';
  int idx = 0, score = 0, reactKey = 0, misses = 0, hints = 0;
  bool solved = false, wrong = false, failedOnce = false;
  Mood mood = Mood.normal;

  /// The words already spelled, so a swipe back shows them as they were left.
  final Set<int> _solvedWords = {};
  bool _finished = false;

  bool get done => idx >= words.length;
  SpellData? get w => done ? null : words[idx];

  /// The cat describes the thing instead of showing the word.
  String _clue(SpellData d) => kSpellClues[d.word] ?? 'It starts with ${d.word[0].toUpperCase()}.';

  @override
  void initState() {
    super.initState();
    _newRound();
  }

  @override
  void dispose() {
    _ctl.dispose();
    _focus.dispose();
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
    _solvedWords.clear();
    _finished = false;
    _setupWord();
  }

  /// A word that was spelled before: shown finished, without speaking or asking again.
  void _showSolved() {
    final cur = w;
    typed = cur?.word ?? '';
    _ctl.text = typed;
    solved = true;
    wrong = false;
    failedOnce = false;
    misses = 0;
    hints = 0;
  }

  void _setupWord() {
    typed = '';
    _ctl.clear();
    solved = false;
    wrong = false;
    failedOnce = false;
    misses = 0;
    hints = 0;
    final cur = w;
    if (cur != null) {
      scheduleMicrotask(() {
        if (!mounted) return;
        app.voice.say('Here is a clue. ${_clue(cur)} Can you spell it?');
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !solved) _focus.requestFocus();
        });
      });
    }
  }

  void _onTyped(String value) {
    final cur = w;
    if (cur == null || solved || wrong) return;
    final guess = value.toLowerCase();
    setState(() => typed = guess);
    if (guess.length < cur.word.length) return;
    if (guess == cur.word) {
      app.game.recordAnswer(Subject.spelling, true);
      _focus.unfocus();
      _solvedWords.add(idx);
      setState(() {
        solved = true;
        if (!failedOnce) score++;
        mood = Mood.happy;
        reactKey++;
      });
      app.voice.say('${cur.word.split('').join(', ')}. ${cur.word}! ${Content.pick(Content.praise)}');
    } else {
      app.game.recordAnswer(Subject.spelling, false);
      misses++;
      setState(() {
        wrong = true;
        failedOnce = true;
        mood = Mood.sad;
        reactKey++;
      });
      app.voice.say("Hmm, that's not it. Try again!");
      Future.delayed(const Duration(milliseconds: 800), () {
        if (!mounted) return;
        setState(() {
          typed = '';
          wrong = false;
          mood = Mood.normal;
        });
        _ctl.clear();
        _focus.requestFocus();
        // after two wrong tries the cat helps with the first letter
        if (misses >= 2 && hints == 0) _hint();
      });
    }
  }

  void _setTyped(String value) {
    _ctl.value = TextEditingValue(text: value, selection: TextSelection.collapsed(offset: value.length));
    _onTyped(value);
  }

  /// The first hint is free: the first letter. Each one after that costs two coins and gives the
  /// next letter.
  void _hint() {
    final cur = w;
    if (cur == null || solved || wrong) return;
    final word = cur.word;
    if (hints == 0) {
      hints++;
      failedOnce = true;
      app.voice.say('It starts with ${word[0].toUpperCase()}.');
      _setTyped(word[0]);
      return;
    }
    if (!app.game.spend(2)) {
      app.voice.say('You need two coins for another hint.');
      return;
    }
    hints++;
    failedOnce = true;
    var right = 0; // how many letters typed so far are correct
    while (right < typed.length && right < word.length && typed[right] == word[right]) {
      right++;
    }
    final next = word.substring(0, (right + 1).clamp(1, word.length));
    app.voice.say('The next letter is ${next[next.length - 1].toUpperCase()}.');
    _setTyped(next);
  }

  /// Swipe left: back to the word before, shown spelled.
  void _prev() {
    if (idx == 0) return;
    app.voice.stop();
    _focus.unfocus();
    setState(() {
      idx--;
      mood = Mood.normal;
      _showSolved();
    });
  }

  /// Swipe right: on to the next word, once this one is spelled.
  void _swipeNext() {
    if (done || !solved) return;
    app.voice.stop();
    _next();
  }

  void _swiped(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (v < -300) {
      _prev();
    } else if (v > 300) {
      _swipeNext();
    }
  }

  void _next() {
    setState(() {
      idx++;
      if (_solvedWords.contains(idx) && !done) {
        _showSolved();
      } else {
        _setupWord();
      }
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
      app.voice.say('Spelling finished! You spelled $score words on the first try!');
    }
  }

  @override
  Widget build(BuildContext context) {
    // swipe left: the word before; swipe right: the next one (once this one is spelled)
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: _swiped,
      child: _screen(),
    );
  }

  Widget _screen() {
    final cur = w;
    return ScreenScaffold('Spelling Bee', '🔤', app, [
      MimoTalk(app, mood, reactKey: reactKey),
      const SizedBox(height: 8),
      GroupBanner(app.game, Subject.spelling, group),
      const SizedBox(height: 8),
      if (cur != null) ...[
        Row(children: [
          Text('Word ${idx + 1}/${words.length}', style: const TextStyle(fontSize: 13, color: kInk)),
          const SizedBox(width: 8),
          Expanded(child: ProgressBar(idx / words.length, kOrange)),
        ]),
        const SizedBox(height: 8),
        Material(
          color: Colors.white,
          elevation: 3,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              // the picture would give the word away, so it only shows once the word is spelled
              Text(solved ? cur.emoji : '❓', style: const TextStyle(fontSize: 72)),
              const SizedBox(height: 4),
              Text(_clue(cur),
                  key: const ValueKey('spell-clue'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: kInk)),
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [
                for (var i = 0; i < cur.word.length; i++)
                  // the orange line under an empty blank is drawn as a bar, not a bottom border:
                  // Flutter cannot paint a one-sided border with rounded corners (it throws)
                  Container(
                    key: ValueKey('blank-$i'),
                    width: 40,
                    height: 46,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: solved ? kMint : (wrong ? kRose : const Color(0xFFFFF3E0)),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(children: [
                      Expanded(
                        child: Center(
                          child: Text(i < typed.length ? typed[i].toUpperCase() : '',
                              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: kInk)),
                        ),
                      ),
                      if (i >= typed.length) Container(height: 4, color: kOrange),
                    ]),
                  ),
              ]),
              const SizedBox(height: 10),
              TextField(
                key: const ValueKey('spell-input'),
                controller: _ctl,
                focusNode: _focus,
                enabled: !solved && !wrong,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.characters,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, letterSpacing: 6, fontWeight: FontWeight.bold, color: kInk),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[a-zA-Z]')),
                  LengthLimitingTextInputFormatter(cur.word.length),
                ],
                decoration: const InputDecoration(hintText: 'Type the word', border: OutlineInputBorder()),
                onChanged: _onTyped,
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                MChip('🔁 Hear the clue', onTap: () => app.voice.say(_clue(cur))),
                MChip(hints == 0 ? '💡 Hint' : '💡 Hint (2 🪙)', onTap: _hint),
              ]),
            ]),
          ),
        ),
        if (solved) ...[
          const SizedBox(height: 12),
          BigButton(idx == words.length - 1 ? 'Finish 🏁' : 'Next word ▶', _next),
        ],
      ] else ...[
        Material(
          color: Colors.white,
          elevation: 3,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Text(score == words.length ? '🏆' : '🐝', style: const TextStyle(fontSize: 56)),
              Text('$score / ${words.length} on the first try',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kInk)),
              if (earned != null)
                Text('Group ${group + 1} saved: ${'⭐' * earned!}${'☆' * (3 - earned!)}',
                    style: const TextStyle(fontSize: 14, color: kInk)),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        BigButton('Next random group 🎲', () => setState(_newRound)),
        const SizedBox(height: 8),
        BigButton('Back home 🏠', () => Navigator.of(context).maybePop(), color: kTeal),
      ],
    ]);
  }
}

// ===================================================================================
// Memory Match: match each picture with its word in the language you're learning.
// ===================================================================================
class MemoryScreen extends StatefulWidget {
  final AppCtx app;
  const MemoryScreen(this.app, {super.key});
  @override
  State<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends State<MemoryScreen> {
  AppCtx get app => widget.app;
  late String lang = app.game.targetLang;
  late List<MemoryCard> cards;
  int group = 0;
  int? lastGroup, earned;
  final List<int> up = [];
  final Set<int> matched = {};
  int moves = 0, reactKey = 0;
  bool locked = false;
  Mood mood = Mood.normal;

  @override
  void initState() {
    super.initState();
    _newRound();
  }

  void _newRound() {
    group = app.game.pickGroup(Subject.memory, not: lastGroup);
    lastGroup = group;
    earned = null;
    cards = Content.memoryGroup(group, lang, band: app.game.ageBand);
    up.clear();
    matched.clear();
    moves = 0;
    locked = false;
    mood = Mood.normal;
  }

  void _flip(int i) {
    if (locked || up.contains(i) || matched.contains(i)) return;
    final c = cards[i];
    app.voice.say(c.speakText, lang: c.speakLang);
    setState(() => up.add(i));
    if (up.length == 2) {
      moves++;
      final a = cards[up[0]], b = cards[up[1]];
      if (a.pair == b.pair) {
        setState(() {
          matched.addAll(up);
          up.clear();
          mood = Mood.happy;
          reactKey++;
        });
        if (matched.length == cards.length) {
          app.game.winMemory();
          // few moves = more stars: 3 for a near-perfect game, 2 for a good one, 1 for finishing
          final pairs = cards.length ~/ 2;
          earned = app.game.saveStars(Subject.memory, group, moves <= pairs * 1.6 ? 3 : (moves <= pairs * 2.6 ? 2 : 1));
          app.voice.say('You matched them all in $moves moves! Amazing!');
        }
      } else {
        setState(() {
          locked = true;
          mood = Mood.think;
        });
        Future.delayed(const Duration(milliseconds: 1000), () {
          if (!mounted) return;
          setState(() {
            up.clear();
            locked = false;
            mood = Mood.normal;
          });
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const cols = 4;
    final won = matched.length == cards.length;
    return ScreenScaffold('Memory Match', '🧠', app, [
      LangChips(lang, const ['en', 'fr', 'es', 'ar'], (l) {
        if (l != 'en') app.game.update(() => app.game.targetLang = l);
        setState(() {
          lang = l;
          _newRound();
        });
      }),
      MimoTalk(app, mood, reactKey: reactKey, hint: 'Match each picture with its word!'),
      VoiceWarning(app),
      GroupBanner(app.game, Subject.memory, group),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text('Moves: $moves   ·   Pairs: ${matched.length ~/ 2}/${cards.length ~/ 2}',
            style: const TextStyle(fontSize: 14, color: kInk)),
      ),
      for (var r = 0; r < cards.length; r += cols)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            for (var i = r; i < r + cols; i++) ...[
              if (i > r) const SizedBox(width: 8),
              Expanded(
                child: i < cards.length ? _card(i) : const SizedBox.shrink(),
              ),
            ],
          ]),
        ),
      if (won) ...[
        const SizedBox(height: 12),
        Text('🎉 You won! +10 🪙${earned == null ? '' : '   Group ${group + 1} saved: ${'⭐' * earned!}${'☆' * (3 - earned!)}'}',
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kInk)),
        const SizedBox(height: 8),
        BigButton('Next random group 🎲', () => setState(_newRound)),
      ],
    ]);
  }

  Widget _card(int i) {
    final c = cards[i];
    final shown = up.contains(i) || matched.contains(i);
    return AspectRatio(
      aspectRatio: 0.8,
      child: Material(
        color: matched.contains(i) ? kMint : (shown ? Colors.white : kOrange),
        elevation: 3,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _flip(i),
          child: Center(
            child: shown
                ? Text(c.face,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: c.isText ? 15 : 32, fontWeight: FontWeight.bold, color: kInk))
                : const Text('❓', style: TextStyle(fontSize: 28)),
          ),
        ),
      ),
    );
  }
}
