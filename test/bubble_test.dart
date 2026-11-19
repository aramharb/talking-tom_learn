import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/voice.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the speech bubble disappears after the guide has spoken', (tester) async {
    SharedPreferences.setMockInitialValues({'sound': false});
    final game = await GameState.load();
    game.sound = false;
    final voice = Voice(game);
    voice.say('Hello there!');
    await tester.pump();
    expect(voice.bubble, 'Hello there!');
    expect(voice.speaking, isTrue);
    await tester.pump(const Duration(seconds: 3)); // speech over
    expect(voice.speaking, isFalse);
    await tester.pump(const Duration(seconds: 2)); // a moment later
    expect(voice.bubble, isEmpty);
  });
}
