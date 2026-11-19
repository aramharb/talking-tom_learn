import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/cat_gear.dart';
import 'package:mimo_learns/closet.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/mimo_cat.dart';
import 'package:mimo_learns/toon.dart';
import 'package:mimo_learns/voice.dart';
import 'package:mimo_learns/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppCtx> setup(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
    SharedPreferences.setMockInitialValues(prefs);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => Future.wait([for (final t in Toon.values) ToonRig.load(t)]));
    final game = await GameState.load();
    game.sound = false;
    return AppCtx(game, Voice(game), Ear());
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  }

  testWidgets('Mimo\'s closet draws every single item without errors', (tester) async {
    final app = await setup(tester);
    await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: ClosetScreen(app)));
    await tester.pump(const Duration(milliseconds: 300));
    for (final item in Wardrobe.items) {
      app.game.wear(item.slot, item.id);
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull, reason: 'drawing ${item.slot}:${item.id}');
      expect(app.game.worn(item.slot), item.id);
    }
    await finish(tester);
  });

  testWidgets('without a guide the closet dresses Mimo', (tester) async {
    final app = await setup(tester, prefs: {
      'owned': ['wear:body:hotdog'],
    });
    await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: ClosetScreen(app)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(MimoCat), findsOneWidget);
    expect(find.byType(ToonCharacter), findsNothing);

    await tester.tap(find.text('Party Hat')); // free
    await tester.pump(const Duration(milliseconds: 100));
    expect(app.game.hat, 'party');

    await tester.ensureVisible(find.text('👕 Outfits'));
    await tester.pump();
    await tester.tap(find.text('👕 Outfits'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.text('Hot Dog Costume'));
    await tester.pump();
    await tester.tap(find.text('Hot Dog Costume')); // owned
    await tester.pump(const Duration(milliseconds: 100));
    expect(app.game.body, 'hotdog');

    await tester.ensureVisible(find.text('🧺 Take it off'));
    await tester.pump();
    await tester.tap(find.text('🧺 Take it off'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(app.game.hat, '');
    expect(app.game.body, '');
    await finish(tester);
  });

  group('the closet dresses the chosen guide, not always the cat', () {
    testWidgets('the guide is in the preview and wears what you pick, separately from Mimo', (tester) async {
      final app = await setup(tester, prefs: {
        'mainFriend': 'penguin',
        'setupDone': true,
        'owned': ['wear:hat:wizard'],
      });
      await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: ClosetScreen(app)));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(MimoCat), findsNothing, reason: 'Mimo is not shown');
      final preview = tester.widget<ToonCharacter>(find.byType(ToonCharacter));
      expect(preview.toon, Toon.penguin);
      expect(preview.outfit, isEmpty);
      expect(find.text('🎨 Fur'), findsNothing, reason: 'fur colors are Mimo\'s');

      await tester.ensureVisible(find.text('Wizard Hat'));
      await tester.pump();
      await tester.tap(find.text('Wizard Hat'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(app.game.wornBy('penguin', 'hat'), 'wizard');
      expect(app.game.hat, '', reason: 'Mimo\'s own hat is untouched');
      expect(tester.widget<ToonCharacter>(find.byType(ToonCharacter)).outfit, {'hat': 'wizard'});

      // tap again to take it off
      await tester.tap(find.text('Wizard Hat'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(app.game.wornBy('penguin', 'hat'), '');
      expect(app.game.outfitOf('penguin'), isEmpty);
      await finish(tester);
    });

    testWidgets('something not owned yet asks to unlock it instead of wearing it', (tester) async {
      final app = await setup(tester, prefs: {'mainFriend': 'owl', 'setupDone': true, 'coins': 5});
      await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: ClosetScreen(app)));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.ensureVisible(find.text('Wizard Hat'));
      await tester.pump();
      await tester.tap(find.text('Wizard Hat'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Unlock Wizard Hat'), findsWidgets); // title and text of the dialog
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(app.game.wornBy('owl', 'hat'), '');
      await finish(tester);
    });

    testWidgets('an octopus has no torso, so no clothes tab; others do', (tester) async {
      final octopus = await setup(tester, prefs: {'mainFriend': 'octopus', 'setupDone': true});
      await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: ClosetScreen(octopus)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('👕 Outfits'), findsNothing);
      await finish(tester);

      final cat = await setup(tester, prefs: {'mainFriend': 'cat', 'setupDone': true});
      await tester.pumpWidget(MaterialApp(theme: mimoTheme(), home: ClosetScreen(cat)));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.ensureVisible(find.text('👕 Outfits'));
      expect(find.text('👕 Outfits'), findsOneWidget);
      await finish(tester);
    });

    test('each friend\'s clothes are remembered, and starting over clears them', () async {
      SharedPreferences.setMockInitialValues({});
      final g = await GameState.load();
      g.wearOn('crow', 'hat', 'chef');
      g.wearOn('crow', 'neck', 'bow');
      g.wearOn('cat', 'glass', 'sun');
      g.wearOn('mimo', 'hat', 'cap');
      expect(g.outfitOf('crow'), {'hat': 'chef', 'neck': 'bow'});
      expect(g.outfitOf('cat'), {'glass': 'sun'});
      expect(g.outfitOf('owl'), isEmpty);
      expect(g.hat, 'cap');

      final again = await GameState.load();
      expect(again.outfitOf('crow'), {'hat': 'chef', 'neck': 'bow'});
      expect(again.outfitOf('cat'), {'glass': 'sun'});
      expect(again.hat, 'cap');

      await again.resetAll();
      expect(again.outfitOf('crow'), isEmpty);
    });
  });

  testWidgets('every character can wear every single item without errors', (tester) async {
    // wide enough for every character side by side (100 px each)
    tester.view.physicalSize = Size(Toon.values.length * 100.0 + 20, 300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => Future.wait([for (final t in Toon.values) ToonRig.load(t)]));
    final clock = ValueNotifier(0);
    var outfit = <String, String>{};
    late StateSetter setOutfit;
    await tester.pumpWidget(MaterialApp(
      home: StatefulBuilder(builder: (context, set) {
        setOutfit = set;
        return Row(children: [
          for (final t in Toon.values)
            SizedBox(width: 100, height: 300, child: ToonCharacter(toon: t, size: 100, clock: clock, outfit: outfit, stateOf: () => ToonIdle.of(t, 900))),
        ]);
      }),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    for (final item in Wardrobe.items) {
      setOutfit(() => outfit = {item.slot: item.id});
      await tester.pump(const Duration(milliseconds: 30));
      expect(tester.takeException(), isNull, reason: '${item.slot}:${item.id}');
    }
    // everything at once, too
    setOutfit(() => outfit = {'hat': 'wizard', 'glass': 'heart', 'face': 'stache', 'neck': 'scarf', 'body': 'hero'});
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });
}
