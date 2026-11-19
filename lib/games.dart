import 'dart:async';

import 'package:flutter/material.dart';

import 'content.dart';
import 'data.dart';
import 'group_banner.dart';
import 'mimo_cat.dart';
import 'widgets.dart';

// ===================================================================================
// Spelling Bee: Mimo says a word, the child builds it from letter tiles.
// ===================================================================================
class SpellingScreen extends StatefulWidget {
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
  List<String> tiles = [];
  final List<int> slots = [];
  int idx = 0, score = 0, reactKey = 0;
  bool solved = false, wrong = false, failedOnce = false;
  Mood mood = Mood.normal;

  bool get done => idx >= words.length;
  SpellData? get w => done ? null : words[idx];

  @override
  void initState() {
    super.initState();
    _newRound();
  }

  void _newRound() {
    group = app.game.pickGroup(Subject.spelling, not: lastGroup);
    lastGroup = group;
    earned = null;
    words = Content.spellingGroup(group);
    idx = 0;
    score = 0;
    mood = Mood.normal;
    _setupWord();
  }

  void _setupWord() {
    slots.clear();
    solved = false;
    wrong = false;
    failedOnce = false;
    tiles = w == null ? [] : Content.tiles(w!.word, Content.levelOf(group));
    final cur = w;
    if (cur != null) scheduleMicrotask(() => mounted ? app.voice.say('Spell the word: ${cur.word}') : null);
  }

  void _place(int j) {
    final cur = w;
    if (cur == null || solved || wrong || slots.contains(j) || slots.length >= cur.word.length) return;
    setState(() => slots.add(j));
    if (slots.length == cur.word.length) {
      final guess = slots.map((i) => tiles[i]).join();
      if (guess == cur.word) {
        app.game.recordAnswer(Subject.spelling, true);
        setState(() {
          solved = true;
          if (!failedOnce) score++;
          mood = Mood.happy;
          reactKey++;
        });
        app.voice.say('${cur.word.split('').join(', ')}. ${cur.word}! ${Content.pick(Content.praise)}');
      } else {
        app.game.recordAnswer(Subject.spelling, false);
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
            slots.clear();
            wrong = false;
            mood = Mood.normal;
          });
        });
      }
    }
  }

  void _hint() {
    final cur = w;
    if (cur == null || solved || wrong) return;
    if (!app.game.spend(2)) {
      app.voice.say('You need two coins for a hint.');
      return;
    }
    failedOnce = true;
    final prefixOk = List.generate(slots.length, (i) => tiles[slots[i]] == cur.word[i]).every((e) => e);
    if (!prefixOk) slots.clear();
    final next = cur.word[slots.length];
    final j = List.generate(tiles.length, (i) => i).where((i) => !slots.contains(i) && tiles[i] == next);
    if (j.isNotEmpty) _place(j.first);
  }

  void _next() {
    setState(() {
      idx++;
      _setupWord();
    });
    if (done) {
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
              Text(cur.emoji, style: const TextStyle(fontSize: 72)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [
                for (var i = 0; i < cur.word.length; i++)
                  GestureDetector(
                    onTap: (!solved && !wrong && i < slots.length) ? () => setState(() => slots.removeAt(i)) : null,
                    child: Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: solved ? kMint : (wrong ? kRose : const Color(0xFFFFF3E0)),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(i < slots.length ? tiles[slots[i]].toUpperCase() : '',
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: kInk)),
                    ),
                  ),
              ]),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                MChip('🔊 Say it', onTap: () => app.voice.say(cur.word)),
                MChip('💡 Hint (2 🪙)', onTap: _hint),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
          for (var j = 0; j < tiles.length; j++)
            GestureDetector(
              onTap: slots.contains(j) ? null : () => _place(j),
              child: Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: slots.contains(j) ? const Color(0x33FFFFFF) : kOrange,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(slots.contains(j) ? '' : tiles[j].toUpperCase(),
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white)),
              ),
            ),
        ]),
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
    cards = Content.memoryGroup(group, lang);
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
