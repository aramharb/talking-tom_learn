import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'content.dart';

class ShopItem {
  final String id, slot, name, emoji;
  final int price, food, energy, joy, smarts;
  const ShopItem(this.id, this.slot, this.name, this.emoji, this.price,
      {this.food = 0, this.energy = 0, this.joy = 0, this.smarts = 0});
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
    ShopItem('brainfood', 'food', 'Brain Berries', '🫐', 10, food: 15, smarts: 25),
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
    ShopItem('orange', 'fur', 'Orange Fur', '🟧', 0),
    ShopItem('gray', 'fur', 'Gray Fur', '⬜', 15),
    ShopItem('white', 'fur', 'Snow Fur', '🤍', 15),
    ShopItem('black', 'fur', 'Night Fur', '🖤', 15),
    ShopItem('pink', 'fur', 'Pink Fur', '🩷', 25),
    ShopItem('blue', 'fur', 'Blue Fur', '💙', 25),
  ];

  static Color furColor(String id) => switch (id) {
        'gray' => const Color(0xFF9E9E9E),
        'white' => const Color(0xFFF5F5F5),
        'black' => const Color(0xFF424242),
        'pink' => const Color(0xFFF48FB1),
        'blue' => const Color(0xFF64B5F6),
        _ => const Color(0xFFFFA726),
      };
}

/// Everything about the player and the pet. Persisted with SharedPreferences.
class GameState extends ChangeNotifier {
  final SharedPreferences sp;

  String name;
  int coins, xp, food, energy, joy, smarts, streak, todayCorrect, difficulty, dailyGoal;
  bool goalClaimed, sound;
  String targetLang, hat, glass, neck, fur;
  double pitch;
  Set<String> owned, unlocked;
  final Map<String, int> counters = {};

  // not persisted
  bool sleeping = false;
  bool greeted = false;
  bool dailyGift = false;
  Achievement? banner;
  int shakeKey = 0;

  GameState._(this.sp)
      : name = sp.getString('name') ?? 'Mimo',
        coins = sp.getInt('coins') ?? 20,
        xp = sp.getInt('xp') ?? 0,
        food = sp.getInt('food') ?? 70,
        energy = sp.getInt('energy') ?? 80,
        joy = sp.getInt('joy') ?? 70,
        smarts = sp.getInt('smarts') ?? 30,
        streak = sp.getInt('streak') ?? 0,
        todayCorrect = sp.getInt('todayCorrect') ?? 0,
        goalClaimed = sp.getBool('goalClaimed') ?? false,
        sound = sp.getBool('sound') ?? true,
        difficulty = sp.getInt('difficulty') ?? 1,
        targetLang = sp.getString('targetLang') ?? 'fr',
        pitch = sp.getDouble('pitch') ?? 1.4,
        dailyGoal = sp.getInt('dailyGoal') ?? 10,
        hat = sp.getString('hat') ?? '',
        glass = sp.getString('glass') ?? '',
        neck = sp.getString('neck') ?? '',
        fur = sp.getString('fur') ?? 'orange',
        owned = (sp.getStringList('owned') ?? ['fur:orange']).toSet(),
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

  // ---------- counters ----------
  int count(String key) => counters['n_$key'] ?? 0;
  void _bump(String key, [int by = 1]) => counters['n_$key'] = count(key) + by;
  int correctOf(Subject s) => count('c_${s.name}');
  int totalOf(Subject s) => count('t_${s.name}');
  int _totalCorrect() => Subject.values.fold(0, (a, s) => a + correctOf(s));

