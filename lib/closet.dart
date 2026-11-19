import 'dart:math';

import 'package:flutter/material.dart';

import 'cat_gear.dart';
import 'friends.dart';
import 'game_state.dart';
import 'mimo_cat.dart';
import 'rewards.dart';
import 'toon.dart';
import 'widgets.dart';

/// The closet: dress Mimo in unlocked outfits or buy new clothes with points.
class ClosetScreen extends StatefulWidget {
  final AppCtx app;
  const ClosetScreen(this.app, {super.key});
  @override
  State<ClosetScreen> createState() => _ClosetScreenState();
}

class _ClosetScreenState extends State<ClosetScreen> with SingleTickerProviderStateMixin {
  AppCtx get app => widget.app;
  late final AnimationController _clock = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();
  int _cheerMs = 0;

  /// The character being dressed: the guide chosen at the start, or Mimo before there is one.
  Friend? get _guide => app.game.mainFriend == null ? null : Friends.byId(app.game.mainFriend!);
  String get who => _guide?.id ?? 'mimo';

  /// Outfit tabs this character can use (fur colors are Mimo's; an octopus has no torso).
  List<List<String>> get _slots => [
        for (final s in Wardrobe.slots)
          if (_guide == null || GearFits.canWear(_guide!.toon, s[0])) s,
      ];

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }
  final Random _rnd = Random();
  String slot = 'hat';
  Mood mood = Mood.normal;
  int reactKey = 0;

  static const _lines = [
    'Do I look fancy?',
    'Meow! I love it!',
    'I feel so silly!',
    'Take a photo, quick!',
    'This is my best look!',
    'Very stylish, right?',
    'Hehe, I look ridiculous!',
  ];

  List<_Entry> get _entries {
    if (slot == 'fur') {
      return [
        for (final i in Catalog.items.where((i) => i.slot == 'fur')) _Entry(i.id, i.name, i.emoji),
      ];
    }
    return [
      for (final g in Wardrobe.items.where((g) => g.slot == slot))
        _Entry(g.id, g.name, g.emoji, price: Prices.wear(g), locked: !app.game.ownsWear(g)),
    ];
  }

  void _react() => setState(() {
        mood = Mood.happy;
        reactKey++;
        _cheerMs = DateTime.now().millisecondsSinceEpoch;
      });

  /// The big picture at the top: the guide wearing what has been picked (cheering for a moment
  /// after each change), or Mimo.
  Widget _preview() {
    final f = _guide;
    if (f == null) return MimoHere(app, mood, reactKey: reactKey);
    return LayoutBuilder(builder: (context, box) {
      final size = box.maxWidth < box.maxHeight ? box.maxWidth : box.maxHeight;
      return Center(
        child: ToonCharacter(
          toon: f.toon,
          size: size,
          clock: _clock,
          outfit: app.game.outfitOf(f.id),
          stateOf: () {
            final now = DateTime.now().millisecondsSinceEpoch;
            final s = ToonIdle.of(f.toon, now);
            if (now - _cheerMs < 1800) {
              s.smile = 1;
              s.talk = 0.4;
              s.bob -= 10 * (now / 140 % 2 - 1).abs();
              s.armL += 40;
              s.armR -= 40;
            }
            return s;
          },
        ),
      );
    });
  }

  void _pick(_Entry e) {
    final g = app.game;

    if (slot == 'fur') {
      final item = Catalog.items.firstWhere((i) => i.id == e.id && i.slot == 'fur', orElse: () => Catalog.items.first);
      if (!g.owns(item)) {
        _askBuy(e.name, item.price, () {
          if (g.buy(item)) {
            _react();
            app.voice.say("Wow! I love my new fur!", pitch: 1.6);
          } else {
            app.voice.say("You need ${item.price} coins!");
          }
        });
        return;
      }
      g.wear('fur', e.id);
      _react();
      app.voice.say(_lines[_rnd.nextInt(_lines.length)], pitch: 1.6);
      return;
    }

    final gearList = Wardrobe.items.where((i) => i.id == e.id && i.slot == slot).toList();
    if (gearList.isNotEmpty) {
      final gear = gearList.first;
      if (!g.ownsWear(gear)) {
        final price = Prices.wear(gear);
        _askBuy(gear.name, price, () {
          if (g.buyWear(gear)) {
            g.wearOn(who, slot, gear.id);
            _react();
            app.voice.say("Wow! I love my new outfit!", pitch: 1.6);
          } else {
            app.voice.say("You need $price coins!");
          }
        });
        return;
      }
    }

    if (g.wornBy(who, slot) == e.id) {
      g.wearOn(who, slot, '');
      return;
    }
    g.wearOn(who, slot, e.id);
    _react();
    app.voice.say(_lines[_rnd.nextInt(_lines.length)], pitch: 1.6);
  }

  void _askBuy(String name, int price, VoidCallback onConfirm) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('🛍️ Unlock $name?'),
        content: Text('Unlock $name for $price coins?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(c);
              onConfirm();
            },
            child: Text('Unlock ($price🪙)'),
          ),
        ],
      ),
    );
  }

  void _surprise() {
    final g = app.game;
    for (final s in GameState.outfitSlots) {
      if (_guide != null && !GearFits.canWear(_guide!.toon, s)) continue;
      // only things you own; about one slot in four stays empty so it is not always chaos
      final options = Wardrobe.items.where((i) => i.slot == s && g.ownsWear(i)).toList();
      g.wearOn(who, s, options.isEmpty || _rnd.nextInt(4) == 0 ? '' : options[_rnd.nextInt(options.length)].id);
    }
    _react();
    app.voice.say('Ta-da! What a look!', pitch: 1.7);
  }

  void _clear() {
    final g = app.game;
    for (final s in GameState.outfitSlots) {
      g.wearOn(who, s, '');
    }
    app.voice.say('Brrr, it is chilly in here!', pitch: 1.4);
  }

  bool _isOwned(_Entry e) {
    final g = app.game;
    if (slot == 'fur') {
      final item = Catalog.items.firstWhere((i) => i.id == e.id && i.slot == 'fur', orElse: () => Catalog.items.first);
      return g.owns(item);
    }
    final gearList = Wardrobe.items.where((i) => i.id == e.id && i.slot == slot).toList();
    if (gearList.isNotEmpty) {
      return g.ownsWear(gearList.first);
    }
    return true;
  }

  int _getPrice(_Entry e) {
    if (slot == 'fur') {
      final item = Catalog.items.firstWhere((i) => i.id == e.id && i.slot == 'fur', orElse: () => Catalog.items.first);
      return item.price;
    }
    final gearList = Wardrobe.items.where((i) => i.id == e.id && i.slot == slot).toList();
    if (gearList.isNotEmpty) {
      return Prices.wear(gearList.first);
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Live(app, (context) {
      final g = app.game;
      return ScreenScaffold('Closet', '👗', app, [
        Center(
          child: Container(
            height: 330,
            margin: const EdgeInsets.only(top: 4, bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFC96F4A), Color(0xFF9C4A32)],
              ),
            ),
            child: _preview(),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final s in _slots)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: MChip(s[1], bg: slot == s[0] ? kMint : Colors.white, onTap: () => setState(() => slot = s[0])),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in _entries)
              _Tile(
                e,
                selected: g.wornBy(who, slot) == e.id,
                owned: _isOwned(e),
                price: _getPrice(e),
                onTap: () => _pick(e),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: BigButton('🎲 Surprise me', _surprise, color: kTeal)),
          const SizedBox(width: 10),
          Expanded(child: BigButton('🧺 Take it off', _clear, color: kRose)),
        ]),
      ]);
    });
  }
}

class _Entry {
  final String id, name, emoji;
  final int price;
  final bool locked;
  const _Entry(this.id, this.name, this.emoji, {this.price = 0, this.locked = false});
}

class _Tile extends StatelessWidget {
  final _Entry e;
  final bool selected;
  final bool owned;
  final int price;
  final VoidCallback onTap;
  const _Tile(this.e, {required this.selected, required this.owned, required this.price, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? kMint : (owned ? Colors.white : const Color(0xFFFFF3E0)),
      elevation: selected ? 4 : 2,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          width: 100,
          height: 90,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(e.emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  e.name,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kInk),
                ),
              ),
              if (!owned && price > 0)
                Text(
                  '🔒 $price🪙',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFFE65100)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
