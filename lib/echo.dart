import 'package:flutter/material.dart';

import 'content.dart';
import 'mimo_cat.dart';
import 'widgets.dart';

class _VoiceStyle {
  final String emoji, label;
  final double pitch, rate;
  const _VoiceStyle(this.emoji, this.label, this.pitch, this.rate);
}

const _styles = [
  _VoiceStyle('🐱', 'Kitten', 1.9, 1.15),
  _VoiceStyle('🙂', 'Normal', 1.0, 0.95),
  _VoiceStyle('🧔', 'Deep', 0.5, 0.8),
  _VoiceStyle('🐿️', 'Chipmunk', 2.0, 1.5),
  _VoiceStyle('🐌', 'Slow', 1.2, 0.5),
];

/// Echo: Mimo repeats what you say in a funny voice. "Say it right": he scores your pronunciation.
class EchoScreen extends StatefulWidget {
  final AppCtx app;
  const EchoScreen(this.app, {super.key});
  @override
  State<EchoScreen> createState() => _EchoScreenState();
}

class _EchoScreenState extends State<EchoScreen> {
  AppCtx get app => widget.app;
  bool coach = false;
  String lang = 'en';
  int style = 0, reactKey = 0, phraseIdx = 0;
  String heard = '';
  Mood mood = Mood.normal;
  int? score;
  late List<String> phrases = _phrases();

  List<String> _phrases() => Content.phrases(lang, app.game.difficulty)..shuffle();
  String get target => phrases[phraseIdx % phrases.length];

  void _onHeard(String text) {
    final vs = _styles[style];
    setState(() => heard = text);
    if (!coach) {
      app.game.echoUsed();
      setState(() {
        mood = Mood.happy;
        reactKey++;
      });
      app.voice.say(text, lang: lang, pitch: vs.pitch, rate: vs.rate);
    } else {
      final pct = (Content.similarity(text, target) * 100).toInt();
      final ok = pct >= 75;
      app.game.speakResult(ok);
      setState(() {
        score = pct;
        mood = ok ? Mood.happy : Mood.sad;
        reactKey++;
      });
      app.voice.say(ok
          ? '${Content.pick(Content.praise)} You said it $pct percent right!'
          : "Good try! I heard: $text. Let's listen again.");
    }
  }

  Future<void> _listen() async {
    app.voice.stop();
    setState(() => score = null);
    await app.ear.start(Content.sttLocales[lang] ?? 'en_US', _onHeard);
  }

  @override
  Widget build(BuildContext context) {
    return Live(app, (context) {
      final ear = app.ear;
      return ScreenScaffold('Echo & Speak', '🎤', app, [
        Wrap(spacing: 8, children: [
          MChip('🦜 Echo', bg: !coach ? kOrange.withValues(alpha: 0.35) : Colors.white,
              onTap: () => setState(() { coach = false; score = null; heard = ''; })),
          MChip('🎯 Say it right', bg: coach ? kOrange.withValues(alpha: 0.35) : Colors.white,
              onTap: () => setState(() { coach = true; score = null; heard = ''; })),
        ]),
        LangChips(lang, const ['en', 'fr', 'es', 'ar'], (l) {
          setState(() {
            lang = l;
            phrases = _phrases();
            phraseIdx = 0;
            score = null;
            heard = '';
          });
        }),
        VoiceWarning(app),
        MimoTalk(app, ear.listening ? Mood.listen : mood,
            reactKey: reactKey,
            hint: coach ? 'Listen to me, then say it back!' : "Say anything and I'll repeat it in a funny voice!"),
        const SizedBox(height: 8),
        if (coach)
          Material(
            color: Colors.white,
            elevation: 3,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                const Text('Say this:', style: TextStyle(fontSize: 13, color: kInk)),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(target,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: kInk)),
                ),
                Wrap(spacing: 8, children: [
                  MChip('🔊 Listen', onTap: () => app.voice.say(target, lang: lang, pitch: 1.0, rate: 0.8)),
                  MChip('⏭ Another', onTap: () => setState(() { phraseIdx++; score = null; heard = ''; })),
                ]),
                if (score != null) ...[
                  const SizedBox(height: 8),
                  Text('${score! >= 75 ? '✅' : '🔁'} $score% match',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: score! >= 75 ? const Color(0xFF2E7D32) : const Color(0xFFC62828))),
                ],
              ]),
            ),
          )
        else ...[
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text("Mimo's voice", style: TextStyle(fontSize: 13, color: kInk)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Wrap(spacing: 6, children: [
              for (var i = 0; i < _styles.length; i++)
                MChip(_styles[i].emoji,
                    bg: i == style ? kOrange.withValues(alpha: 0.4) : Colors.white,
                    onTap: () {
                      setState(() => style = i);
                      app.voice.say('This is my ${_styles[i].label} voice!', lang: lang, pitch: _styles[i].pitch, rate: _styles[i].rate);
                    }),
            ]),
          ),
        ],
        if (heard.isNotEmpty) ...[const SizedBox(height: 6), Bubble('You said: “$heard”')],
        if (ear.error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(ear.error, style: const TextStyle(color: Color(0xFFC62828), fontSize: 13)),
          ),
        const SizedBox(height: 14),
        Center(
          child: GestureDetector(
            onTap: () => ear.listening ? ear.stop() : _listen(),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 100),
              width: 76 + ear.rms * 28,
              height: 76 + ear.rms * 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: ear.listening ? const Color(0xFFE53935) : kOrange, shape: BoxShape.circle),
              child: Text(ear.listening ? '⏹' : '🎤', style: const TextStyle(fontSize: 34)),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(ear.listening ? 'Listening... speak now!' : 'Tap the microphone and talk',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: kInk)),
        ),
      ]);
    });
  }
}
