import 'dart:math';

import 'package:flutter/material.dart';

import 'content.dart';
import 'data.dart';
import 'game_state.dart';
import 'group_banner.dart';
import 'mimo_cat.dart';
import 'reminders.dart';
import 'ads.dart';
import 'widgets.dart';

// ===================================================================================
// Stories: Mimo reads aloud while each word lights up, so kids can follow along.
// ===================================================================================
class StoryScreen extends StatefulWidget implements LearningScreen {
  final AppCtx app;
  const StoryScreen(this.app, {super.key});
  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen> {
  AppCtx get app => widget.app;
  StoryData? open;
  String? category;
  /// Stories are always narrated in English, in one fixed voice; a translation can be shown under
  /// the text (see GameState.storyTrans).
  static const String storyLang = 'en';
  final Set<String> rewarded = {};
  final StoryData today = Content.storyOfTheDay();

  /// The random group of five stories on offer (a group is finished when all five are read).
  late int sgroup = app.game.pickStoryGroup();

  void _close() {
    app.voice.stop();
    setState(() => open = null);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: open == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Live(app, (context) {
        final s = open;
        return ScreenScaffold('Story Time', '📚', app, [
          MimoTalk(app, app.voice.speaking ? Mood.normal : Mood.happy,
              hint: 'I know ${kStories.length} stories! Pick one and I\'ll read it to you.'),
          const SizedBox(height: 8),
          if (s == null) ..._library() else ..._reader(s),
        ], onBack: () => open != null ? _close() : Navigator.of(context).maybePop());
      }),
    );
  }

