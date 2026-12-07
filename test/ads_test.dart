import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/ads.dart';

void main() {
  testWidgets('a failed ad load is tried again, waiting longer each time', (tester) async {
    final retry = AdRetry();
    var loads = 0;
    void load() => loads++;

    for (final wait in [...AdRetry.delays, AdRetry.delays.last]) {
      final before = loads;
      retry.failed(load);
      await tester.pump(wait - const Duration(seconds: 1));
      expect(loads, before, reason: 'too early after $wait');
      await tester.pump(const Duration(seconds: 1));
      expect(loads, before + 1);
    }
  });

  testWidgets('a reset drops the waiting retry and starts from the shortest wait', (tester) async {
    final retry = AdRetry();
    var loads = 0;
    void load() => loads++;

    retry.failed(load);
    retry.reset();
    await tester.pump(AdRetry.delays.last);
    expect(loads, 0);

    retry.failed(load);
    await tester.pump(AdRetry.delays.first);
    expect(loads, 1);
  });
}
