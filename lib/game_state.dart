import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'adaptive.dart';
import 'cat_gear.dart';
import 'content.dart';
import 'data.dart';
import 'friends.dart';
import 'rewards.dart';
import 'voices.dart';

class ShopItem {
  final String id, slot, name, emoji;
  final int price, food, energy, joy, smarts;
  const ShopItem(
    this.id,
    this.slot,
    this.name,
    this.emoji,
    this.price, {
    this.food = 0,
    this.energy = 0,
    this.joy = 0,
    this.smarts = 0,
  });
  bool get consumable => slot == 'food' || slot == 'toy';
}

class Achievement {
  final String id, emoji, title, desc;
  const Achievement(this.id, this.emoji, this.title, this.desc);
}

class Catalog {
  static const items = [
    ShopItem('fish', 'food', 'Tasty Fish', '🐟', 5, food: 25),
    ShopItem('cake', 'food', 'Birthday Cake', '🍰', 12, food: 40, joy: 15),
    ShopItem('milk', 'food', 'Warm Milk', '🥛', 6, food: 10, energy: 30),
    ShopItem(
      'brainfood',
      'food',
      'Brain Berries',
      '🫐',
      10,
      food: 15,
      smarts: 25,
    ),
    ShopItem('ball', 'toy', 'Bouncy Ball', '⚽', 8, joy: 35),
    ShopItem('book', 'toy', 'Picture Book', '📚', 10, joy: 20, smarts: 15),
    ShopItem('cap', 'hat', 'Red Cap', '🧢', 30),
    ShopItem('party', 'hat', 'Party Hat', '🎉', 25),
    ShopItem('grad', 'hat', 'Graduation Cap', '🎓', 40),
    ShopItem('crown', 'hat', 'Golden Crown', '👑', 80),
    ShopItem('round', 'glass', 'Smart Glasses', '🤓', 35),
    ShopItem('sun', 'glass', 'Sunglasses', '😎', 45),
    ShopItem('bow', 'neck', 'Red Bow', '🎀', 20),
    ShopItem('tie', 'neck', 'Blue Tie', '👔', 25),
    ShopItem('gray', 'fur', 'Gray Tabby Fur', '⬜', 0),
    ShopItem('orange', 'fur', 'Orange Fur', '🟧', 15),
    ShopItem('white', 'fur', 'Snow Fur', '🤍', 15),
    ShopItem('black', 'fur', 'Night Fur', '🖤', 15),
    ShopItem('pink', 'fur', 'Pink Fur', '🩷', 25),
    ShopItem('blue', 'fur', 'Blue Fur', '💙', 25),
  ];

  static Color furColor(String id) => switch (id) {
    'orange' => const Color(0xFFFFA726),
    'gray' => const Color(0xFF9AA0A6),
    'white' => const Color(0xFFF5F5F5),
    'black' => const Color(0xFF424242),
    'pink' => const Color(0xFFF48FB1),
    'blue' => const Color(0xFF64B5F6),
    _ => const Color(0xFF9AA0A6),
  };
}

/// Everything about the player and the pet. Persisted with SharedPreferences.
class GameState extends ChangeNotifier {
  final SharedPreferences sp;

  String name;
  int coins, xp, food, energy, joy, smarts, streak, todayCorrect, dailyGoal;
  bool goalClaimed, sound;
  String targetLang, hat, glass, neck, body, face, fur;

  /// The character chosen at the start. It is yours from the first moment and its own icons come
  /// first on the home screen. Everyone else unlocks with the level.
  String? mainFriend;

  /// False until the first-run setup (choose a guide and a language) has been finished.
  bool setupDone;

  /// The translation shown under a story: 'ar' (Arabic), 'fr' (French) or '' (hidden).
  String storyTrans;

  /// The reminder after a day away: switched on in the Parent Zone, whether the child's grown-up
  /// has been asked yet, and whether the phone allowed notifications.
  bool remindersOn, reminderAsked, reminderAllowed;

  /// The child's age in years (4 to 12), or null when it has not been asked yet (older saves).
  int? age;

  /// 0 = ages 4 to 6, 1 = 7 to 9, 2 = 10 to 12. Without an age the middle band is used.
  int get ageBand => switch (age) {
    null => 1,
    < 7 => 0,
    < 10 => 1,
    _ => 2,
  };

  void setAge(int years) {
    age = years.clamp(4, 12);
    save();
    notifyListeners();
  }

  /// The age slices of the games: 4 to 6, 7 to 9 and 10 to 12 (within each one: Easy, Medium, Hard).
  static const ageBandNames = ['4-6', '7-9', '10-12'];

  /// Switches to an age slice at any time (the age is set to the middle of the slice).
  void setAgeBand(int band) => setAge(const [5, 8, 11][band.clamp(0, 2)]);

