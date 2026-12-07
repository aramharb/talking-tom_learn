import 'package:flutter/material.dart';

import 'widgets.dart';

/// A short first-use hint for each kind of game: big icons with a few words. It shows once, at the
/// top of the game, and can be skipped. (Tap ❓ in the game's header area to see it again is not
/// needed: it takes five seconds to read.)
class HowTo {
  final String title;
  final List<(String, String)> steps; // icon, label
  const HowTo(this.title, this.steps);

  static const quiz = HowTo('How to play', [
    ('👂', 'Listen to the question'),
    ('👆', 'Tap the answer you like'),
    ('⭐', 'Get stars and coins'),
  ]);

  static const recall = HowTo('How to play', [
    ('👀', 'Look and remember'),
    ('⏱️', 'It goes away soon'),
    ('👆', 'Pick what you saw'),
  ]);

  static const spelling = HowTo('Find the word', [
    ('🖼️', 'Look at the picture'),
    ('🔤', 'Tap the letters or the word'),
    ('🔊', 'I say it when it is right'),
  ]);

  static const memory = HowTo('Match the pairs', [
    ('👆', 'Turn over two cards'),
    ('🖼️', 'Same or friends? Keep them!'),
    ('🧠', 'Remember where they are'),
  ]);

  static const coloring = HowTo('Color the picture', [
    ('🎨', 'Pick a big color'),
    ('👆', 'Tap a part to color it'),
    ('✅', 'Tap done when it is pretty'),
  ]);

  static const pattern = HowTo('Copy the pattern', [
    ('👀', 'Look at the colors in a row'),
    ('👆', 'Tap the same ones below'),
    ('✅', 'Tap check when you are ready'),
  ]);

  static const echo = HowTo('Say it with me', [
    ('👂', 'Listen to me'),
    ('🎤', 'Tap the microphone and say it'),
    ('⭐', 'Get stars'),
  ]);

  static const story = HowTo('Story time', [
    ('📖', 'Pick a story'),
    ('🔊', 'I read it to you'),
    ('➡️', 'Swipe for the next page'),
  ]);
}

/// The hint card. Shows only until it has been dismissed once (it is remembered).
class HowToCard extends StatefulWidget {
  final AppCtx app;
  final String id;
  final HowTo howTo;
  const HowToCard(this.app, this.id, this.howTo, {super.key});

  @override
  State<HowToCard> createState() => _HowToCardState();
}

class _HowToCardState extends State<HowToCard> {
  late bool _show = !widget.app.game.howToSeen(widget.id);

  void _dismiss() {
    widget.app.game.markHowTo(widget.id);
    setState(() => _show = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    return Container(
      key: ValueKey('howto-${widget.id}'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F2FD),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF90CAF9), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '💡 ${widget.howTo.title}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: kInk,
                  ),
                ),
              ),
              InkWell(
                key: const ValueKey('howto-skip'),
                onTap: _dismiss,
                borderRadius: BorderRadius.circular(14),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text(
                    'Got it ✅',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: kInk,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final s in widget.howTo.steps)
                Expanded(
                  child: Column(
                    children: [
                      Text(s.$1, style: const TextStyle(fontSize: 30)),
                      Text(
                        s.$2,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.2,
                          color: kInk,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
