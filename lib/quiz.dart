import 'dart:async';

import 'package:flutter/material.dart';

import 'content.dart';
import 'group_banner.dart';
import 'howto.dart';
import 'mimo_cat.dart';
import 'reminders.dart';
import 'visuals.dart';
import 'ads.dart';
import 'widgets.dart';

/// One generic multiple-choice engine used by Math, Science, Languages, Counting and Clock.
class QuizScreen extends StatefulWidget implements LearningScreen {
  final AppCtx app;
  final Subject subject;
  const QuizScreen(this.app, this.subject, {super.key});
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  AppCtx get app => widget.app;
  late String lang = app.game.targetLang;
  late List<Question> questions;
  int idx = 0, score = 0, reactKey = 0;
  int? picked;

  /// The option chosen for every question answered so far, so a swipe back shows it as it was left.
  final Map<int, int> _answers = {};

  /// The finished round is saved once, even when a swipe goes back and forward over the end.
  bool _finished = false;

  /// The group of questions being played (chosen at random), and the stars it earned.
  int group = 0;
  int? lastGroup, earned;
  Mood mood = Mood.normal;

  /// For memory questions: true once the flashed card has been hidden.
  bool flashGone = false;
  Timer? _flashTimer;

  @override
  void initState() {
    super.initState();
    _newRound();
  }

  @override
  void dispose() {
    _flashTimer?.cancel();
    super.dispose();
  }

  void _hideFlash() {
    _flashTimer?.cancel();
    if (!mounted) return;
    setState(() => flashGone = true);
  }

  void _newRound() {
    group = app.game.pickGroup(widget.subject, not: lastGroup);
    lastGroup = group;
    earned = null;
    questions = Content.groupRound(
      widget.subject,
      group,
      lang,
      band: app.game.ageBand,
    );
    idx = 0;
    score = 0;
    picked = null;
    _answers.clear();
    _finished = false;
    mood = Mood.normal;
    scheduleMicrotask(_announce);
  }

  void _announce() {
    if (!mounted || idx >= questions.length) return;
    final q = questions[idx];
    _shownAt = DateTime.now().millisecondsSinceEpoch;
    _misses = 0;
    _out.clear();
    _trickOn = false;
    _teaching = false;
    if (q.trick != null && app.game.ageBand == 0) {
      // the youngest are taught with the picture before they answer: the choices wait for it
      _teaching = true;
      if (mounted) setState(() {});
      unawaited(_announceTrick(q, idx));
      return;
    }
    _flashTimer?.cancel();
    flashGone = q.flash.isEmpty;
    if (q.flash.isNotEmpty) {
      _flashTimer = Timer(Duration(seconds: q.flashSecs), _hideFlash);
      app.voice.say(q.speak, lang: q.speakLang);
      if (mounted) setState(() {});
      return;
    }
    app.voice.say(_fullLine(q), lang: q.speakLang);
  }

  bool get done => idx >= questions.length;

  /// When the current question appeared (for the adaptive difficulty: how long an answer takes).
  int _shownAt = DateTime.now().millisecondsSinceEpoch;

  /// Wrong answers tried on the current question. After two the cat gives a hint, and a child is
  /// only shown the answer after a third wrong try.
  int _misses = 0;
  final Set<int> _out = {};

  /// The picture lesson of a math question: on screen, and whether it still holds back the choices
  /// (the youngest children are taught first, then answer). [_trickRun] restarts it.
  bool _trickOn = false, _teaching = false, _trickReveal = false;
  int _trickRun = 0;

  void _startTrick({required bool block, bool reveal = true}) {
    setState(() {
      _trickOn = true;
      _teaching = block;
      _trickReveal = reveal;
      _trickRun++;
    });
  }

  void _trickDone() {
    if (mounted && _teaching) setState(() => _teaching = false);
  }

  /// Asks the question, then teaches it with the picture before the choices appear.
  Future<void> _announceTrick(Question q, int at) async {
    await app.voice.sayWait(q.speak);
    if (!mounted || idx != at || picked != null) return;
    _startTrick(block: true, reveal: false);
  }

  /// The question and, when the choices are in English, the choices too: "Is it 4, 5, 6, or 7?"
  String _fullLine(Question q) {
    if (q.speakLang != 'en' ||
        q.options.length < 2 ||
        (q.flash.isNotEmpty && !flashGone))
      return q.speak;
    final all = q.options;
    return '${q.speak} Is it ${all.sublist(0, all.length - 1).join(', ')}, or ${all.last}?';
  }