  /// Whether the first-use hint [id] (see howto.dart) was already shown and dismissed.
  bool howToSeen(String id) => count('howto_$id') > 0;

  void markHowTo(String id) {
    counters['n_howto_$id'] = 1;
    save();
  }

  /// Watches how the child is doing, to offer help (see adaptive.dart). Not saved.
  final AdaptiveTracker adaptive = AdaptiveTracker();

  /// Records an answer for the adaptive difficulty. When the child has been struggling for a while
  /// it returns a short, friendly message to show (and may move the level one step down); it
  /// returns null while all is well.
  String? coach(Subject s, bool ok, int responseMs) {
    final advice = adaptive.record(s.name, ok, responseMs);
    switch (advice) {
      case Advice.none:
        return null;
      case Advice.hint:
        return Content.pick(CoachWords.hint);
      case Advice.easier:
        return Content.pick(CoachWords.hint);
    }
  }

  /// Whether a grown-up allowed the camera and microphone to work in the background (so the guide
  /// copies your smile and repeats what you say). null = not asked yet.
  bool? senseConsent;
  double pitch;
  Set<String> owned, unlocked;

  /// Day numbers (see [today]) of the last feeding, bath and spin. They drive the daily cooldowns.
  int lastFeedDay, feedStreak, lastBathDay, lastSpinDay;

  /// The two friends standing on the home screen. The older one is replaced first.
  List<String> team;

  /// Friends the player has already looked at in the roster (used for the "new" dot).
  Set<String> seenFriends;
  final Map<String, List<String>> voices = {};

  /// What each friend wears: 'owl:hat' -> 'wizard'. Mimo's clothes are the hat, glass, neck, body
  /// and face fields above.
  final Map<String, String> friendOutfits = {};
  final Map<String, int> counters = {};

  // not persisted
  bool sleeping = false;
  bool greeted = false;
  bool dailyGift = false;

  /// Hurt feelings after a slap. Stays sad until the guide is fed.
  bool hurt = false;
  Achievement? banner;
  int shakeKey = 0;

  GameState._(this.sp)
    : name = sp.getString('name') ?? 'Mimo',
      coins = sp.getInt('coins') ?? 20,
      xp = sp.getInt('xp') ?? 0,
      food = sp.getInt('food') ?? 70,
      energy = sp.getInt('energy') ?? 80,
      joy = sp.getInt('joy') ?? 70,
      hurt = sp.getBool('hurt') ?? false,
      smarts = sp.getInt('smarts') ?? 30,
      streak = sp.getInt('streak') ?? 0,
      todayCorrect = sp.getInt('todayCorrect') ?? 0,
      goalClaimed = sp.getBool('goalClaimed') ?? false,
      sound = sp.getBool('sound') ?? true,
      targetLang = sp.getString('targetLang') ?? 'fr',
      mainFriend = sp.getString('mainFriend'),
      setupDone = sp.getBool('setupDone') ?? false,
      age = sp.getInt('age'),
      storyTrans = sp.getString('storyTrans') ?? 'ar',
      remindersOn = sp.getBool('remindersOn') ?? true,
      reminderAsked = sp.getBool('reminderAsked') ?? false,
      reminderAllowed = sp.getBool('reminderAllowed') ?? false,
      senseConsent = sp.getBool('senseConsent'),
      pitch = sp.getDouble('pitch') ?? 1.4,
      dailyGoal = sp.getInt('dailyGoal') ?? 10,
      hat = sp.getString('hat') ?? '',
      glass = sp.getString('glass') ?? '',
      neck = sp.getString('neck') ?? '',
      body = sp.getString('body') ?? '',
      face = sp.getString('face') ?? '',
      fur = sp.getString('fur') ?? 'gray',
      lastFeedDay = sp.getInt('lastFeedDay') ?? -1,
      feedStreak = sp.getInt('feedStreak') ?? 0,
      lastBathDay = sp.getInt('lastBathDay') ?? -100,
      lastSpinDay = sp.getInt('lastSpinDay') ?? -1,
      team = _validTeam(sp.getStringList('team')),
      seenFriends = (sp.getStringList('seenFriends') ?? ['owl', 'hedgehog'])
          .toSet(),
      owned = (sp.getStringList('owned') ?? ['fur:gray']).toSet(),
      unlocked = (sp.getStringList('unlocked') ?? []).toSet();

  static Future<GameState> load() async {
    final g = GameState._(await SharedPreferences.getInstance());
    g._init();
    return g;
  }

  int get level => xp ~/ 100 + 1;
  int get xpInLevel => xp % 100;