  List<Widget> _library() {
    final list = kStories.where((s) => category == null || s.category == category).toList();
    return [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          MChip('📚 All', bg: category == null ? kOrange.withValues(alpha: 0.4) : Colors.white, onTap: () => setState(() => category = null)),
          for (final c in Content.storyCategories) ...[
            const SizedBox(width: 8),
            MChip('${c[1]} ${c[0]}',
                bg: category == c[0] ? kOrange.withValues(alpha: 0.4) : Colors.white, onTap: () => setState(() => category = c[0])),
          ],
        ]),
      ),
      const SizedBox(height: 8),
      if (category == null) ..._groupCard(),
      if (category == null)
        Material(
          color: const Color(0xFFFFF59D),
          elevation: 3,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => setState(() => open = today),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Text(today.emoji, style: const TextStyle(fontSize: 38)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('⭐ Story of the day', style: TextStyle(fontSize: 12, color: Color(0xFF6D4C41))),
                    Text(today.titleIn(storyLang), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kInk)),
                  ]),
                ),
                const Text('▶', style: TextStyle(fontSize: 22, color: kOrange)),
              ]),
            ),
          ),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text('${list.length} stories', style: const TextStyle(fontSize: 12, color: kInk)),
      ),
      for (final st in list)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Material(
            color: Colors.white,
            elevation: 2,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() => open = st),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Text(st.emoji, style: const TextStyle(fontSize: 32)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(st.titleIn(storyLang), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: kInk)),
                      Text(
                        '${Content.storyCategories.firstWhere((c) => c[0] == st.category, orElse: () => ['', ''])[1]} ${st.category}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF6D4C41)),
                      ),
                    ]),
                  ),
                  Text(rewarded.contains(st.title) ? '✅' : '▶', style: const TextStyle(fontSize: 20, color: kOrange)),
                ]),
              ),
            ),
          ),
        ),
    ];
  }

  /// A random group of five stories: finish all five to save the group and earn coins.
  List<Widget> _groupCard() {
    final g = app.game;
    final ids = g.storyGroup(sgroup);
    final read = g.storyGroupRead(sgroup);
    return [
      GroupBanner(g, Subject.stories, sgroup, note: '$read of ${ids.length} stories read'),
      const SizedBox(height: 6),
      for (final i in ids)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Material(
            color: g.storyIsRead(i) ? const Color(0xFFE8F5E9) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => open = kStories[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(children: [
                  Text(kStories[i].emoji, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(kStories[i].titleIn(storyLang),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: kInk)),
                  ),
                  Text(g.storyIsRead(i) ? '✅' : '▶', style: const TextStyle(fontSize: 18, color: kOrange)),
                ]),
              ),
            ),
          ),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: MChip('🎲 Another random group', onTap: () => setState(() => sgroup = g.pickStoryGroup(not: sgroup))),
      ),
      const SizedBox(height: 8),
    ];
  }

  List<Widget> _reader(StoryData s) {
    final v = app.voice;
    final textToRead = s.textIn(storyLang);
    final titleToRead = s.titleIn(storyLang);
    final lessonToRead = s.lessonIn(storyLang);

    // the story is read in short pieces: the highlighted word is counted from where the piece begins
    final reading = v.readingText == textToRead;
    final piece = reading ? v.range : null;
    final r = piece == null ? null : (piece.$1 + v.readOffset, piece.$2 + v.readOffset);
    final trans = app.game.storyTrans;
    final tr = trans.isEmpty ? null : s.translation(trans);
    const base = TextStyle(fontSize: 19, height: 1.45, color: kInk);
    final spans = <InlineSpan>[];
    if (r == null || r.$1 < 0 || r.$2 > textToRead.length || r.$1 >= r.$2) {
      spans.add(TextSpan(text: textToRead));
    } else {
      spans.add(TextSpan(text: textToRead.substring(0, r.$1)));
      spans.add(TextSpan(
          text: textToRead.substring(r.$1, r.$2),
          style: const TextStyle(backgroundColor: Color(0xFFFFEB3B), fontWeight: FontWeight.bold)));
      spans.add(TextSpan(text: textToRead.substring(r.$2)));
    }
    return [
      Material(
        color: Colors.white,
        elevation: 3,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${s.emoji} $titleToRead', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kInk)),
            const SizedBox(height: 8),
            RichText(text: TextSpan(style: base, children: spans)),
            if (lessonToRead.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(12)),
                child: Text('💡 $lessonToRead', style: const TextStyle(fontSize: 14, color: kInk)),
              ),
            ],
          ]),
        ),
      ),
      const SizedBox(height: 10),
      // the translation, under the story: shown or hidden with the chips
      Wrap(spacing: 8, runSpacing: 6, children: [
        MChip('🇸🇦 العربية',
            key: const ValueKey('trans-ar'),
            bg: trans == 'ar' ? kOrange.withValues(alpha: 0.4) : Colors.white,
            onTap: () => app.game.update(() => app.game.storyTrans = 'ar')),
        MChip('🇫🇷 Français',
            key: const ValueKey('trans-fr'),
            bg: trans == 'fr' ? kOrange.withValues(alpha: 0.4) : Colors.white,
            onTap: () => app.game.update(() => app.game.storyTrans = 'fr')),
        MChip('🙈 Hide translation',
            key: const ValueKey('trans-off'),
            bg: trans.isEmpty ? kOrange.withValues(alpha: 0.4) : Colors.white,
            onTap: () => app.game.update(() => app.game.storyTrans = '')),
      ]),
      if (trans.isNotEmpty) ...[
        const SizedBox(height: 8),
        Material(
          color: const Color(0xFFFFFDE7),
          elevation: 2,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: tr == null
                ? const Text('This story has no translation in that language yet.',
                    key: ValueKey('trans-missing'), style: TextStyle(fontSize: 14, color: kInk))
                : Directionality(
                    textDirection: trans == 'ar' ? TextDirection.rtl : TextDirection.ltr,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(tr[0],
                          key: const ValueKey('trans-title'),
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: kInk)),
                      const SizedBox(height: 6),
                      Text(tr[1],
                          key: const ValueKey('trans-text'),
                          style: const TextStyle(fontSize: 18, height: 1.6, color: kInk)),
                      if (tr[2].isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text('💡 ${tr[2]}', style: const TextStyle(fontSize: 14, color: kInk)),
                      ],
                    ]),
                  ),
          ),
        ),
      ],
      const SizedBox(height: 10),
      if (reading)
        BigButton('⏹ Stop', v.stop, color: const Color(0xFFE53935))
      else
        BigButton('▶ Read to me', () {
          v.readLong(textToRead, caption: titleToRead);
          if (rewarded.add(s.title)) app.game.storyRead();
          // remembered for good, and finishing the last story of a group saves the group
          final done = app.game.markStoryRead(kStories.indexOf(s));
          if (done) {
            Future.delayed(const Duration(seconds: 1), () {
              if (mounted) setState(() {});
            });
          }
        }),
      const SizedBox(height: 8),
      BigButton('📚 More stories', _close, color: kTeal),
    ];
  }
}