  void _choose(int i) {
    if (picked != null || done || _out.contains(i)) return;
    final q = questions[idx];
    final ok = i == q.answer;
    if (!ok && _misses < 2) {
      // a wrong try is never the end: say so kindly, and after the second one give a hint
      _misses++;
      setState(() {
        _out.add(i);
        reactKey++;
        mood = Mood.sad;
      });
      if (_misses == 2 && q.canShowHow && !_trickOn) {
        // the best hint for a sum is to count it together (a big one stops before the answer)
        _startTrick(block: false, reveal: q.lesson == null);
        return;
      }
      final left = [
        for (var o = 0; o < q.options.length; o++)
          if (!_out.contains(o)) q.options[o],
      ];
      app.voice.say(
        _misses == 1
            ? "Not quite. Try again, you can do it!"
            : 'Here is a hint. Take your time. It is ${left.length == 2 ? '${left[0]} or ${left[1]}' : 'one of the others'}.',
      );
      return;
    }
    app.game.recordAnswer(widget.subject, ok);
    // adaptive difficulty: only a long stretch of trouble ever brings a kind offer of help or an
    // easier level (see adaptive.dart); one wrong answer never does
    final coach = app.game.coach(
      widget.subject,
      ok && _misses == 0,
      DateTime.now().millisecondsSinceEpoch - _shownAt,
    );
    final lead = Content.pick(ok ? Content.praise : Content.oops);
    _answers[idx] = i;
    setState(() {
      picked = i;
      reactKey++;
      if (ok) {
        if (_misses == 0) score++;
        mood = Mood.happy;
      } else {
        mood = Mood.sad;
      }
    });
    if (q.reveal.isNotEmpty) {
      app.voice.say(
        q.reveal,
        lang: q.revealLang,
        caption: '$lead ${q.explain}',
      );
    } else {
      app.voice.say('$lead ${q.explain}${coach == null ? '' : ' $coach'}');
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

  /// Swipe left: back to the question before, shown as it was answered (never answered twice).
  void _prev() {
    if (idx == 0 || (picked == null && !done && _teaching)) return;
    app.voice.stop();
    _flashTimer?.cancel();
    setState(() {
      idx--;
      picked = _answers[idx];
      mood = Mood.normal;
      _misses = 0;
      _out.clear();
      _trickOn = false;
      _teaching = false;
      flashGone = true;
    });
  }

  /// Swipe right: on to the next question, once this one has been answered.
  void _swipeNext() {
    if (done || picked == null) return;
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
      picked = null;
      mood = Mood.normal;
      idx++;
      // a question seen before comes back as it was answered
      if (idx < questions.length) picked = _answers[idx];
    });
    if (done) {
      if (_finished) return;
      _finished = true;
      app.game.finishRound(widget.subject, score, questions.length);
      earned = app.game.saveGroup(
        widget.subject,
        group,
        score,
        questions.length,
      );
      setState(() {
        mood = score >= questions.length / 2 ? Mood.happy : Mood.normal;
        reactKey++;
      });
      app.voice.say(
        score == questions.length
            ? 'Perfect score! You are a superstar!'
            : 'Round finished! You got $score out of ${questions.length}.',
      );
      // a calm moment after the round: a perfect score may offer a bonus video, other rounds an
      // interstitial every few rounds (never in the middle of a question)
      Timer(const Duration(seconds: 3), () {
        if (!mounted) return;
        if (score == questions.length) {
          unawaited(
            Ads.offerBonus(context, () => app.game.giveCoins(Ads.rewardCoins)),
          );
        } else {
          Ads.roundFinished();
        }
      });
      // a calm moment, after a finished round, to ask (once) about the "I miss you" reminder
      if (Reminders.canAsk(app.game)) {
        Timer(const Duration(seconds: 3), () {
          if (mounted) unawaited(Reminders.askOnce(context, app.game));
        });
      }
    } else if (picked == null) {
      _announce();
    } else {
      _misses = 0;
      _out.clear();
      _trickOn = false;
      _teaching = false;
      flashGone = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.subject;
    // swipe left: the question before; swipe right: the next one (once this one is answered)
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: _swiped,
      child: _screen(s),
    );
  }

  Widget _screen(Subject s) {
    final recall =
        s == Subject.numberRecall ||
        s == Subject.wordRecall ||
        s == Subject.missing;
    return ScreenScaffold(
      s.title,
      s.emoji,
      app,
      howTo: recall ? ('recall', HowTo.recall) : ('quiz', HowTo.quiz),
      [
        if (s == Subject.language) ...[
          LangChips(lang, const ['fr', 'es', 'ar'], (l) {
            app.game.update(() => app.game.targetLang = l);
            setState(() {
              lang = l;
              _newRound();
            });
          }),
          VoiceWarning(app),
        ],
        MimoTalk(app, mood, reactKey: reactKey),
        const SizedBox(height: 8),
        _groupBanner(),
        const SizedBox(height: 8),
        if (!done) ..._question() else ..._results(),
      ],
    );
  }