  void _init() {
    for (final k in sp.getKeys()) {
      if (k.startsWith('n_')) counters[k] = sp.getInt(k) ?? 0;
    }
    for (final f in Friends.all) {
      final saved = sp.getStringList('voices_${f.id}');
      if (saved != null && saved.isNotEmpty) voices[f.id] = saved;
    }
    for (final line in sp.getStringList('outfits') ?? const <String>[]) {
      final eq = line.indexOf('=');
      if (eq > 0) friendOutfits[line.substring(0, eq)] = line.substring(eq + 1);
    }
    // Earlier versions let every outfit be worn for free. Keep whatever is being worn, and move
    // old shop purchases to the closet's naming.
    for (final e in {
      'hat': hat,
      'glass': glass,
      'neck': neck,
      'body': body,
      'face': face,
    }.entries) {
      if (e.value.isNotEmpty) owned = {...owned, 'wear:${e.key}:${e.value}'};
    }
    owned = {
      for (final o in owned)
        if (const ['hat:', 'glass:', 'neck:'].any(o.startsWith))
          'wear:$o'
        else
          o,
    };

    final now = DateTime.now().millisecondsSinceEpoch;
    final last = sp.getInt('ts') ?? now;
    final hours = ((now - last) / 3600000).clamp(0, 48).toDouble();
    food = (food - (hours * 5).toInt()).clamp(10, 100);
    joy = (joy - (hours * 4).toInt()).clamp(10, 100);
    smarts = (smarts - (hours * 1.5).toInt()).clamp(5, 100);
    energy = (energy + (hours * 2).toInt()).clamp(0, 100);

    final today = now ~/ 86400000;
    final prev = sp.getInt('day') ?? 0;
    if (prev != today) {
      streak = prev == today - 1 ? streak + 1 : 1;
      todayCorrect = 0;
      goalClaimed = false;
      coins += 10;
      dailyGift = true;
    }
    sp.setInt('day', today);
    save();
  }

  // ---------- daily care, the prize wheel and things to buy ----------

  /// The clock, replaceable so tests can jump between days.
  static DateTime Function() clock = DateTime.now;

  /// Whole calendar days since 1970, in the phone's local time.
  static int dayOf(DateTime d) =>
      DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;
  int get today => dayOf(clock());

  bool get canFeed => lastFeedDay != today;
  bool get canBath => today - lastBathDay >= Care.bathEveryDays;
  int get bathDaysLeft =>
      canBath ? 0 : Care.bathEveryDays - (today - lastBathDay);
  bool get freeSpinReady => lastSpinDay != today;

  /// How many care tasks are waiting (shown as the red dot on the Care button).
  int get careReady => (canFeed ? 1 : 0) + (canBath ? 1 : 0);

  /// The feeding streak as it would be after feeding today.
  int get nextFeedStreak => lastFeedDay == today - 1 ? feedStreak + 1 : 1;
  int get nextFeedReward =>
      Care.feedBase +
      min((nextFeedStreak - 1) * Care.feedStreakStep, Care.feedMaxBonus);

  /// Feeds the friends once a day. Feeding on consecutive days pays more each day.
  CareReward? feed() {
    if (!canFeed) return null;
    final streakNow = nextFeedStreak;
    final reward = nextFeedReward;
    coins += reward;
    food = (food + 35).clamp(0, 100);
    joy = (joy + 10).clamp(0, 100);
    _forgive();
    addXp(4);
    lastFeedDay = today;
    feedStreak = streakNow;
    _bump('feed');
    _commit();
    return CareReward(reward, streak: streakNow);
  }

  /// A bath is allowed every third day and pays well.
  CareReward? bath() {
    if (!canBath) return null;
    coins += Care.bathReward;
    joy = (joy + 20).clamp(0, 100);
    energy = (energy + 10).clamp(0, 100);
    addXp(6);
    lastBathDay = today;
    _bump('bath');
    _commit();
    return const CareReward(Care.bathReward);
  }

  bool ownsWear(Gear g) =>
      Prices.wear(g) == 0 || owned.contains('wear:${g.slot}:${g.id}');

  bool buyWear(Gear g) {
    if (ownsWear(g)) return true;
    if (coins < Prices.wear(g)) return false;
    coins -= Prices.wear(g);
    owned = {...owned, 'wear:${g.slot}:${g.id}'};
    _bump('buy');
    _commit();
    return true;
  }

  /// A voice is yours if it is free, bought, won, or one of an unlocked friend's own voices.
  bool ownsVoice(String id) {
    final s = VoiceStyles.byId(id);
    return s.price == 0 ||
        owned.contains('voice:$id') ||
        Friends.all.any((f) => isUnlocked(f) && f.voices.contains(id));
  }

  bool buyVoice(VoiceStyle s) {
    if (ownsVoice(s.id)) return true;
    if (coins < s.price) return false;
    coins -= s.price;
    owned = {...owned, 'voice:${s.id}'};
    _bump('buy');
    _commit();
    return true;
  }