// ===================================================================================
// Shop: spend coins on food, toys, hats, glasses and fur colors.
// ===================================================================================
class ShopScreen extends StatefulWidget {
  final AppCtx app;
  const ShopScreen(this.app, {super.key});
  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  AppCtx get app => widget.app;
  Mood mood = Mood.normal;
  int reactKey = 0;

  static const sections = [
    ['food', '🍖 Food'], ['toy', '🎾 Toys'], ['hat', '🎩 Hats'],
    ['glass', '🕶️ Glasses'], ['neck', '🎀 Neckwear'], ['fur', '🎨 Fur color'],
  ];

  void _react(Mood m) => setState(() {
        mood = m;
        reactKey++;
      });

  void _tap(ShopItem item) {
    final g = app.game;
    final owned = g.owns(item);
    final worn = g.equipped(item);
    if (item.consumable || !owned) {
      if (g.buy(item)) {
        _react(item.consumable ? Mood.eat : Mood.happy);
        app.voice.say(item.consumable ? 'Yum! Thank you!' : 'Wow, I love my new ${item.name}!');
      } else {
        _react(Mood.sad);
        app.voice.say('You need more coins. Answer questions to earn them!');
      }
    } else if (worn && item.slot != 'fur') {
      g.wear(item.slot, '');
    } else {
      g.wear(item.slot, item.id);
      _react(Mood.happy);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Live(app, (context) {
      final g = app.game;
      return ScreenScaffold('Shop', '🛍️', app, [
        MimoTalk(app, mood, reactKey: reactKey, hint: 'Spend your coins on treats and style!'),
        // the child's own choice: a video for coins, and one native ad (one ad place on this page)
        RewardedButton(onReward: () {
          g.giveCoins(Ads.rewardCoins);
          _react(Mood.happy);
          app.voice.say('Thank you! You got ${Ads.rewardCoins} coins!');
        }),
        const NativeAdCard(),
        for (final sec in sections) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Text(sec[1], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: kInk)),
          ),
          for (final item in Catalog.items.where((i) => i.slot == sec[0]))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Material(
                color: g.equipped(item) ? kMint : Colors.white,
                elevation: 2,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(children: [
                    Text(item.emoji, style: const TextStyle(fontSize: 28)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(item.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kInk)),
                        if (item.food + item.energy + item.joy + item.smarts > 0)
                          Text(
                            [
                              if (item.food > 0) '🍖+${item.food}',
                              if (item.energy > 0) '⚡+${item.energy}',
                              if (item.joy > 0) '😊+${item.joy}',
                              if (item.smarts > 0) '🧠+${item.smarts}',
                            ].join('  '),
                            style: const TextStyle(fontSize: 12, color: Color(0xFF6D4C41)),
                          ),
                      ]),
                    ),
                    MChip(_label(item), bg: const Color(0xFFFFE0B2), onTap: () => _tap(item)),
                  ]),
                ),
              ),
            ),
        ],
      ]);
    });
  }

  String _label(ShopItem item) {
    final g = app.game;
    final owned = g.owns(item);
    final worn = g.equipped(item);
    if (item.consumable) return 'Get ${item.price}🪙';
    if (owned && worn && item.slot != 'fur') return 'Take off';
    if (owned && worn) return 'Wearing ✓';
    if (owned) return 'Wear';
    return 'Get ${item.price}🪙';
  }
}

