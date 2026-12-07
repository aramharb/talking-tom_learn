import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/adaptive.dart';

void main() {
  test('one mistake and sustained correct answers do not lower difficulty', () {
    final tracker = AdaptiveTracker();
    expect(tracker.record('spelling', false, 100, now: 0), Advice.none);
    for (var i = 1; i < 30; i++) {
      expect(tracker.record('spelling', true, 30000, now: i * 10000),
          Advice.none);
    }
  });

  test('poor answers need both a sample window and sustained trouble', () {
    final tracker = AdaptiveTracker();
    for (var i = 0; i < 6; i++) {
      expect(tracker.record('memory', false, 100, now: i * 1000),
          Advice.none);
    }
    expect(tracker.record('memory', false, 100, now: 49999), Advice.none);
    expect(tracker.record('memory', false, 100, now: 50000), Advice.hint);
    expect(tracker.record('memory', false, 100, now: 50001), Advice.none);
  });

  test('a struggling game does not supply samples to another game', () {
    final tracker = AdaptiveTracker();
    for (var i = 0; i < 6; i++) {
      tracker.record('memory', false, 100, now: i * 1000);
    }
    expect(tracker.record('spelling', false, 100, now: 50000), Advice.none);
    expect(tracker.record('memory', false, 100, now: 50000), Advice.hint);
  });

  test('expired poor performance cannot trigger advice', () {
    final tracker = AdaptiveTracker();
    for (var i = 0; i < 6; i++) {
      tracker.record('memory', false, 100, now: i * 1000);
    }
    expect(tracker.record('memory', false, 100, now: 246000), Advice.none);
  });

  test('continued trouble offers one easier step after the hint cooldown', () {
    final tracker = AdaptiveTracker();
    for (var i = 0; i < 6; i++) {
      tracker.record('memory', false, 100, now: i * 1000);
    }
    expect(tracker.record('memory', false, 100, now: 50000), Advice.hint);
    for (var i = 0; i < 6; i++) {
      expect(tracker.record('memory', false, 100, now: 51000 + i * 1000),
          Advice.none);
    }
    expect(tracker.record('memory', false, 100, now: 229999), Advice.none);
    expect(tracker.record('memory', false, 100, now: 230000), Advice.easier);
  });
}