  /// Spins the wheel: one free spin a day, more for [Wheel.extraSpinCost] points each. Every spin
  /// wins something. Returns null when the spin is not allowed (already used, or not enough points).
  SpinResult? spin(Random rnd, {bool paid = false}) {
    if (paid) {
      if (coins < Wheel.extraSpinCost) return null;
      coins -= Wheel.extraSpinCost;
    } else {
      if (!freeSpinReady) return null;
      lastSpinDay = today;
    }
    final index = Wheel.pick(rnd);
    final slice = Wheel.slices[index];
    SpinResult done(String emoji, String title, String detail) =>
        SpinResult(index, emoji, title, detail);
    late SpinResult result;
    switch (slice.kind) {
      case PrizeKind.coins:
        coins += slice.amount;
        result = done(
          slice.emoji,
          '+${slice.amount} coins',
          'Spend them on outfits and voices!',
        );
      case PrizeKind.xp:
        addXp(slice.amount);
        result = done(
          slice.emoji,
          '+${slice.amount} XP',
          'You are closer to the next friend!',
        );
      case PrizeKind.snack:
        food = (food + 40).clamp(0, 100);
        joy = (joy + 10).clamp(0, 100);
        _forgive();
        result = done(slice.emoji, 'Snack box', 'Everyone is full and happy.');
      case PrizeKind.wear:
        final left = [
          for (final g in Wardrobe.items)
            if (!ownsWear(g)) g,
        ];
        if (left.isEmpty) {
          coins += 30;
          result = done('💰', '+30 coins', 'You own every outfit already!');
        } else {
          final g = left[rnd.nextInt(left.length)];
          owned = {...owned, 'wear:${g.slot}:${g.id}'};
          result = done(g.emoji, g.name, 'A new outfit for the Closet!');
        }
      case PrizeKind.voice:
        final left = [
          for (final s in VoiceStyles.all)
            if (!ownsVoice(s.id)) s,
        ];
        if (left.isEmpty) {
          coins += 30;
          result = done('💰', '+30 coins', 'You own every voice already!');
        } else {
          final s = left[rnd.nextInt(left.length)];
          owned = {...owned, 'voice:${s.id}'};
          result = done(
            s.emoji,
            '${s.name} voice',
            'Pick it in any friend\'s voice list.',
          );
        }
    }
    _bump('spin');
    _commit();
    return result;
  }

  // ---------- counters ----------
  int count(String key) => counters['n_$key'] ?? 0;
  void _bump(String key, [int by = 1]) => counters['n_$key'] = count(key) + by;

  /// Picks a random number below [size] (at most 60) that has not come up for [key] yet, and
  /// remembers it. Once every number has been used the pool starts over, so a joke, riddle or song
  /// never repeats until all of them were told.
  int pickFresh(String key, int size, Random rnd) {
    if (size <= 1) return 0;
    final all = (1 << size.clamp(1, 60)) - 1;
    var used = count('used_$key') & all;
    if (used == all) used = 0;
    final free = [
      for (var i = 0; i < size && i < 60; i++)
        if (used & (1 << i) == 0) i,
    ];
    final pick = free[rnd.nextInt(free.length)];
    counters['n_used_$key'] = used | (1 << pick);
    save();
    return pick;
  }
  // ---------- groups ----------
  // Every topic has Content.groups groups of questions. The best result of each is saved
  // (0 = never played, 1 to 3 stars) in the same counters that are stored with the game.

  int groupStars(Subject s, int g) => count('g_${s.name}_$g');

  /// How many groups of [s] have been finished at least once.
  int groupsDone(Subject s) => [
    for (var g = 0; g < Content.groups; g++)
      if (groupStars(s, g) > 0) g,
  ].length;

  /// A topic's level: one more for every group finished. Level 1 at the start, up to 11.
  int topicLevel(Subject s) => 1 + groupsDone(s);

  // ---------- difficulty levels ----------
  // Inside an age slice there are exactly three levels: Easy (groups 1-4), Medium (5-7) and Hard
  // (8-10), see Content.levelOf. Each guide remembers its own; random picks stay inside it.
  static const tierNames = ['Easy', 'Medium', 'Hard'];
  static const tierEmojis = ['🌱', '🌿', '🌳'];

  String get _tierKey => 'tier_${mainFriend ?? 'owl'}';

  /// The level (0 easy, 1 medium, 2 hard) chosen for the current guide.
  int get tier => count(_tierKey).clamp(0, 2);

  void setTier(int t) {
    counters['n_$_tierKey'] = t.clamp(0, 2);
    _commit();
  }

  /// The group numbers of level [t].
  List<int> tierGroups(int t) => [
    for (var g = 0; g < Content.groups; g++)
      if (Content.levelOf(g) == t + 1) g,
  ];

  /// True once every group of level [t] of [s] has been finished at least once.
  bool tierDone(Subject s, int t) =>
      tierGroups(t).every((g) => groupStars(s, g) > 0);

