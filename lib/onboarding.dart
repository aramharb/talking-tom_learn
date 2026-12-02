import 'package:flutter/material.dart';

import 'content.dart';
import 'friend_screens.dart' show skillEmoji, skillLabel;
import 'friends.dart';
import 'hud.dart';
import 'room.dart';
import 'toon.dart';
import 'voices.dart';
import 'widgets.dart';

/// Shown once, before the app begins: first pick your guide character, then the language you want
/// to learn. The guide's own icons come first on the home screen from then on.
class OnboardingScreen extends StatefulWidget {
  final AppCtx app;

  /// Called after the last step.
  final VoidCallback? onDone;
  const OnboardingScreen(this.app, {super.key, this.onDone});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with SingleTickerProviderStateMixin {
  AppCtx get app => widget.app;
  late final AnimationController _clock = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();
  int _step = 0;

  /// How old the child is. It picks the age band of the questions (see GameState.ageBand).
  int _age = 7;
  late String _lang = ['en', 'fr', 'es', 'ar'].contains(app.game.targetLang) ? app.game.targetLang : 'fr';

  static const _languages = [
    ('en', 'Hello!'),
    ('fr', 'Bonjour!'),
    ('es', '¡Hola!'),
    ('ar', 'مرحبا!'),
  ];

  @override
  void dispose() {
    _clock.dispose();
    app.voice.stop();
    super.dispose();
  }

  void _pick(Friend f) {
    final g = app.game;
    g.chooseGuide(f.id);
    app.voice.sayStyled(f.welcome, VoiceStyles.resolve(g.voicesFor(f.id)));
    setState(() {});
  }

  void _finish() {
    app.voice.stop();
    app.game.setAge(_age);
    app.game.completeSetup(_lang);
    widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        const Positioned.fill(child: RoomBackdrop(floorY: 0.7, rugY: 0.9)),
        SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: SpeechCloud(_step == 0 ? 'Welcome! Choose your guide.\nEvery guide has its own icons.' : 'Which language do you want to learn?'),
            ),
            Expanded(child: _step == 0 ? _guides() : _languagesStep()),
            _bottom(),
          ]),
        ),
      ]),
    );
  }

  // ------------------------------------------------------------- step 1: guide

  Widget _guides() {
    final chosen = app.game.mainFriend;
    return LayoutBuilder(builder: (context, c) {
      final cardW = (c.maxWidth - 12 * 3) / 2;
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
          for (final f in Friends.all) SizedBox(width: cardW, child: _guideCard(f, cardW, chosen == f.id)),
        ]),
      );
    });
  }

  Widget _guideCard(Friend f, double w, bool selected) {
    return Material(
      color: Colors.white,
      elevation: selected ? 8 : 3,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _pick(f),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? f.color : const Color(0x22000000), width: selected ? 4 : 2),
            gradient: selected ? LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, f.color.withValues(alpha: 0.18)]) : null,
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Stack(alignment: Alignment.topRight, children: [
              FriendPortraitView(f, _clock, size: w * 0.78),
              if (selected)
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: f.color, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                  child: const Text('✓', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                ),
            ]),
            Text('${f.emoji} ${f.name}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: kInk)),
            Text(f.role, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: f.color)),
            const SizedBox(height: 6),
            // this guide's own icons
            Wrap(spacing: 5, runSpacing: 5, alignment: WrapAlignment.center, children: [
              for (final s in f.skills)
                Tooltip(
                  message: skillLabel(s),
                  child: Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: f.color, border: Border.all(color: Colors.white, width: 2), boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 3, offset: Offset(0, 2))]),
                    child: Text(skillEmoji(s), style: const TextStyle(fontSize: 16)),
                  ),
                ),
            ]),
          ]),
        ),
      ),
    );
  }

  // ----------------------------------------------------------- step 2: language

  Widget _languagesStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(children: [
        for (final (code, hello) in _languages)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: _lang == code ? kMint : Colors.white,
              elevation: _lang == code ? 6 : 2,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  setState(() => _lang = code);
                  app.voice.say(hello, lang: code, pitch: 1.4);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                  child: Row(children: [
                    Text(Content.langFlags[code] ?? '🏳️', style: const TextStyle(fontSize: 42)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(Content.langNames[code] ?? code, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: kInk)),
                        Text(hello, style: const TextStyle(fontSize: 16, color: kInk)),
                      ]),
                    ),
                    if (_lang == code) const Text('✓', style: TextStyle(fontSize: 26, color: kTeal, fontWeight: FontWeight.w900)),
                  ]),
                ),
              ),
            ),
          ),
        const Text('You can change it later in the quizzes.', style: TextStyle(color: kInk, fontSize: 12)),
        const SizedBox(height: 18),
        const Text('How old are you?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: kInk)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
          for (var years = 4; years <= 12; years++)
            GestureDetector(
              key: ValueKey('age-$years'),
              onTap: () {
                setState(() => _age = years);
                app.voice.say('$years years old!');
              },
              child: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _age == years ? kMint : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: _age == years ? kTeal : const Color(0x22000000), width: 3),
                ),
                child: Text('$years', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: kInk)),
              ),
            ),
        ]),
        const Text('It chooses easy questions that fit you. A grown-up can change it later.',
            textAlign: TextAlign.center, style: TextStyle(color: kInk, fontSize: 12)),
      ]),
    );
  }

  // ------------------------------------------------------------------- buttons

  Widget _bottom() {
    final chosen = app.game.mainFriend;
    final guide = chosen == null ? null : Friends.byId(chosen);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0x66000000)]),
      ),
      child: Row(children: [
        if (_step == 1) ...[
          GlossyButton('←', () => setState(() => _step = 0), size: 50, color: const Color(0xFF8E52E8)),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: _step == 0
              ? (guide == null
                  ? const Center(child: Text('Tap a character to choose it', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)))
                  : BigButton('Next with ${guide.name} ${guide.emoji}', () => setState(() => _step = 1), color: guide.color))
              : BigButton("Let's go! 🚀", _finish, color: guide?.color ?? kOrange),
        ),
      ]),
    );
  }
}

/// A character standing in a card: breathing, blinking and waving.
class FriendPortraitView extends StatelessWidget {
  final Friend friend;
  final Listenable clock;
  final double size;
  const FriendPortraitView(this.friend, this.clock, {super.key, required this.size});

  @override
  Widget build(BuildContext context) => ToonCharacter(
        toon: friend.toon,
        size: size,
        clock: clock,
        stateOf: () => ToonIdle.of(friend.toon, DateTime.now().millisecondsSinceEpoch),
      );
}
