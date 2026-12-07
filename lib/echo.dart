import 'package:flutter/material.dart';

import 'content.dart';
import 'group_banner.dart';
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
class EchoScreen extends StatefulWidget implements LearningScreen {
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
  // Say-it-right is played in groups of five phrases, chosen at random. A group is finished once
  // every phrase has been said right (75% or more) and its stars depend on the number of tries.
  int group = 0, tries = 0;
  int? lastGroup, earned;
  final Set<int> passed = {};
  late List<String> phrases = _newGroup();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _promptTarget();
    });
  }

  void _promptTarget() {
    final lead = switch (lang) {
      'fr' => 'Répète ce mot : ',
      'es' => 'Repite esta palabra: ',
      'ar' => 'كرر هذه الكلمة: ',
      _ => 'Repeat this word: ',
    };
    app.voice.say('$lead $target', lang: lang);
  }

  List<String> _newGroup() {
    group = app.game.pickGroup(Subject.echo, not: lastGroup);
    lastGroup = group;
    earned = null;
    tries = 0;
    phraseIdx = 0;
    passed.clear();
    return Content.echoGroup(lang, group);
  }

  String get target => phrases[phraseIdx % phrases.length];

  /// The next phrase that has not been said right yet (or the same one when all are done).
  void _nextPhrase() {
    for (var k = 1; k <= phrases.length; k++) {
      final j = (phraseIdx + k) % phrases.length;
      if (!passed.contains(j)) {
        phraseIdx = j;
        return;
      }
    }
  }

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
      tries++;
      if (ok &&
          earned == null &&
          passed.add(phraseIdx % phrases.length) &&
          passed.length == phrases.length) {
        earned = app.game.saveStars(
          Subject.echo,
          group,
          tries <= phrases.length + 1
              ? 3
              : (tries <= phrases.length * 2 ? 2 : 1),
        );
      }
      setState(() {
        score = pct;
        mood = ok ? Mood.happy : Mood.sad;
        reactKey++;
      });
      app.voice.say(
        ok
            ? '${Content.pick(Content.praise)} You said it $pct percent right!'
            : "Good try! I heard: $text. Let's listen again.",
      );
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
        Wrap(
          spacing: 8,
          children: [
            MChip(
              '🦜 Echo',
              bg: !coach ? kOrange.withValues(alpha: 0.35) : Colors.white,
              onTap: () => setState(() {
                coach = false;
                score = null;
                heard = '';
                _promptTarget();
              }),
            ),
            MChip(
              '🎯 Say it right',
              bg: coach ? kOrange.withValues(alpha: 0.35) : Colors.white,
              onTap: () => setState(() {
                coach = true;
                score = null;
                heard = '';
                _promptTarget();
              }),
            ),
          ],
        ),
        LangChips(lang, const ['en', 'fr', 'es', 'ar'], (l) {
          setState(() {
            lang = l;
            phrases = _newGroup();
            score = null;
            heard = '';
          });
          _promptTarget();
        }),
        VoiceWarning(app),
        MimoTalk(
          app,
          ear.listening ? Mood.listen : mood,
          reactKey: reactKey,
          hint: 'Listen to Mimo, then repeat the word out loud!',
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
                if (coach)
                  GroupBanner(
                    app.game,
                    Subject.echo,
                    group,
                    note: earned != null
                        ? 'Group saved: ${'⭐' * earned!}${'☆' * (3 - earned!)}'
                        : 'Phrase ${phraseIdx % phrases.length + 1} of ${phrases.length} · ${passed.length} said right',
                  ),
                const SizedBox(height: 4),
                Text(
                  switch (lang) {
                    'fr' => '📢 Répète ce mot :',
                    'es' => '📢 Repite esta palabra:',
                    'ar' => '📢 كرر هذه الكلمة:',
                    _ => '📢 Repeat this word:',
                  },
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF6D4C41),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    target,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: kInk,
                    ),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    MChip('🔊 Listen', onTap: _promptTarget),
                    if (earned != null)
                      MChip(
                        '🎲 Next random group',
                        onTap: () {
                          setState(() {
                            phrases = _newGroup();
                            score = null;
                            heard = '';
                          });
                          _promptTarget();
                        },
                      )
                    else
                      MChip(
                        '⏭ Next word',
                        onTap: () {
                          setState(() {
                            _nextPhrase();
                            score = null;
                            heard = '';
                          });
                          _promptTarget();
                        },
                      ),
                  ],
                ),
                if (score != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${score! >= 75 ? '✅' : '🔁'} $score% match',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: score! >= 75
                          ? const Color(0xFF2E7D32)
                          : const Color(0xFFC62828),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text(
            "Mimo's voice",
            style: TextStyle(fontSize: 13, color: kInk),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Wrap(
            spacing: 6,
            children: [
              for (var i = 0; i < _styles.length; i++)
                MChip(
                  _styles[i].emoji,
                  bg: i == style
                      ? kOrange.withValues(alpha: 0.4)
                      : Colors.white,
                  onTap: () {
                    setState(() => style = i);
                    app.voice.say(
                      'This is my ${_styles[i].label} voice!',
                      lang: lang,
                      pitch: _styles[i].pitch,
                      rate: _styles[i].rate,
                    );
                  },
                ),
            ],
          ),
        ),
        if (heard.isNotEmpty) ...[
          const SizedBox(height: 6),
          Bubble('You said: “$heard”'),
        ],
        if (ear.error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              ear.error,
              style: const TextStyle(color: Color(0xFFC62828), fontSize: 13),
            ),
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
              decoration: BoxDecoration(
                color: ear.listening ? const Color(0xFFE53935) : kOrange,
                shape: BoxShape.circle,
              ),
              child: Text(
                ear.listening ? '⏹' : '🎤',
                style: const TextStyle(fontSize: 34),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            ear.listening
                ? 'Listening... speak now!'
                : 'Tap the microphone and talk',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: kInk),
          ),
        ),
      ]);
    });
  }
}