  /// How many groups of level [t] of [s] are finished.
  int tierGroupsDone(Subject s, int t) =>
      tierGroups(t).where((g) => groupStars(s, g) > 0).length;

  final Random _groupRnd = Random();

  /// Picks the group to play next at random from the chosen level. Groups never played come
  /// first, then the ones with the fewest stars, and never the same group twice in a row ([not]).
  int pickGroup(Subject s, {int? not}) {
    final taskLevel = taskTier(s);
    var pool = [
      for (final g in tierGroups(taskLevel))
        if (g != not) g,
    ];
    final fewest = pool.map((g) => taskGroupCompleted(s, g) ? 1 : 0).reduce(min);
    pool = [
      for (final g in pool)
        if ((taskGroupCompleted(s, g) ? 1 : 0) == fewest) g,
    ];
    return pool[_groupRnd.nextInt(pool.length)];
  }

  bool taskGroupCompleted(Subject s, int group) =>
      count('progress_${ageBand}_${s.name}_$group') > 0;

  /// Progress is independent for every task and age slice. Finish all groups
  /// in Easy, then Medium, then continue practising Hard.
  int taskTier(Subject s) {
    for (var level = 0; level < 2; level++) {
      if (!tierGroups(level).every((g) => taskGroupCompleted(s, g))) return level;
    }
    return 2;
  }

  /// Saves the result of a finished group (keeps the best) and returns the stars earned (0 to 3).
  int saveGroup(Subject s, int g, int score, int total) {
    final stars = total <= 0
        ? 0
        : (score == total
              ? 3
              : (score >= total * 0.6 ? 2 : (score >= 1 ? 1 : 0)));
    return saveStars(s, g, stars);
  }

  /// Saves [stars] (0 to 3) for a group if they beat the best so far; returns [stars].
  int saveStars(Subject s, int g, int stars) {
    counters['n_progress_${ageBand}_${s.name}_$g'] = 1;
    if (stars > groupStars(s, g)) {
      counters['n_g_${s.name}_$g'] = stars;
      if (groupsDone(s) == Content.groups) _bump('mastered');
    }
    _commit();
    return stars;
  }

  // ---------- story groups ----------
  // The stories are spread over Content.groups groups of five (story i is in group i % 10), and
  // a group is finished once all five have been read to the end. Reading is remembered.

  List<int> storyGroup(int g) => [
    for (var i = 0; i < kStories.length; i++)
      if (i % Content.groups == g) i,
  ];
  bool storyIsRead(int i) => count('sr_$i') > 0;
  int storyGroupRead(int g) => storyGroup(g).where(storyIsRead).length;

  /// Marks story [i] as read. Finishing the last story of a group saves the group and gives coins.
  /// Returns true when that completed a group for the first time.
  bool markStoryRead(int i) {
    if (storyIsRead(i)) return false;
    counters['n_sr_$i'] = 1;
    final g = i % Content.groups;
    var completed = false;
    if (storyGroupRead(g) == storyGroup(g).length &&
        groupStars(Subject.stories, g) == 0) {
      coins += 15;
      completed = true;
      saveStars(Subject.stories, g, 3);
    }
    _commit();
    return completed;
  }

  /// Picks a random story group: groups still to finish first, never the same twice in a row.
  int pickStoryGroup({int? not}) {
    var pool = [
      for (var g = 0; g < Content.groups; g++)
        if (g != not) g,
    ];
    final open = pool
        .where((g) => groupStars(Subject.stories, g) == 0)
        .toList();
    if (open.isNotEmpty) pool = open;
    return pool[_groupRnd.nextInt(pool.length)];
  }

  int correctOf(Subject s) => count('c_${s.name}');
  int totalOf(Subject s) => count('t_${s.name}');
  int _totalCorrect() => Subject.values.fold(0, (a, s) => a + correctOf(s));

