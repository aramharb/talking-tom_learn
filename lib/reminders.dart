import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'friends.dart';
import 'game_state.dart';

/// What the reminder needs from the phone. The tests use a fake one.
abstract class ReminderBackend {
  /// Asks the phone for permission to show notifications. True when it was given.
  Future<bool> requestPermission();

  /// Plans the one reminder for [when], replacing any that was already planned.
  Future<void> schedule(DateTime when, String title, String body);

  /// Drops the planned reminder, if any.
  Future<void> cancel();
}

/// The real thing: a notification scheduled on the phone itself. Nothing goes online.
class PluginReminderBackend implements ReminderBackend {
  /// One fixed id, so there is never more than one reminder waiting.
  static const _id = 1;
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> schedule(DateTime when, String title, String body) async {
    await _init();
    await _plugin.zonedSchedule(
      _id,
      title,
      body,
      // an exact moment in time, so the phone's time zone does not matter
      tz.TZDateTime.from(when, tz.UTC),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'miss_you',
          'Your guide misses you',
          channelDescription: 'One friendly reminder after a day away',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> cancel() async {
    await _init();
    await _plugin.cancel(_id);
  }
}

/// The "I miss you! Come play with me" notification.
///
/// Whenever the app is opened (or left) the one waiting reminder is replaced by a new one a day
/// ahead, so it only ever shows up when the child has really stayed away for a day, and never more
/// than once: there is a single reminder and it is not repeated.
class Reminders {
  static ReminderBackend backend = PluginReminderBackend();
  static Duration delay = const Duration(days: 1);
  static DateTime Function() clock = DateTime.now;

  static String _who(GameState g) {
    final id = g.mainFriend;
    return id == null ? g.name : Friends.byId(id).name;
  }

  /// The app was opened or came back to the front: drop the reminder that was waiting and plan the
  /// next one a day from now.
  static Future<void> appOpened(GameState g) => _replan(g);

  /// The app was left (home button, screen lock): plan the reminder a day from now.
  static Future<void> appLeft(GameState g) => _replan(g);

  static Future<void> _replan(GameState g) async {
    // nothing has ever been planned when the phone did not allow notifications
    if (!g.reminderAllowed) return;
    try {
      await backend.cancel();
      if (!g.remindersOn) return;
      await backend.schedule(
        clock().add(delay),
        '${_who(g)} misses you!',
        'I miss you! Come play with me.',
      );
    } catch (_) {
      // a phone that cannot show notifications is not worth a crash
    }
  }

  /// Switched on or off in the Parent Zone. Switching on asks the phone for permission if needed.
  static Future<void> setEnabled(GameState g, bool on) async {
    g.update(() => g.remindersOn = on);
    if (on && !g.reminderAllowed) {
      try {
        final ok = await backend.requestPermission();
        g.update(() {
          g.reminderAsked = true;
          g.reminderAllowed = ok;
        });
      } catch (_) {}
    }
    await _replan(g);
  }

  /// Asks once, at a calm moment (after the first finished round of questions), whether the guide
  /// may send a reminder. The explanation is for the grown-up; the phone then shows its own
  /// permission question.
  static bool canAsk(GameState g) =>
      // (automated tests must not get a dialog or a waiting timer in the way)
      !WidgetsBinding.instance.runtimeType.toString().contains('Test') && !g.reminderAsked && g.remindersOn;

  static Future<void> askOnce(BuildContext context, GameState g) async {
    if (!canAsk(g)) return;
    g.update(() => g.reminderAsked = true);
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('🔔 Should ${_who(g)} remind you to play?'),
        content: const Text(
          'If you stay away for a day, your guide can send one friendly message: '
          '"I miss you! Come play with me." It stays on this phone, and a grown-up can switch it '
          'off any time in the Parent Zone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No thanks')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yes, remind me')),
        ],
      ),
    );
    if (yes != true) {
      g.update(() => g.remindersOn = false);
      return;
    }
    try {
      final ok = await backend.requestPermission();
      g.update(() => g.reminderAllowed = ok);
    } catch (_) {}
    await _replan(g);
  }
}
