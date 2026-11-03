import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game_state.dart';
import 'home.dart';
import 'voice.dart';
import 'widgets.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final game = await GameState.load();
  final app = AppCtx(game, Voice(game), Ear());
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
  }

  @override
  void dispose() {
    widget.app.game.removeListener(_checkBanner);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      widget.app.game.save();
      widget.app.voice.stop();
      widget.app.ear.stop();
    }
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
        title: Text('${b.emoji} ${b.title}', style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(b.id == 'lvl' ? b.desc : '${b.desc}\n\nBonus: +15 🪙'),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Yay! 🎉', style: TextStyle(fontSize: 18)))],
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
      home: HomeScreen(widget.app),
    );
  }
}