  // ---------- achievements ----------
  late final List<(Achievement, bool Function())> _rules = [
    (
      const Achievement(
        'first',
        '🌱',
        'First Steps',
        'Answer your first question',
      ),
      () => _totalCorrect() >= 1,
    ),
    (
      const Achievement('c50', '🧠', 'Brainy Cat', '50 correct answers'),
      () => _totalCorrect() >= 50,
    ),
    (
      const Achievement('c200', '🎓', 'Little Genius', '200 correct answers'),
      () => _totalCorrect() >= 200,
    ),
    (
      const Achievement(
        'math',
        '🧮',
        'Math Wizard',
        '30 correct in Math Kitchen',
      ),
      () => correctOf(Subject.math) >= 30,
    ),
    (
      const Achievement(
        'sci',
        '🔬',
        'Little Scientist',
        '30 correct in Science',
      ),
      () => correctOf(Subject.science) >= 30,
    ),
    (
      const Achievement('lang', '🌍', 'Polyglot', '30 correct in Language Lab'),
      () => correctOf(Subject.language) >= 30,
    ),
    (
      const Achievement(
        'count',
        '🦁',
        'Safari Counter',
        '25 correct in Counting',
      ),
      () => correctOf(Subject.counting) >= 25,
    ),
    (
      const Achievement(
        'clock',
        '⏰',
        'Time Keeper',
        '20 correct in Clock Class',
      ),
      () => correctOf(Subject.clock) >= 20,
    ),
    (
      const Achievement('spell', '🐝', 'Spelling Champ', '20 words spelled'),
      () => correctOf(Subject.spelling) >= 20,
    ),
    (
      const Achievement(
        'perfect',
        '💯',
        'Perfect Round',
        'Get every question right in a round',
      ),
      () => count('perfect') >= 1,
    ),
    (
      const Achievement('mem', '🃏', 'Memory Master', 'Win 5 memory games'),
      () => count('memwin') >= 5,
    ),
    (
      const Achievement('echo', '🦜', 'Parrot Cat', 'Talk to Mimo 10 times'),
      () => count('echo') >= 10,
    ),
    (
      const Achievement(
        'speak',
        '🎤',
        'Clear Speaker',
        'Pronounce 5 phrases correctly',
      ),
      () => count('speakwin') >= 5,
    ),
    (
      const Achievement('story', '📚', 'Story Lover', 'Listen to 3 stories'),
      () => count('story') >= 3,
    ),
    (
      const Achievement('shop', '🛍️', 'Shopper', 'Get something in the shop'),
      () => count('buy') >= 1,
    ),
    (
      const Achievement('streak3', '🔥', 'On Fire', '3 day streak'),
      () => streak >= 3,
    ),
    (
      const Achievement('streak7', '🏅', 'Weekly Hero', '7 day streak'),
      () => streak >= 7,
    ),
    (
      const Achievement('lvl5', '⭐', 'Level 5', 'Reach level 5'),
      () => level >= 5,
    ),
  ];

  List<Achievement> get achievements => _rules.map((r) => r.$1).toList();

  void _check() {
    for (final (a, f) in _rules) {
      if (!unlocked.contains(a.id) && f()) {
        unlocked = {...unlocked, a.id};
        coins += 15;
        banner = a;
      }
    }
  }

  // ---------- events ----------
  void addXp(int n) {
    final before = level;
    xp += n;
    if (level > before) {
      final fresh = [
        for (var l = before + 1; l <= level; l++) ...Friends.unlockedAt(l),
      ];
      banner = Achievement(
        'lvl',
        fresh.isEmpty ? '⬆️' : fresh.first.emoji,
        'Level $level!',
        fresh.isEmpty
            ? '$name is getting smarter!'
            : 'New friend unlocked: ${fresh.map((f) => '${f.name} the ${f.toon.name} (${f.role})').join(' and ')}! Meet them in Friends.',
      );
    }
  }

  void _commit() {
    _check();
    save();
    notifyListeners();
  }

  void recordAnswer(Subject s, bool ok) {
    _bump('t_${s.name}');
    if (ok) {
      _bump('c_${s.name}');
      coins += 3;
      addXp(10);
      smarts = (smarts + 4).clamp(0, 100);
      joy = (joy + 2).clamp(0, 100);
      if (s == Subject.math) food = (food + 8).clamp(0, 100);
      todayCorrect++;
      if (todayCorrect >= dailyGoal && !goalClaimed) {
        goalClaimed = true;
        coins += 20;
      }
    } else {
      joy = (joy - 2).clamp(0, 100);
    }
    _commit();
  }

  void finishRound(Subject s, int score, int total) {
    if (total > 0 && score == total) {
      _bump('perfect');
      coins += 10;
    }
    _commit();
  }

  void winMemory() {
    _bump('memwin');
    coins += 10;
    addXp(25);
    joy = (joy + 15).clamp(0, 100);
    smarts = (smarts + 8).clamp(0, 100);
    _bump('t_${Subject.memory.name}');
    _bump('c_${Subject.memory.name}');
    _commit();
  }

  void echoUsed() {
    _bump('echo');
    coins += 1;
    addXp(3);
    joy = (joy + 3).clamp(0, 100);
    _commit();
  }

  void speakResult(bool ok) {
    _bump('t_${Subject.echo.name}');
    if (ok) {
      _bump('speakwin');
      _bump('c_${Subject.echo.name}');
      coins += 5;
      addXp(15);
      smarts = (smarts + 5).clamp(0, 100);
    }
    _commit();
  }

  void storyRead() {
    _bump('story');
    addXp(10);
    smarts = (smarts + 10).clamp(0, 100);
    joy = (joy + 5).clamp(0, 100);
    _commit();
  }

