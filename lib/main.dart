import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'friends.dart';
import 'game_state.dart';
import 'home.dart';
import 'onboarding.dart';
import 'reminders.dart';
import 'toon.dart';
import 'voice.dart';
import 'widgets.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // the screen orientation and the saved game are prepared at the same time
  final started = await Future.wait<Object?>([
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
    GameState.load(),
  ]);
  final game = started[1]! as GameState;
  final app = AppCtx(game, Voice(game), Ear());
  // Start decoding the pictures of the guide (or of every character on the very first run, when
  // they are all shown) now, so they are ready while the first screen is being built, instead of
  // only starting to load once it is on screen.
  final guide = game.mainFriend;
  for (final f in guide == null ? Friends.all : [Friends.byId(guide)]) {
    ToonRig.load(f.toon).ignore();
  }
  runApp(MimoApp(app));
}

class MimoApp extends StatefulWidget {
  final AppCtx app;
  const MimoApp(this.app, {super.key});
  @override
  State<MimoApp> createState() => _MimoAppState();
}

class _MimoAppState extends State<MimoApp> with WidgetsBindingObserver {
  bool _showingBanner = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.app.game.addListener(_checkBanner);
    unawaited(Reminders.appOpened(widget.app.game));
  }

  @override
  void dispose() {
    widget.app.game.removeListener(_checkBanner);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.app.voice.resume();
      unawaited(Reminders.appOpened(widget.app.game)); // back again: no reminder is needed now
      return;
    }
    unawaited(Reminders.appLeft(widget.app.game));
    // minimized, screen locked, closed or an overlay (a permission dialog, the notification shade):
    // everything goes quiet at once, and nothing may start talking until the app is back in front
    widget.app.game.save();
    widget.app.voice.suspend();
    widget.app.ear.stop();
  }

  /// Shows a popup whenever the player unlocks an achievement or levels up.
  void _checkBanner() {
    final b = widget.app.game.banner;
    final ctx = navigatorKey.currentContext;
    if (b == null || _showingBanner || ctx == null) return;
    _showingBanner = true;
    widget.app.voice.say('${b.title}! ${b.desc}');
    showDialog<void>(
      context: ctx,
      builder: (c) => AlertDialog(
        title: Text(
          '${b.emoji} ${b.title}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(b.id == 'lvl' ? b.desc : '${b.desc}\n\nBonus: +15 🪙'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Yay! 🎉', style: TextStyle(fontSize: 18)),
          ),
        ],
      ),
    ).then((_) {
      _showingBanner = false;
      widget.app.game.dismissBanner();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mimo Learns',
      debugShowCheckedModeBanner: false,
      theme: mimoTheme(),
      navigatorKey: navigatorKey,
      // First run: choose a guide character and a language before the app begins.
      home: ListenableBuilder(
        listenable: widget.app.game,
        builder: (_, _) => widget.app.game.needsSetup
            ? OnboardingScreen(widget.app)
            : HomeScreen(widget.app),
      ),
    );
  }
}
