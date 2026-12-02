import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/data.dart';
import 'package:mimo_learns/fun_data.dart';
import 'package:mimo_learns/game_state.dart';
import 'package:mimo_learns/reminders.dart';
import 'package:mimo_learns/voice.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBackend implements ReminderBackend {
  final List<String> log = [];
  DateTime? planned;
  bool grant = true;

  @override
  Future<void> cancel() async {
    log.add('cancel');
    planned = null;
  }

  @override
  Future<bool> requestPermission() async => grant;

  @override
  Future<void> schedule(DateTime when, String title, String body) async {
    log.add('schedule: $title / $body');
    planned = when;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('jokes, riddles and songs', () {
    test('every age band has its own pools', () {
      for (var band = 0; band < 3; band++) {
        expect(FunPools.jokes(band).length, greaterThanOrEqualTo(6));
        expect(FunPools.riddles(band).length, greaterThanOrEqualTo(6));
        expect(FunPools.songs(band).length, greaterThanOrEqualTo(4));
        for (final j in FunPools.jokes(band)) {
          expect(j.length, 2);
        }
        for (final r in FunPools.riddles(band)) {
          expect(r.length, 2);
        }
      }
      expect(FunPools.jokes(0), isNot(equals(FunPools.jokes(2))));
    });

    test('nothing repeats until the whole pool has been used', () async {
      SharedPreferences.setMockInitialValues({});
      final g = await GameState.load();
      final rnd = Random(1);
      final first = {for (var i = 0; i < 9; i++) g.pickFresh('joke1', 9, rnd)};
      expect(first.length, 9, reason: 'nine different picks out of nine');
      // then the pool starts over, and again no repeats inside the next round
      final second = {for (var i = 0; i < 9; i++) g.pickFresh('joke1', 9, rnd)};
      expect(second.length, 9);
    });

    test('what was used is remembered between launches', () async {
      SharedPreferences.setMockInitialValues({});
      var g = await GameState.load();
      final a = g.pickFresh('riddle0', 8, Random(2));
      g = await GameState.load();
      final seen = <int>{a};
      for (var i = 0; i < 7; i++) {
        seen.add(g.pickFresh('riddle0', 8, Random(3)));
      }
      expect(seen.length, 8);
    });
  });

  group('long reading', () {
    test('pieces are exact parts of the text, in order, with their start', () {
      final text = [for (var i = 0; i < 12; i++) 'This is sentence number $i of a long story.'].join(' ');
      final pieces = Voice.piecesOf(text);
      expect(pieces.length, greaterThan(1));
      var end = 0;
      for (final (start, part) in pieces) {
        expect(start, end, reason: 'pieces follow each other');
        expect(text.substring(start, start + part.length), part);
        expect(part.length, lessThan(300));
        end = start + part.length;
        while (end < text.length && text[end] == ' ') {
          end++;
        }
      }
      expect(end, text.length);
    });

    test('a short story is one piece', () {
      expect(Voice.piecesOf('Once upon a time. The end.').length, 1);
    });
  });

  group('story translations', () {
    test('every story has an Arabic translation with a title, a text and a lesson', () {
      for (final s in kStories) {
        final t = s.translation('ar');
        expect(t, isNotNull, reason: s.title);
        expect(t!.length, 3, reason: s.title);
        for (final part in t) {
          expect(part.trim(), isNotEmpty, reason: s.title);
        }
      }
    });

    test('English is always there to be narrated', () {
      for (final s in kStories) {
        expect(s.textIn('en'), isNotEmpty);
      }
    });
  });

  group('reminders', () {
    late _FakeBackend fake;
    late GameState g;
    final now = DateTime(2026, 1, 10, 9);

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      g = await GameState.load();
      fake = _FakeBackend();
      Reminders.backend = fake;
      Reminders.clock = () => now;
    });

    test('nothing is planned until the phone allowed notifications', () async {
      await Reminders.appOpened(g);
      expect(fake.log, isEmpty);
    });

    test('opening the app drops the waiting reminder and plans one a day ahead', () async {
      g.reminderAllowed = true;
      await Reminders.appOpened(g);
      expect(fake.log.first, 'cancel');
      expect(fake.planned, now.add(const Duration(days: 1)));
      expect(fake.log.where((l) => l.startsWith('schedule')).length, 1);
      expect(fake.log.last, contains('I miss you! Come play with me.'));
      // opened again: still exactly one waiting
      await Reminders.appOpened(g);
      expect(fake.planned, isNotNull);
      expect(fake.log.where((l) => l == 'cancel').length, 2);
    });

    test('switched off in the Parent Zone: only cancelling', () async {
      g.reminderAllowed = true;
      g.remindersOn = false;
      await Reminders.appLeft(g);
      expect(fake.planned, isNull);
      expect(fake.log, ['cancel']);
    });

    test('switching on asks the phone for permission', () async {
      g.remindersOn = false;
      await Reminders.setEnabled(g, true);
      expect(g.reminderAllowed, isTrue);
      expect(fake.planned, now.add(const Duration(days: 1)));
    });
  });
}
