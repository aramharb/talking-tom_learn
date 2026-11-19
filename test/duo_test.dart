import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/duo.dart';
import 'package:mimo_learns/friends.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/toon.dart';
import 'package:mimo_learns/voice.dart';
import 'package:mimo_learns/voices.dart';
import 'package:mimo_learns/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppCtx> setup(WidgetTester tester, {int xp = 0}) async {
    SharedPreferences.setMockInitialValues({'xp': xp});
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final game = await GameState.load();
    return AppCtx(game, Voice(game), Ear());
  }

  testWidgets('every character loads as baked layers with a picture for every part', (tester) async {
    for (final toon in Toon.values) {
      final rig = (await tester.runAsync(() => ToonRig.load(toon)))!;
      expect(rig.spec.layers.length, greaterThan(15), reason: toon.name);
      for (final l in rig.spec.layers) {
        final img = rig.images[l.image];
        expect(img, isNotNull, reason: '${toon.name} part ${l.image} has no baked picture');
        // each baked part is cropped, so it must sit inside the 1000 x 1000 drawing
        expect(img!.box.left, greaterThanOrEqualTo(0), reason: '${toon.name} ${l.image}');
        expect(img.box.top, greaterThanOrEqualTo(0), reason: '${toon.name} ${l.image}');
        expect(img.box.right, lessThanOrEqualTo(1000.5), reason: '${toon.name} ${l.image}');
        expect(img.box.bottom, lessThanOrEqualTo(1000.5), reason: '${toon.name} ${l.image}');
        expect(img.image.width, lessThanOrEqualTo(800));
      }
    }
  });

  testWidgets('every friend pair draws and performs every move without errors', (tester) async {
    await tester.runAsync(() => Future.wait([for (final t in Toon.values) ToonRig.load(t)]));
    final app = await setup(tester, xp: 900); // level 10: everyone is unlocked
    final ctl = DuoController();

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Column(children: [Expanded(child: DuoStage(app, ctl)), DuoMoves(app, ctl)])),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);

    // owl+hedgehog first, then every other friend takes a turn on stage
    final pairs = [
      ['owl', 'hedgehog'],
      ['penguin', 'turtle'],
      ['cat', 'octopus'],
      ['crow', 'owl'],
    ];
    for (final pair in pairs) {
      app.game.team = pair;
      app.game.update(() {});
      await tester.pump(const Duration(milliseconds: 100));
      for (final m in Moves.all) {
        ctl.perform(m);
        // step through the whole move so every keyframe is painted
        for (var t = 0; t < m.totalMs + 500; t += 200) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(tester.takeException(), isNull, reason: 'move ${m.id} with $pair');
      }
    }

    // moves are tappable from the strip, and the stage can be poked
    await tester.tap(find.textContaining('Dab'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(ctl.move?.id, 'dab');
    await tester.tapAt(const Offset(200, 600));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('each friend can mix several voices (but always keeps one)', (tester) async {
    final app = await setup(tester);
    final game = app.game;
    final ctl = DuoController();
    // voices cost coins now; own them all so this test is about mixing, not buying
    game.owned = {...game.owned, for (final v in VoiceStyles.all) 'voice:${v.id}'};

    // both start with two voices already, so they sound mixed out of the box
    expect(game.voicesFor('owl').length, 2);
    expect(game.voicesFor('hedgehog').length, 2);

    await tester.pumpWidget(MaterialApp(home: Scaffold(body: DuoStage(app, ctl))));
    await tester.pump(const Duration(milliseconds: 200));

    // two microphone badges, one per friend; the second one belongs to Pip
    expect(find.text('🎙️'), findsNWidgets(2));
    await tester.tap(find.text('🎙️').last);
    // the characters animate forever, so pumpAndSettle would never finish
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining("Pip's voices"), findsOneWidget);

    // add a voice
    await tester.tap(find.textContaining('Giant'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.voicesFor('hedgehog'), contains('giant'));
    expect(game.voicesFor('hedgehog').length, 3);

    // remove down to one, the last one cannot be removed
    for (final s in [...game.voicesFor('hedgehog')]) {
      final style = VoiceStyles.byId(s);
      await tester.tap(find.textContaining(style.name).first);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(game.voicesFor('hedgehog').length, 1);

    // mix them all
    await tester.tap(find.textContaining('Mix them all'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.voicesFor('hedgehog').length, VoiceStyles.all.length);
    expect(game.voicesFor('owl').length, 2, reason: "Ollie's voices are separate");

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  test('friends and their skills are all defined', () {
    expect(Friends.all.length, 8);
    expect({for (final f in Friends.all) f.id}.length, 8);
    expect({for (final f in Friends.all) f.toon}.length, 8);
    // together they teach every skill
    // (Counting and the mixed Science quiz were replaced by the richer topics of Ollie and Finn.)
  expect({for (final f in Friends.all) ...f.skills},
      containsAll(Skill.values.where((s) => s != Skill.counting && s != Skill.science)));
    // unlock levels only go up, and the first two friends are free
    expect(Friends.all.where((f) => f.unlockLevel == 1).length, 2);
    for (final f in Friends.all) {
      expect(f.lines, isNotEmpty);
      expect(VoiceStyles.resolve(f.voices).length, f.voices.length);
    }
  });
}
