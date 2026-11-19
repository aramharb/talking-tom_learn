import 'package:flutter_test/flutter_test.dart';
import 'package:mimo_learns/content.dart';
import 'package:mimo_learns/data.dart';

void main() {
  group('Commands.parse', () {
    test('math in words and digits', () {
      expect(Commands.parse('what is seven times eight').text, '7 times 8 equals 56. Now you try one!');
      expect(Commands.parse('20 plus 5').text, contains('equals 25'));
      expect(Commands.parse('12 divided by 5').text, contains('2 remainder 2'));
      expect(Commands.parse('10 divided by 0').text, contains("can't divide by zero"));
    });

    test('performances and actions', () {
      expect(Commands.parse('tell me a joke').type, CmdType.joke);
      expect(Commands.parse('sing a song').type, CmdType.sing);
      expect(Commands.parse('tell me a riddle').type, CmdType.riddle);
      expect(Commands.parse('goodnight').type, CmdType.sleep);
      expect(Commands.parse('hello mimo').type, CmdType.wave);
      expect(Commands.parse('how are you').type, CmdType.howAreYou);
      expect(Commands.parse('what can you do').type, CmdType.help);
    });

    test('spelling, translation and opening games', () {
      final sp = Commands.parse('spell banana');
      expect(sp.type, CmdType.spell);
      expect(sp.text, 'banana');

      final tr = Commands.parse('how do you say dog in french');
      expect(tr.type, CmdType.reply);
      expect(tr.text, 'chien');
      expect(tr.lang, 'fr');

      final op = Commands.parse("let's play spelling");
      expect(op.type, CmdType.open);
      expect(op.text, 'spelling');
    });

    test('unknown speech is echoed back', () {
      final c = Commands.parse('banana');
      expect(c.type, CmdType.say);
      expect(c.text, 'banana');
      expect(Commands.parse('say I love cats').text, 'i love cats');
    });
  });

  group('Content', () {
    test('every round has valid questions for every subject and level', () {
      for (final s in [Subject.math, Subject.science, Subject.language, Subject.counting, Subject.clock]) {
        for (var d = 1; d <= 3; d++) {
          for (var rep = 0; rep < 20; rep++) {
            final qs = Content.round(s, d, 'fr');
            expect(qs, isNotEmpty);
            for (final q in qs) {
              expect(q.options.length, 4, reason: '${s.name} d$d ${q.prompt}');
              expect(q.options.toSet().length, 4, reason: 'duplicate options in ${q.prompt}: ${q.options}');
              expect(q.answer, inInclusiveRange(0, 3));
            }
          }
        }
      }
    });

    test('math answers are correct', () {
      for (var i = 0; i < 300; i++) {
        final q = Content.math(1 + i % 3);
        final m = RegExp(r'(\d+) ([+−×÷]) (\d+)').firstMatch(q.prompt);
        if (m == null) continue; // word problem
        final a = int.parse(m.group(1)!), b = int.parse(m.group(3)!);
        final expected = switch (m.group(2)) { '+' => a + b, '−' => a - b, '×' => a * b, _ => a ~/ b };
        expect(q.options[q.answer], '$expected', reason: q.prompt);
      }
    });

    test('data library is complete', () {
      expect(kStories.length, 50);
      expect(kScience.length, 48);
      expect(kVocab.length, greaterThanOrEqualTo(50), reason: 'enough words for 10 different memory groups');
      expect(kJokes.length, 12);
      expect(kRiddles.length, 10);
      expect(kFacts.length, 20);
    });

    test('similarity and spelling tiles', () {
      expect(Content.similarity('Hello World', 'hello world!'), 1.0);
      expect(Content.similarity('banana', 'bandana'), greaterThan(0.7));
      expect(Content.similarity('cat', 'elephant'), lessThan(0.4));
      final t = Content.tiles('cat', 1);
      expect(t.join().split('')..sort(), ['a', 'c', 't']);
      expect(t.join(), isNot('cat'));
    });
  });
}