// ===================================================================================
// Trophies: streak, daily goal and achievements for the child.
// ===================================================================================
class TrophiesScreen extends StatelessWidget {
  final AppCtx app;
  const TrophiesScreen(this.app, {super.key});
  @override
  Widget build(BuildContext context) {
    return Live(app, (context) {
      final g = app.game;
      return ScreenScaffold('Trophies', '🏆', app, [
        Material(
          color: Colors.white,
          elevation: 2,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Level ${g.level}  ·  ${g.xp} XP',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kInk)),
              Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: ProgressBar(g.xpInLevel / 100, kOrange)),
              Text('🔥 ${g.streak} day streak   ·   🎯 ${g.todayCorrect}/${g.dailyGoal} today',
                  style: const TextStyle(fontSize: 14, color: kInk)),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text('${g.unlocked.length}/${g.achievements.length} unlocked', style: const TextStyle(fontSize: 14, color: kInk)),
        ),
        for (final a in g.achievements)
          Builder(builder: (_) {
            final got = g.unlocked.contains(a.id);
            return Container(
              margin: const EdgeInsets.symmetric(vertical: 3),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: got ? const Color(0xFFFFF59D) : const Color(0xFFEEEEEE),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(children: [
                Text(got ? a.emoji : '🔒', style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(a.title,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: got ? kInk : const Color(0xFF757575))),
                    Text(a.desc, style: const TextStyle(fontSize: 12, color: Color(0xFF6D4C41))),
                  ]),
                ),
              ]),
            );
          }),
      ]);
    });
  }
}

// ===================================================================================
// Parent zone: math gate, progress report and settings.
// ===================================================================================
class ParentScreen extends StatefulWidget {
  final AppCtx app;
  const ParentScreen(this.app, {super.key});
  @override
  State<ParentScreen> createState() => _ParentScreenState();
}

class _ParentScreenState extends State<ParentScreen> {
  AppCtx get app => widget.app;
  final int a = 6 + Random().nextInt(4);
  final int b = 6 + Random().nextInt(4);
  final TextEditingController answer = TextEditingController();
  late final TextEditingController nameCtl = TextEditingController(text: app.game.name);
  bool open = false;