  void touch({int joyAdd = 0, int smartsAdd = 0}) {
    joy = (joy + joyAdd).clamp(0, 100);
    smarts = (smarts + smartsAdd).clamp(0, 100);
    notifyListeners();
  }

  /// Coins given as a reward (a watched video).
  void giveCoins(int n) {
    coins += n;
    _commit();
  }

  bool spend(int n) {
    if (coins < n) return false;
    coins -= n;
    save();
    notifyListeners();
    return true;
  }

  void tick() {
    if (sleeping) {
      energy = (energy + 3).clamp(0, 100);
    } else {
      food = (food - 1).clamp(0, 100);
      joy = (joy - 1).clamp(0, 100);
      energy = (energy - 1).clamp(0, 100);
    }
    save();
    notifyListeners();
  }

  void setSleeping(bool v) {
    sleeping = v;
    notifyListeners();
  }

  void shake() {
    shakeKey++;
    notifyListeners();
  }

  void dismissBanner() {
    banner = null;
    notifyListeners();
  }

  /// A slap on the face: the guide is hurt and loses some joy until he is fed.
  void slap() {
    hurt = true;
    joy = (joy - 12).clamp(0, 100);
    sp.setBool('hurt', true);
    _commit();
  }

  void _forgive() {
    if (!hurt) return;
    hurt = false;
    sp.setBool('hurt', false);
  }

  // ---------- shop ----------
  bool buy(ShopItem item) {
    if (!spend(item.price)) return false;
    _bump('buy');
    if (item.consumable) {
      food = (food + item.food).clamp(0, 100);
      if (item.food > 0) _forgive();
      energy = (energy + item.energy).clamp(0, 100);
      joy = (joy + item.joy).clamp(0, 100);
      smarts = (smarts + item.smarts).clamp(0, 100);
      addXp(2);
    } else {
      owned = {...owned, '${item.slot}:${item.id}'};
      wear(item.slot, item.id);
    }
    _commit();
    return true;
  }

  static List<String> _validTeam(List<String>? saved) {
    final ids = {for (final f in Friends.all) f.id};
    if (saved != null &&
        saved.length == 2 &&
        saved.every(ids.contains) &&
        saved[0] != saved[1])
      return saved;
    return ['owl', 'hedgehog'];
  }

  /// The voice styles a friend may use (only ones you own). More than one means the voice changes
  /// while talking.
  List<String> voicesFor(String friendId) {
    final list = (voices[friendId] ?? Friends.byId(friendId).voices)
        .where(ownsVoice)
        .toList();
    return list.isEmpty ? ['sweet'] : list;
  }

  void setVoices(String friendId, List<String> styles) {
    voices[friendId] = styles;
    save();
    notifyListeners();
  }

  static const outfitSlots = ['hat', 'glass', 'face', 'neck', 'body'];

  /// What [who] (a friend id, or 'mimo') wears in [slot]; '' when nothing.
  String wornBy(String who, String slot) =>
      who == 'mimo' ? worn(slot) : (friendOutfits['$who:$slot'] ?? '');

  void wearOn(String who, String slot, String id) {
    if (who == 'mimo') {
      wear(slot, id);
      return;
    }
    if (id.isEmpty) {
      friendOutfits.remove('$who:$slot');
    } else {
      friendOutfits['$who:$slot'] = id;
    }
    save();
    notifyListeners();
  }

  /// Everything a friend wears, as slot -> outfit id, without the empty slots.
  Map<String, String> outfitOf(String who) => {
    for (final s in outfitSlots)
      if (wornBy(who, s).isNotEmpty) s: wornBy(who, s),
  };

  bool isUnlocked(Friend f) => f.id == mainFriend || level >= f.unlockLevel;

  bool get needsSetup => !setupDone;

  void setSenseConsent(bool allowed) {
    senseConsent = allowed;
    save();
    notifyListeners();
  }

  /// Picks the guide character. It goes on stage first, next to Pip (or Ollie if Pip is the guide).
  void chooseGuide(String id) {
    mainFriend = id;
    final partner = id == 'hedgehog' ? 'owl' : 'hedgehog';
    team = [id, partner];
    seenFriends = {...seenFriends, id};
    save();
    notifyListeners();
  }

  /// Ends the first-run setup with the language to learn.
  void completeSetup(String lang) {
    targetLang = lang;
    setupDone = true;
    save();
    notifyListeners();
  }

  /// Friends unlocked but not yet opened in the roster.
  int get newFriends => Friends.all
      .where((f) => isUnlocked(f) && !seenFriends.contains(f.id))
      .length;

  void markFriendsSeen() {
    seenFriends = {
      for (final f in Friends.all)
        if (isUnlocked(f)) f.id,
    };
    save();
    notifyListeners();
  }