  // ---------- achievements ----------
  late final List<(Achievement, bool Function())> _rules = [
    (const Achievement('first', '🌱', 'First Steps', 'Answer your first question'), () => _totalCorrect() >= 1),
    (const Achievement('c50', '🧠', 'Brainy Cat', '50 correct answers'), () => _totalCorrect() >= 50),
    (const Achievement('c200', '🎓', 'Little Genius', '200 correct answers'), () => _totalCorrect() >= 200),
    (const Achievement('math', '🧮', 'Math Wizard', '30 correct in Math Kitchen'), () => correctOf(Subject.math) >= 30),
    (const Achievement('sci', '🔬', 'Little Scientist', '30 correct in Science'), () => correctOf(Subject.science) >= 30),
    (const Achievement('lang', '🌍', 'Polyglot', '30 correct in Language Lab'), () => correctOf(Subject.language) >= 30),
    (const Achievement('count', '🦁', 'Safari Counter', '25 correct in Counting'), () => correctOf(Subject.counting) >= 25),
    (const Achievement('clock', '⏰', 'Time Keeper', '20 correct in Clock Class'), () => correctOf(Subject.clock) >= 20),
    (const Achievement('spell', '🐝', 'Spelling Champ', '20 words spelled'), () => correctOf(Subject.spelling) >= 20),
    (const Achievement('perfect', '💯', 'Perfect Round', 'Get every question right in a round'), () => count('perfect') >= 1),
    (const Achievement('mem', '🃏', 'Memory Master', 'Win 5 memory games'), () => count('memwin') >= 5),
    (const Achievement('echo', '🦜', 'Parrot Cat', 'Talk to Mimo 10 times'), () => count('echo') >= 10),
    (const Achievement('speak', '🎤', 'Clear Speaker', 'Pronounce 5 phrases correctly'), () => count('speakwin') >= 5),
    (const Achievement('story', '📚', 'Story Lover', 'Listen to 3 stories'), () => count('story') >= 3),
    (const Achievement('shop', '🛍️', 'Shopper', 'Buy something in the shop'), () => count('buy') >= 1),
    (const Achievement('streak3', '🔥', 'On Fire', '3 day streak'), () => streak >= 3),
    (const Achievement('streak7', '🏅', 'Weekly Hero', '7 day streak'), () => streak >= 7),
    (const Achievement('lvl5', '⭐', 'Level 5', 'Reach level 5'), () => level >= 5),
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
    if (level > before) banner = Achievement('lvl', '⬆️', 'Level $level!', '$name is getting smarter!');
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

  // ---------- shop ----------
  bool buy(ShopItem item) {
    if (!spend(item.price)) return false;
    _bump('buy');
    if (item.consumable) {
      food = (food + item.food).clamp(0, 100);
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

  bool owns(ShopItem i) => owned.contains('${i.slot}:${i.id}') || (i.slot == 'fur' && i.price == 0);

  bool equipped(ShopItem i) => switch (i.slot) {
        'hat' => hat == i.id,
        'glass' => glass == i.id,
        'neck' => neck == i.id,
        'fur' => fur == i.id,
        _ => false,
      };

  void wear(String slot, String id) {
    switch (slot) {
      case 'hat':
        hat = id;
      case 'glass':
        glass = id;
      case 'neck':
        neck = id;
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
    sp.setInt('difficulty', difficulty);
    sp.setString('targetLang', targetLang);
    sp.setDouble('pitch', pitch);
    sp.setInt('dailyGoal', dailyGoal);
    sp.setString('hat', hat);
    sp.setString('glass', glass);
    sp.setString('neck', neck);
    sp.setString('fur', fur);
    sp.setStringList('owned', owned.toList());
    sp.setStringList('unlocked', unlocked.toList());
    sp.setInt('ts', DateTime.now().millisecondsSinceEpoch);
    counters.forEach((k, v) => sp.setInt(k, v));
  }

  Future<void> resetAll() async {
    await sp.clear();
    counters.clear();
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
    fur = 'orange';
    owned = {'fur:orange'};
    unlocked = {};
    sp.setInt('day', DateTime.now().millisecondsSinceEpoch ~/ 86400000);
    save();
    notifyListeners();
  }
}
