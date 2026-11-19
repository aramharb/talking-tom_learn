import 'dart:math';

import 'package:flutter/material.dart';

import 'cat_gear.dart';

// Everything about earning and spending points: feeding, bathing, the prize wheel and prices.

class Care {
  /// Points for the daily feeding, and the extra points for each day in a row (up to [feedMaxBonus]).
  static const feedBase = 10, feedStreakStep = 2, feedMaxBonus = 10;

  /// Points for a bath, and how many days must pass before the next one.
  static const bathReward = 25, bathEveryDays = 3;
}

/// What a feeding or a bath paid out.
class CareReward {
  final int coins;
  final int streak; // days in a row (feeding only)
  const CareReward(this.coins, {this.streak = 0});
}

enum PrizeKind { coins, xp, wear, voice, snack }

/// One wedge of the prize wheel.
class WheelSlice {
  final PrizeKind kind;
  final int amount;
  final String emoji, label;
  final int weight; // how likely it is, out of 100
  final Color color;
  const WheelSlice(this.kind, this.amount, this.emoji, this.label, this.weight, this.color);
}

class Wheel {
  /// What one extra spin costs after the free daily spin.
  static const extraSpinCost = 20;

  /// Clockwise from the top. Every wedge pays something, so every spin is a win.
  static const slices = [
    WheelSlice(PrizeKind.coins, 5, '🪙', '5 coins', 24, Color(0xFF66BB6A)),
    WheelSlice(PrizeKind.wear, 0, '👒', 'New outfit', 10, Color(0xFFAB47BC)),
    WheelSlice(PrizeKind.coins, 10, '🪙', '10 coins', 22, Color(0xFF42A5F5)),
    WheelSlice(PrizeKind.voice, 0, '🎙️', 'New voice', 8, Color(0xFFEC407A)),
    WheelSlice(PrizeKind.coins, 20, '💰', '20 coins', 14, Color(0xFFFFA726)),
    WheelSlice(PrizeKind.snack, 0, '🍎', 'Snack box', 6, Color(0xFFEF5350)),
    WheelSlice(PrizeKind.coins, 50, '💎', '50 coins', 5, Color(0xFF26C6DA)),
    WheelSlice(PrizeKind.xp, 15, '⭐', '15 XP', 11, Color(0xFFFFCA28)),
  ];

  /// The index of a wedge chosen by weight.
  static int pick(Random rnd) {
    final total = slices.fold<int>(0, (a, s) => a + s.weight);
    var roll = rnd.nextInt(total);
    for (var i = 0; i < slices.length; i++) {
      roll -= slices[i].weight;
      if (roll < 0) return i;
    }
    return 0;
  }
}

/// What a spin landed on and what was actually given (a duplicate outfit turns into coins).
class SpinResult {
  final int slice;
  final String emoji, title, detail;
  const SpinResult(this.slice, this.emoji, this.title, this.detail);
}

class Prices {
  /// The starter outfits are free. Everything else is bought with points or won on the wheel.
  static const _free = {'cap', 'party', 'round', 'bow', 'tie'};
  static const _special = {'crown': 120, 'hero': 90, 'hotdog': 70, 'unicorn': 90, 'wizard': 80, 'tux': 80, 'prop': 60, 'monocle': 60};
  static const _bySlot = {'hat': 40, 'glass': 35, 'face': 30, 'neck': 30, 'body': 55};

  static int wear(Gear g) {
    if (_free.contains(g.id)) return 0;
    return _special[g.id] ?? _bySlot[g.slot] ?? 40;
  }
}
