/// Adaptive difficulty: watches how a child is doing in each game over a rolling time window and,
/// only when the trouble lasts, suggests a gentle help (never after one mistake, never as a
/// punishment). All the numbers are constants here so they are easy to tune.
class AdaptiveConfig {
  /// How far back answers count.
  static const windowMs = 4 * 60 * 1000;

  /// At least this many answers in the window before anything can be decided (so one or two
  /// mistakes never matter).
  static const minAnswers = 6;

  /// Accuracy (right answers / all answers) below this counts as struggling.
  static const accuracyThreshold = 0.45;

  /// An average answer slower than this also counts as struggling, but only together with
  /// accuracy below [slowAccuracy].
  static const slowResponseMs = 20000;
  static const slowAccuracy = 0.6;

  /// The trouble must last this long (from the first struggling answer) before we respond.
  static const sustainMs = 45 * 1000;

  /// After a response, this long without another one for the same game.
  static const cooldownMs = 3 * 60 * 1000;
}

/// What to do for a struggling child.
enum Advice {
  /// Doing fine.
  none,

  /// Offer a hint and some encouragement.
  hint,

  /// Offer easier questions (one level down).
  easier,
}

class _Sample {
  final int at;
  final bool ok;
  final int responseMs;
  const _Sample(this.at, this.ok, this.responseMs);
}

/// Keeps a rolling window of answers per game. Not saved: it only looks at the current play.
class AdaptiveTracker {
  final Map<String, List<_Sample>> _samples = {};
  final Map<String, int> _strugglingSince = {};
  final Map<String, int> _lastAdviceAt = {};
  final Map<String, int> _hintsGiven = {};

  static int _now() => DateTime.now().millisecondsSinceEpoch;

  /// Records one answer of [game] and returns the advice for it. [now] is only for tests.
  Advice record(String game, bool ok, int responseMs, {int? now}) {
    final t = now ?? _now();
    final list = _samples.putIfAbsent(game, () => []);
    list.add(_Sample(t, ok, responseMs));
    list.removeWhere((s) => t - s.at > AdaptiveConfig.windowMs);

    if (list.length < AdaptiveConfig.minAnswers) {
      _strugglingSince.remove(game);
      return Advice.none;
    }
    final accuracy = list.where((s) => s.ok).length / list.length;
    final avgMs = list.fold<int>(0, (a, s) => a + s.responseMs) / list.length;
    final struggling =
        accuracy < AdaptiveConfig.accuracyThreshold ||
        (avgMs > AdaptiveConfig.slowResponseMs &&
            accuracy < AdaptiveConfig.slowAccuracy);
    if (!struggling) {
      _strugglingSince.remove(game);
      _hintsGiven.remove(game);
      return Advice.none;
    }
    final since = _strugglingSince.putIfAbsent(game, () => t);
    if (t - since < AdaptiveConfig.sustainMs) return Advice.none;
    final last = _lastAdviceAt[game];
    if (last != null && t - last < AdaptiveConfig.cooldownMs)
      return Advice.none;

    // first an encouraging hint; if the trouble goes on, easier questions
    _lastAdviceAt[game] = t;
    _strugglingSince.remove(game);
    list.clear();
    final given = _hintsGiven[game] ?? 0;
    if (given == 0) {
      _hintsGiven[game] = 1;
      return Advice.hint;
    }
    _hintsGiven[game] = 0;
    return Advice.easier;
  }

  /// Forgets everything about [game] (for example after the level changed).
  void reset(String game) {
    _samples.remove(game);
    _strugglingSince.remove(game);
    _hintsGiven.remove(game);
  }
}

/// Friendly wording for each piece of advice. Nothing here says "wrong", "fail" or "bad".
class CoachWords {
  static const hint = [
    'Take your time, there is no hurry! Tap the sound button to hear it again. You can do it!',
    'You are doing great! Look at the picture carefully, and think it over slowly.',
    'Every try makes your brain stronger! Listen once more, then pick.',
  ];
  static const easier = [
    'Let us warm up with some easier ones. You are getting better with every try!',
    'How about a smaller step? Easy ones are fun, and you can go up again any time.',
  ];
}