  /// Puts an unlocked friend on stage in place of the one who has been there longest.
  bool putOnStage(Friend f) {
    if (!isUnlocked(f)) return false;
    if (team.contains(f.id)) return true;
    team = [team[1], f.id];
    save();
    notifyListeners();
    return true;
  }

  bool owns(ShopItem i) =>
      owned.contains('${i.slot}:${i.id}') || (i.slot == 'fur' && i.price == 0);

  bool equipped(ShopItem i) => switch (i.slot) {
    'hat' => hat == i.id,
    'glass' => glass == i.id,
    'neck' => neck == i.id,
    'fur' => fur == i.id,
    _ => false,
  };

  /// What Mimo is wearing in [slot] ('' when nothing).
  String worn(String slot) => switch (slot) {
    'hat' => hat,
    'glass' => glass,
    'neck' => neck,
    'body' => body,
    'face' => face,
    'fur' => fur,
    _ => '',
  };

  void wear(String slot, String id) {
    switch (slot) {
      case 'hat':
        hat = id;
      case 'glass':
        glass = id;
      case 'neck':
        neck = id;
      case 'body':
        body = id;
      case 'face':
        face = id;
      case 'fur':
        if (id.isNotEmpty) fur = id;
    }
    save();
    notifyListeners();
  }

  void update(void Function() change) {
    change();
    save();
    notifyListeners();
  }

  // ---------- persistence ----------
  void save() {
    sp.setString('name', name);
    sp.setInt('coins', coins);
    sp.setInt('xp', xp);
    sp.setInt('food', food);
    sp.setInt('energy', energy);
    sp.setInt('joy', joy);
    sp.setInt('smarts', smarts);
    sp.setInt('streak', streak);
    sp.setInt('todayCorrect', todayCorrect);
    sp.setBool('goalClaimed', goalClaimed);
    sp.setBool('sound', sound);
    sp.setString('targetLang', targetLang);
    final main = mainFriend;
    if (main == null) {
      sp.remove('mainFriend');
    } else {
      sp.setString('mainFriend', main);
    }
    sp.setBool('setupDone', setupDone);
    sp.setString('storyTrans', storyTrans);
    sp.setBool('remindersOn', remindersOn);
    sp.setBool('reminderAsked', reminderAsked);
    sp.setBool('reminderAllowed', reminderAllowed);
    final years = age;
    if (years == null) {
      sp.remove('age');
    } else {
      sp.setInt('age', years);
    }
    final consent = senseConsent;
    if (consent == null) {
      sp.remove('senseConsent');
    } else {
      sp.setBool('senseConsent', consent);
    }
    sp.setDouble('pitch', pitch);
    sp.setInt('dailyGoal', dailyGoal);
    sp.setString('hat', hat);
    sp.setString('glass', glass);
    sp.setString('neck', neck);
    sp.setString('body', body);
    sp.setString('face', face);
    sp.setString('fur', fur);
    sp.setInt('lastFeedDay', lastFeedDay);
    sp.setInt('feedStreak', feedStreak);
    sp.setInt('lastBathDay', lastBathDay);
    sp.setInt('lastSpinDay', lastSpinDay);
    sp.setStringList('team', team);
    sp.setStringList('seenFriends', seenFriends.toList());
    voices.forEach((id, styles) => sp.setStringList('voices_$id', styles));
    sp.setStringList('outfits', [
      for (final e in friendOutfits.entries) '${e.key}=${e.value}',
    ]);
    sp.setStringList('owned', owned.toList());
    sp.setStringList('unlocked', unlocked.toList());
    sp.setInt('ts', DateTime.now().millisecondsSinceEpoch);
    counters.forEach((k, v) => sp.setInt(k, v));
  }

  Future<void> resetAll() async {
    await sp.clear();
    counters.clear();
    hurt = false;
    name = 'Mimo';
    coins = 20;
    xp = 0;
    food = 70;
    energy = 80;
    joy = 70;
    smarts = 30;
    streak = 1;
    todayCorrect = 0;
    goalClaimed = false;
    hat = '';
    glass = '';
    neck = '';
    body = '';
    face = '';
    fur = 'gray';
    owned = {'fur:gray'};
    team = ['owl', 'hedgehog'];
    seenFriends = {'owl', 'hedgehog'};
    mainFriend = null;
    setupDone = false;
    age = null;
    storyTrans = 'ar';
    remindersOn = true;
    reminderAsked = false;
    reminderAllowed = false;
    senseConsent = null;
    voices.clear();
    friendOutfits.clear();
    lastFeedDay = -1;
    feedStreak = 0;
    lastBathDay = -100;
    lastSpinDay = -1;
    unlocked = {};
    sp.setInt('day', DateTime.now().millisecondsSinceEpoch ~/ 86400000);
    save();
    notifyListeners();
  }
}