  /// Which group is being played, the topic's level and how many groups are finished.
  Widget _groupBanner() => GroupBanner(app.game, widget.subject, group);

  List<Widget> _question() {
    final q = questions[idx];
    final tall = q.options.any((o) => o.length > 14);
    final hiding = q.flash.isNotEmpty && !flashGone;
    if (hiding) {
      return [
        Material(
          color: Colors.white,
          elevation: 3,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Text(
                  '👀 Remember this!',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  q.flash,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 40,
                    height: 1.3,
                    fontWeight: FontWeight.w900,
                    color: kInk,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        BigButton("I'm ready ✅", _hideFlash),
      ];
    }
    return [
      Row(
        children: [
          Text(
            'Question ${idx + 1}/${questions.length}',
            style: const TextStyle(fontSize: 13, color: kInk),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ProgressBar(
              (idx + (picked != null ? 1 : 0)) / questions.length,
              kOrange,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '⭐ $score',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: kInk,
            ),
          ),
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
              if (q.clock != null) ...[
                ClockFace(q.clock![0], q.clock![1]),
                // once answered, the time is written out the way the cat says it
                if (picked != null && q.timeText.isNotEmpty)
                  Text(
                    '🕒 ${q.timeText}',
                    key: const ValueKey('time-words'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: kInk,
                    ),
                  ),
                const SizedBox(height: 6),
              ],
              if (q.big.isNotEmpty)
                Text(
                  q.big,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: q.big.length > 12 ? 30 : 54,
                    height: 1.2,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 6),
                child: Text(
                  q.prompt,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: kInk,
                  ),
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  // one button: the question and its choices, or once answered, what the cat said about it
                  MChip(
                    '🔊 Hear again',
                    onTap: () => picked == null
                        ? app.voice.say(_fullLine(q), lang: q.speakLang)
                        : app.voice.replay(),
                  ),
                  if (q.canShowHow && !_trickOn && picked == null)
                    MChip(
                      q.lesson != null ? '🦉 Show me how' : '🧮 Show me how',
                      onTap: () =>
                          _startTrick(block: false, reveal: q.lesson == null),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 10),
      if (_trickOn && q.trick != null) ...[
        MathTrickView(
          app,
          q.trick!,
          key: ValueKey('trick-$idx-$_trickRun'),
          reveal: _trickReveal || picked != null,
          onDone: _trickDone,
        ),
        const SizedBox(height: 10),
      ] else if (_trickOn && q.lesson != null) ...[
        BigMathView(
          app,
          q.lesson!,
          key: ValueKey('lesson-$idx-$_trickRun'),
          reveal: _trickReveal || picked != null,
          onDone: _trickDone,
        ),
        const SizedBox(height: 10),
      ],
      if (!_teaching)
        for (var a = 0; a < q.options.length; a += 2)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                for (var i = a; i < a + 2 && i < q.options.length; i++) ...[
                  if (i > a) const SizedBox(width: 10),
                  Expanded(
                    child: OptionButton(
                      q.options[i],
                      picked == null
                          ? (_out.contains(i) ? 3 : 0)
                          : (i == q.answer ? 1 : (i == picked ? 2 : 3)),
                      () => _choose(i),
                      fontSize: tall ? 15 : (q.options[i].length > 6 ? 18 : 24),
                    ),
                  ),
                ],
              ],
            ),
          ),
      if (picked != null) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF9C4),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            '💡 ${q.explain}',
            style: const TextStyle(fontSize: 14, color: kInk),
          ),
        ),
        const SizedBox(height: 8),
        BigButton(idx == questions.length - 1 ? 'Finish 🏁' : 'Next ▶', _next),
      ],
    ];
  }

  List<Widget> _results() {
    final n = questions.length;
    final stars = score == n
        ? '⭐⭐⭐'
        : (score >= n * 0.6 ? '⭐⭐' : (score >= 1 ? '⭐' : '💪'));
    return [
      Material(
        color: Colors.white,
        elevation: 3,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(stars, style: const TextStyle(fontSize: 48)),
              if (earned != null)
                Text(
                  'Group ${group + 1} saved: ${'⭐' * earned!}${'☆' * (3 - earned!)}',
                  style: const TextStyle(fontSize: 14, color: kInk),
                ),
              Text(
                '$score / $n correct',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: kInk,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'You earned ${score * 3 + (score == n ? 10 : 0)} 🪙 and ${score * 10} XP!',
                  style: const TextStyle(fontSize: 15, color: kInk),
                ),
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
    ];
  }
}
