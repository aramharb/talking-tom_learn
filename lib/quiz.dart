import 'dart:async';

import 'package:flutter/material.dart';

import 'content.dart';
import 'mimo_cat.dart';
import 'widgets.dart';

/// One generic multiple-choice engine used by Math, Science, Languages, Counting and Clock.
class QuizScreen extends StatefulWidget {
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
  Mood mood = Mood.normal;

  @override
  void initState() {
    super.initState();
    _newRound();
  }

  void _newRound() {
    questions = Content.round(widget.subject, app.game.difficulty, lang);
    idx = 0;
    score = 0;
    picked = null;
    mood = Mood.normal;
    scheduleMicrotask(_announce);
  }

  void _announce() {
    if (!mounted || idx >= questions.length) return;
    final q = questions[idx];
    app.voice.say(q.speak, lang: q.speakLang);
  }

  bool get done => idx >= questions.length;

  void _choose(int i) {
    if (picked != null || done) return;
    final q = questions[idx];
    final ok = i == q.answer;
    app.game.recordAnswer(widget.subject, ok);
    final lead = Content.pick(ok ? Content.praise : Content.oops);
    setState(() {
      picked = i;
      reactKey++;
      if (ok) {
        score++;
        mood = Mood.happy;
      } else {
        mood = Mood.sad;
      }
    });
    if (q.reveal.isNotEmpty) {
      app.voice.say(q.reveal, lang: q.revealLang, caption: '$lead ${q.explain}');
    } else {
      app.voice.say('$lead ${q.explain}');
    }
  }

  void _next() {
    setState(() {
      picked = null;
      mood = Mood.normal;
      idx++;
    });
    if (done) {
      app.game.finishRound(widget.subject, score, questions.length);
      setState(() {
        mood = score >= questions.length / 2 ? Mood.happy : Mood.normal;
        reactKey++;
      });
      app.voice.say(score == questions.length
          ? 'Perfect score! You are a superstar!'
          : 'Round finished! You got $score out of ${questions.length}.');
    } else {
      _announce();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.subject;
    return ScreenScaffold(s.title, s.emoji, app, [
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
      if (!done) ..._question() else ..._results(),
    ]);
  }

  List<Widget> _question() {
    final q = questions[idx];
    final tall = q.options.any((o) => o.length > 14);
    return [
      Row(children: [
        Text('Question ${idx + 1}/${questions.length}', style: const TextStyle(fontSize: 13, color: kInk)),
        const SizedBox(width: 8),
        Expanded(child: ProgressBar((idx + (picked != null ? 1 : 0)) / questions.length, kOrange)),
        const SizedBox(width: 8),
        Text('⭐ $score', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: kInk)),
      ]),
      const SizedBox(height: 8),
      Material(
        color: Colors.white,
        elevation: 3,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            if (q.clock != null) ...[ClockFace(q.clock![0], q.clock![1]), const SizedBox(height: 6)],
            if (q.big.isNotEmpty)
              Text(q.big,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: q.big.length > 12 ? 30 : 54, height: 1.2)),
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 6),
              child: Text(q.prompt,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kInk)),
            ),
            MChip('🔊 Hear again', onTap: () => app.voice.say(q.speak, lang: q.speakLang)),
          ]),
        ),
      ),
      const SizedBox(height: 10),
      for (var a = 0; a < q.options.length; a += 2)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            for (var i = a; i < a + 2 && i < q.options.length; i++) ...[
              if (i > a) const SizedBox(width: 10),
              Expanded(
                child: OptionButton(
                  q.options[i],
                  picked == null ? 0 : (i == q.answer ? 1 : (i == picked ? 2 : 3)),
                  () => _choose(i),
                  fontSize: tall ? 15 : (q.options[i].length > 6 ? 18 : 24),
                ),
              ),
            ],
          ]),
        ),
      if (picked != null) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFFFFF9C4), borderRadius: BorderRadius.circular(14)),
          child: Text('💡 ${q.explain}', style: const TextStyle(fontSize: 14, color: kInk)),
        ),
        const SizedBox(height: 8),
        BigButton(idx == questions.length - 1 ? 'Finish 🏁' : 'Next ▶', _next),
      ],
    ];
  }

  List<Widget> _results() {
    final n = questions.length;
    final stars = score == n ? '⭐⭐⭐' : (score >= n * 0.6 ? '⭐⭐' : (score >= 1 ? '⭐' : '💪'));
    return [
      Material(
        color: Colors.white,
        elevation: 3,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            Text(stars, style: const TextStyle(fontSize: 48)),
            Text('$score / $n correct', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: kInk)),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('You earned ${score * 3 + (score == n ? 10 : 0)} 🪙 and ${score * 10} XP!',
                  style: const TextStyle(fontSize: 15, color: kInk)),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      BigButton('Play again 🔁', () => setState(_newRound)),
      const SizedBox(height: 8),
      BigButton('Back home 🏠', () => Navigator.of(context).maybePop(), color: kTeal),
    ];
  }
}
