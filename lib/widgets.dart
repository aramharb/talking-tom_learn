import 'dart:math';

import 'package:flutter/material.dart';

import 'content.dart';
import 'game_state.dart';
import 'mimo_cat.dart';
import 'voice.dart';

const kOrange = Color(0xFFFF8F00);
const kCream = Color(0xFFFFF8E1);
const kSky = Color(0xFFB3E5FC);
const kInk = Color(0xFF3E2723);
const kMint = Color(0xFFA5D6A7);
const kRose = Color(0xFFEF9A9A);
const kTeal = Color(0xFF26A69A);

/// Everything a screen needs: the game, Mimo's voice and Mimo's ears.
class AppCtx {
  final GameState game;
  final Voice voice;
  final Ear ear;
  AppCtx(this.game, this.voice, this.ear);
  Listenable get all => Listenable.merge([game, voice, ear]);
}

/// Rebuilds [builder] whenever the game, voice or ear changes.
class Live extends StatelessWidget {
  final AppCtx app;
  final WidgetBuilder builder;
  const Live(this.app, this.builder, {super.key});
  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: app.all, builder: (c, _) => builder(c));
}

Future<void> openScreen(BuildContext context, AppCtx app, Widget screen) async {
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  app.voice.stop();
  app.ear.stop();
}

ThemeData mimoTheme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: kOrange,
    primary: kOrange,
    secondary: kTeal,
  ),
  scaffoldBackgroundColor: kCream,
);

class ScreenScaffold extends StatelessWidget {
  final String title, emoji;
  final AppCtx app;
  final List<Widget> children;
  final VoidCallback? onBack;
  const ScreenScaffold(
    this.title,
    this.emoji,
    this.app,
    this.children, {
    super.key,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [kSky, kCream],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: onBack ?? () => Navigator.of(context).maybePop(),
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Text(
                            '←',
                            style: TextStyle(fontSize: 22, color: kInk),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // at most two lines, which fit beside the back button: a wrapping title
                      // used to push the whole screen down
                      Expanded(
                        child: Text(
                          '$emoji $title',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            height: 1.1,
                            fontWeight: FontWeight.bold,
                            color: kInk,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      // XP and coins share one chip so the title keeps its room
                      Live(app, (_) => MChip('⭐ ${app.game.xp} XP · 🪙 ${app.game.coins}')),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [...children, const SizedBox(height: 16)],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MChip extends StatelessWidget {
  final String text;
  final Color bg;
  final VoidCallback? onTap;
  const MChip(this.text, {super.key, this.bg = Colors.white, this.onTap});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      elevation: 2,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: kInk,
            ),
          ),
        ),
      ),
    );
  }
}

class Bubble extends StatelessWidget {
  final String text;
  const Bubble(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFCC80), width: 2),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFFFF8E8)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 15, height: 1.25, color: kInk),
      ),
    );
  }
}

class BigButton extends StatelessWidget {
  final String text;
  final Color color;
  final VoidCallback onTap;
  const BigButton(this.text, this.onTap, {super.key, this.color = kOrange});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      elevation: 3,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

class StatBar extends StatelessWidget {
  final String emoji;
  final int value;
  final Color color;
  const StatBar(this.emoji, this.value, this.color, {super.key});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 4),
        Expanded(child: ProgressBar(value / 100, color, height: 8)),
      ],
    );
  }
}

class ProgressBar extends StatelessWidget {
  final double progress;
  final Color color;
  final double height;
  const ProgressBar(this.progress, this.color, {super.key, this.height = 10});
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(50),
      child: LinearProgressIndicator(
        value: progress.clamp(0.0, 1.0),
        minHeight: height,
        color: color,
        backgroundColor: const Color(0x22000000),
      ),
    );
  }
}

/// Mimo wired up to the player's wardrobe and the voice.
class MimoHere extends StatelessWidget {
  final AppCtx app;
  final Mood mood;
  final int reactKey;
  final double earLevel;
  final void Function(Zone) onTap;
  final VoidCallback onDoubleTap;
  final void Function(Zone) onLongPress;
  final void Function(Zone) onPet;
  final VoidCallback onShake;
  final VoidCallback onSlap;
  final VoidCallback onJump;
  final VoidCallback onFlop;
  final VoidCallback onFaceTap;
  const MimoHere(
    this.app,
    this.mood, {
    super.key,
    this.reactKey = 0,
    this.earLevel = 0,
    this.onTap = _z,
    this.onDoubleTap = _n,
    this.onLongPress = _z,
    this.onPet = _z,
    this.onShake = _n,
    this.onSlap = _n,
    this.onJump = _n,
    this.onFlop = _n,
    this.onFaceTap = _n,
  });
  static void _z(Zone z) {}
  static void _n() {}

