import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a slap hurts the guide until he is fed', () async {
    SharedPreferences.setMockInitialValues({});
    final game = await GameState.load();
    final joy = game.joy;
    expect(game.hurt, isFalse);

    game.slap();
    expect(game.hurt, isTrue);
    expect(game.joy, lessThan(joy));

    // the hurt feeling is remembered
    expect((await SharedPreferences.getInstance()).getBool('hurt'), isTrue);
    expect((await GameState.load()).hurt, isTrue);

    game.feed();
    expect(game.hurt, isFalse);
    expect((await GameState.load()).hurt, isFalse);
  });
}