  @override
  void dispose() {
    answer.dispose();
    nameCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Live(app, (context) {
      final g = app.game;
      if (!open) {
        return ScreenScaffold('Parent Zone', '👨‍👩‍👧', app, [
          Material(
            color: Colors.white,
            elevation: 2,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                const Text('Grown-ups only 🔐', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kInk)),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text('Solve to continue: $a × $b = ?', style: const TextStyle(fontSize: 16, color: kInk)),
                ),
                TextField(controller: answer, keyboardType: TextInputType.number, maxLength: 3, textAlign: TextAlign.center),
                const SizedBox(height: 6),
                BigButton('Unlock', () {
                  if (answer.text.trim() == '${a * b}') {
                    setState(() => open = true);
                  } else {
                    answer.clear();
                  }
                }),
              ]),
            ),
          ),
        ]);
      }
      return ScreenScaffold('Parent Zone', '👨‍👩‍👧', app, [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 6),
          child: Text('📊 Learning report', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kInk)),
        ),
        Material(
          color: Colors.white,
          elevation: 2,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(children: [
              for (final s in Subject.values) ...[
                Builder(builder: (_) {
                  final t = g.totalOf(s), c = g.correctOf(s);
                  final acc = t == 0 ? 0.0 : c / t;
                  return Column(children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [
                        Expanded(child: Text('${s.emoji} ${s.title}', style: const TextStyle(fontSize: 13, color: kInk))),
                        Text(t == 0 ? '—' : '$c/$t · ${(acc * 100).toInt()}%',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: kInk)),
                      ]),
                    ),
                    ProgressBar(acc, kTeal, height: 6),
                  ]);
                }),
              ],
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  'Tip: topics with low accuracy are great to practise together. Ask your child to explain the answer back to you!',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6D4C41)),
                ),
              ),
            ]),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 16, bottom: 6),
          child: Text('⚙️ Settings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kInk)),
        ),
        Material(
          color: Colors.white,
          elevation: 2,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Pet name', style: TextStyle(fontSize: 13, color: kInk)),
              TextField(
                controller: nameCtl,
                maxLength: 12,
                onChanged: (v) {
                  if (v.trim().isNotEmpty) g.update(() => g.name = v.trim());
                },
              ),
              const Text("Child's age (chooses the questions)", style: TextStyle(fontSize: 13, color: kInk)),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Wrap(spacing: 8, runSpacing: 6, children: [
                  for (var years = 4; years <= 12; years++)
                    MChip('$years',
                        bg: g.age == years ? kOrange.withValues(alpha: 0.4) : const Color(0xFFF5F5F5),
                        onTap: () => g.setAge(years)),
                ]),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Daily goal (correct answers)', style: TextStyle(fontSize: 13, color: kInk)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Wrap(spacing: 8, children: [
                  for (final n in const [5, 10, 20])
                    MChip('$n',
                        bg: g.dailyGoal == n ? kOrange.withValues(alpha: 0.4) : const Color(0xFFF5F5F5),
                        onTap: () => g.update(() => g.dailyGoal = n)),
                ]),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Language to learn', style: TextStyle(fontSize: 13, color: kInk)),
              ),
              LangChips(g.targetLang, const ['fr', 'es', 'ar'], (l) => g.update(() => g.targetLang = l)),
              Row(children: [
                const Expanded(child: Text('🔊 Mimo speaks out loud', style: TextStyle(fontSize: 14, color: kInk))),
                Switch(
                  value: g.sound,
                  onChanged: (v) {
                    g.update(() => g.sound = v);
                    if (!v) app.voice.stop();
                  },
                ),
              ]),
              Row(children: [
                const Expanded(
                  child: Text('📷 Camera and microphone helper\n(the guide copies smiles and repeats words; nothing is saved or sent)',
                      style: TextStyle(fontSize: 14, color: kInk)),
                ),
                Switch(value: g.senseConsent == true, onChanged: g.setSenseConsent),
              ]),
              Row(children: [
                const Expanded(
                  child: Text('🔔 "I miss you" reminder after a day away\n(one message, only on this phone)',
                      style: TextStyle(fontSize: 14, color: kInk)),
                ),
                Switch(
                  key: const ValueKey('reminders-switch'),
                  value: g.remindersOn,
                  onChanged: (v) => Reminders.setEnabled(g, v),
                ),
              ]),
              const Text("Mimo's voice pitch", style: TextStyle(fontSize: 13, color: kInk)),
              Slider(
                value: g.pitch.clamp(0.6, 2.0),
                min: 0.6,
                max: 2.0,
                onChanged: (v) => g.update(() => g.pitch = v),
                onChangeEnd: (_) => app.voice.say('Hello! This is how I sound.'),
              ),
              const SizedBox(height: 6),
              BigButton('🗑️ Reset all progress', _confirmReset, color: const Color(0xFFE53935)),
            ]),
          ),
        ),
      ]);
    });
  }

  Future<void> _confirmReset() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Reset everything?'),
        content: const Text('Coins, level, outfits and trophies will be deleted. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Reset', style: TextStyle(color: Color(0xFFE53935)))),
        ],
      ),
    );
    if (yes == true) {
      await app.game.resetAll();
      nameCtl.text = app.game.name;
    }
  }
}