  @override
  Widget build(BuildContext context) {
    return Live(
      app,
      (_) => MimoCat(
        mood: app.game.sleeping ? Mood.sleep : mood,
        talking: app.voice.speaking,
        fur: Catalog.furColor(app.game.fur),
        hat: app.game.hat,
        glass: app.game.glass,
        neck: app.game.neck,
        body: app.game.body,
        face: app.game.face,
        reactKey: reactKey,
        earLevel: earLevel,
        onTap: onTap,
        onDoubleTap: onDoubleTap,
        onLongPress: onLongPress,
        onPet: onPet,
        onShake: onShake,
        onSlap: onSlap,
        onJump: onJump,
        onFlop: onFlop,
        onFaceTap: onFaceTap,
      ),
    );
  }
}

/// Small Mimo with a speech bubble beside him.
class MimoTalk extends StatelessWidget {
  final AppCtx app;
  final Mood mood;
  final int reactKey;
  final String hint;
  const MimoTalk(
    this.app,
    this.mood, {
    super.key,
    this.reactKey = 0,
    this.hint = '',
  });
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 130,
      child: Row(
        children: [
          MimoHere(app, mood, reactKey: reactKey),
          const SizedBox(width: 8),
          Expanded(
            child: Live(app, (_) {
              final t = app.voice.bubble.isNotEmpty
                  ? app.voice.bubble
                  : (hint.isNotEmpty ? hint : "Let's learn together!");
              return Bubble(t);
            }),
          ),
        ],
      ),
    );
  }
}

class VoiceWarning extends StatelessWidget {
  final AppCtx app;
  const VoiceWarning(this.app, {super.key});
  @override
  Widget build(BuildContext context) {
    return Live(app, (_) {
      final m = app.voice.missing;
      final silent = app.voice.silent;
      if (m == null && !silent) return const SizedBox.shrink();
      final name = Content.langNames[m] ?? m;
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3CD),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          m == null
              // the phone never started speaking at all
              ? '🔇 This phone is not speaking. Open Settings → System → Languages & input → Text-to-speech output, '
                    'choose "Speech Services by Google" as the preferred engine, install the English voice and turn the '
                    'media volume up.'
                    '${app.voice.lastError.isEmpty ? '' : '  (The phone said: ${app.voice.lastError})'}'
              : '🔇 The $name voice is not installed on this phone. Add it in Settings → System → Languages → Text-to-speech, then Mimo can pronounce it!',
          style: const TextStyle(fontSize: 12, color: kInk),
        ),
      );
    });
  }
}

class LangChips extends StatelessWidget {
  final String selected;
  final List<String> langs;
  final void Function(String) onPick;
  const LangChips(this.selected, this.langs, this.onPick, {super.key});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          for (final l in langs)
            MChip(
              '${Content.langFlags[l]} ${Content.langNames[l]}',
              bg: l == selected
                  ? kOrange.withValues(alpha: 0.35)
                  : Colors.white,
              onTap: () => onPick(l),
            ),
        ],
      ),
    );
  }
}

/// state: 0 neutral, 1 correct, 2 wrong, 3 dimmed
class OptionButton extends StatelessWidget {
  final String label;
  final int state;
  final double fontSize;
  final VoidCallback onTap;
  const OptionButton(
    this.label,
    this.state,
    this.onTap, {
    super.key,
    this.fontSize = 20,
  });
  @override
  Widget build(BuildContext context) {
    final bg = switch (state) {
      1 => kMint,
      2 => kRose,
      3 => const Color(0xFFF5F5F5),
      _ => Colors.white,
    };
    return Material(
      color: bg,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: state == 0
              ? kOrange.withValues(alpha: 0.5)
              : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.all(10),
          alignment: Alignment.center,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
              color: kInk,
            ),
          ),
        ),
      ),
    );
  }
}

/// An analog clock showing hour [h] and minute [m].
class ClockFace extends StatelessWidget {
  final int h, m;
  final double size;
  const ClockFace(this.h, this.m, {super.key, this.size = 170});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _ClockPainter(h, m));
}

class _ClockPainter extends CustomPainter {
  final int h, m;
  _ClockPainter(this.h, this.m);
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * 0.95;
    canvas.drawCircle(c, r, Paint()..color = Colors.white);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = kOrange
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.07,
    );
    for (var i = 1; i <= 12; i++) {
      final a = i * 30 * pi / 180;
      final tp = TextPainter(
        text: TextSpan(
          text: '$i',
          style: TextStyle(
            fontSize: r * 0.2,
            fontWeight: FontWeight.bold,
            color: kInk,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final p = Offset(c.dx + r * 0.76 * sin(a), c.dy - r * 0.76 * cos(a));
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    }
    void hand(double deg, double len, double w, Color color) {
      final a = deg * pi / 180;
      canvas.drawLine(
        c,
        Offset(c.dx + len * sin(a), c.dy - len * cos(a)),
        Paint()
          ..color = color
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round,
      );
    }

    hand(((h % 12) + m / 60) * 30, r * 0.45, r * 0.08, kInk);
    hand(m * 6.0, r * 0.68, r * 0.05, const Color(0xFFE53935));
    canvas.drawCircle(c, r * 0.06, Paint()..color = kInk);
  }

  @override
  bool shouldRepaint(_ClockPainter old) => old.h != h || old.m != m;
}
