import 'package:flutter/painting.dart' show Color;

import 'toon.dart';

/// Something a friend can teach. The screens live in friend_screens.dart.
enum Skill {
  math, counting, clock, science, language, spelling, memory, echo, stories, painting,
  // topics added for the characters
  animals, plants, chemistry, space, body,
  bigMath, geometry, teasers,
  landmarks, traditions, atlas, flags,
  sentences, opposites, rhymes,
  colorLab, artists, symmetry, patterns,
  numberRecall, missing, oddOne, wordRecall,
  missingLetter, grammar, abcOrder, wordMatch,
  // football
  football, rules, worldCup, legends, penalty,
}

/// One of the characters you can unlock by leveling up.
class Friend {
  final String id, name, role, emoji;
  final Toon toon;
  final int unlockLevel;
  final List<Skill> skills;

  /// The friend's own color: their buttons and cards on the home screen are painted in it.
  final Color color;

  /// What the friend says when tapped. Each line is spoken in a randomly mixed voice.
  final List<String> lines;

  /// The welcome phrase: greets the player, gives the friend's name and speciality, and ends by
  /// asking how it can help. Spoken when the friend is chosen and when the app opens.
  final String welcome;

  /// The voice styles (see voices.dart) the friend starts with. More than one means a mixed voice.
  final List<String> voices;

  /// Shown as the "what it has" caption in the roster.
  final String gear;
  const Friend({
    required this.id,
    required this.name,
    required this.role,
    required this.emoji,
    required this.toon,
    required this.unlockLevel,
    required this.skills,
    required this.color,
    required this.lines,
    required this.welcome,
    required this.voices,
    required this.gear,
  });
}

class Friends {
  static const all = [
    // (Bao the panda comes last: the football star unlocks at level 7)
    Friend(
      id: 'owl',
      name: 'Ollie',
      role: 'Math and counting',
      emoji: '🦉',
      toon: Toon.owl,
      color: Color(0xFFFFA000),
      unlockLevel: 1,
      skills: [Skill.math, Skill.bigMath, Skill.geometry, Skill.teasers, Skill.clock],
      gear: 'An abacus with sliding beads on his belly, and floating π, +, × and ÷ symbols.',
      voices: ['radio', 'smooth'],
      welcome: 'Hoo hoo! Welcome, my friend! My name is Ollie the owl, and my speciality is math: '
          'adding, dividing, shapes, brain teasers and telling the time. How can I help you today?',
      lines: [
        'Hoo hoo! I am Ollie the owl. Ask me anything about numbers!',
        'Did you know? Seven times eight is fifty six.',
        'Counting is easy when you slide the beads, one by one.',
        'Every mistake is a chance to learn something new.',
      ],
    ),
    Friend(
      id: 'hedgehog',
      name: 'Pip',
      role: 'Words and spelling',
      emoji: '🦔',
      toon: Toon.hedgehog,
      color: Color(0xFFEF6C57),
      unlockLevel: 1,
      skills: [Skill.spelling, Skill.missingLetter, Skill.grammar, Skill.abcOrder, Skill.wordMatch],
      gear: 'A red scarf, a pencil behind his ear and a waving arm.',
      voices: ['excited', 'sweet'],
      welcome: 'Hi there, welcome! My name is Pip the hedgehog, and my speciality is words: '
          'spelling, grammar, missing letters and the alphabet. How can I help you today?',
      lines: [
        'Hi! I am Pip the hedgehog. I love words!',
        'Look, I can wave with my whole arm!',
        'My pencil is always ready. Want to spell something?',
        'Do not worry, my spikes are only for show.',
      ],
    ),
    Friend(
      id: 'penguin',
      name: 'Finn',
      role: 'Science',
      emoji: '🐧',
      toon: Toon.penguin,
      color: Color(0xFF29B6F6),
      unlockLevel: 2,
      skills: [Skill.animals, Skill.plants, Skill.chemistry, Skill.space, Skill.body],
      gear: 'Lab goggles, a bubbling flask and a bow tie.',
      voices: ['cop', 'excited'],
      welcome: 'Greetings, and welcome to my laboratory! My name is Finn the penguin, and my speciality is science: '
          'animals, plants, chemistry, space and the human body. How can I help you today?',
      lines: [
        'Greetings! I am Finn the penguin, and I am a scientist.',
        'Did you know? Water turns into ice when it gets cold enough.',
        'Careful with the flask. The bubbles are very curious.',
        'Science is just asking why, and then finding out.',
      ],
    ),
    Friend(
      id: 'turtle',
      name: 'Tilly',
      role: 'Culture and languages',
      emoji: '🐢',
      toon: Toon.turtle,
      color: Color(0xFF43A047),
      unlockLevel: 3,
      skills: [Skill.language, Skill.landmarks, Skill.traditions, Skill.atlas, Skill.flags],
      gear: 'A spinning globe in one paw, a map scroll in the other, patterned shell tiles and a hat band of colorful diamonds.',
      voices: ['sleepy', 'deep'],
      welcome: 'Hello, dear traveler, and welcome! My name is Tilly the turtle, and my speciality is culture: '
          'languages, landmarks, traditions, maps and flags from around the world. How can I help you today?',
      lines: [
        'Hello, traveler. I am Tilly the turtle, and I have seen the whole world.',
        'Bonjour! Hola! Marhaba! Hello in three languages.',
        'Slow and steady wins the trip around the globe.',
        'Every country has its own songs, foods and words.',
      ],
    ),
    Friend(
      id: 'cat',
      name: 'Coco',
      role: 'Echo and stories',
      emoji: '🐱',
      toon: Toon.cat,
      color: Color(0xFFFF7043),
      unlockLevel: 4,
      skills: [Skill.echo, Skill.stories, Skill.sentences, Skill.opposites, Skill.rhymes],
      gear: 'An open storybook with a night sky, sound waves pulsing from her mouth, and floating stars and a moon.',
      voices: ['sweet', 'opera'],
      welcome: 'Meow, welcome, my friend! My name is Coco the cat, and my speciality is echoes and stories: '
          'I repeat your words, tell tales, and play with rhymes and opposites. How can I help you today?',
      lines: [
        'Meow! I am Coco. Say something and I will echo it back!',
        'Once upon a time, a little cat found a book full of stars.',
        'Tell me a word, and I will sing it back to you.',
        'Stories are made of words, and words are made of sounds.',
      ],
    ),
    Friend(
      id: 'octopus',
      name: 'Inky',
      role: 'Painting',
      emoji: '🐙',
      toon: Toon.octopus,
      color: Color(0xFFAB47BC),
      unlockLevel: 5,
      skills: [Skill.painting, Skill.colorLab, Skill.artists, Skill.symmetry, Skill.patterns],
      gear: 'A beret, a paint palette and a brush, each held by its own tentacle.',
      voices: ['whisper', 'chipmunk'],
      welcome: 'Bonjour, and welcome to my studio! My name is Inky the octopus, and my speciality is art: '
          'painting, mixing colors, famous artists, mirror shapes and patterns. How can I help you today?',
      lines: [
        'Bonjour! I am Inky the octopus, and I paint with eight arms. Well, six.',
        'Red and yellow make orange. Blue and yellow make green.',
        'There are no mistakes in painting, only happy accidents.',
        'Grab a brush. The canvas is waiting!',
      ],
    ),
    Friend(
      id: 'crow',
      name: 'Cleo',
      role: 'Memory',
      emoji: '🐦',
      toon: Toon.crow,
      color: Color(0xFF5C6BC0),
      unlockLevel: 6,
      skills: [Skill.memory, Skill.numberRecall, Skill.missing, Skill.oddOne, Skill.wordRecall],
      gear: 'A star card in one wing and a face-down question card in the other, a thought bubble with the same star, and a teal knotted scarf.',
      voices: ['grumpy', 'smooth'],
      welcome: 'Caw, welcome, my friend. My name is Cleo the crow, and my speciality is memory: '
          'matching cards, remembering numbers and words, and spotting what is missing. How can I help you today?',
      lines: [
        'Caw. I am Cleo the crow. I never forget a face, or a card.',
        'Find the matching star, and your memory gets stronger.',
        'Close your eyes and picture it. That is how I remember.',
        'A sharp memory is a muscle. Practice makes it strong.',
      ],
    ),
    Friend(
      id: 'panda',
      name: 'Bao',
      role: 'Football',
      emoji: '🐼',
      toon: Toon.panda,
      color: Color(0xFF4FC3F7),
      unlockLevel: 7,
      skills: [Skill.football, Skill.rules, Skill.worldCup, Skill.legends, Skill.penalty],
      gear: 'A light-blue and white striped jersey with a crest, black shorts and boots, and a football that is always at his feet.',
      voices: ['excited', 'radio'],
      welcome: 'Hola, amigo, and welcome to the stadium! My name is Bao the panda, and my speciality is football: '
          'quizzes, the rules, the World Cup, the legends and penalty shootouts. How can I help you today?',
      lines: [
        'Goal! I am Bao the panda, and the ball is my best friend.',
        'Did you know? A football team has eleven players on the pitch.',
        'Want to take a penalty against me? I will try to save it!',
        'Football is a game for everyone. Play fair and have fun.',
      ],
    ),
  ];

  static Friend byId(String id) => all.firstWhere((f) => f.id == id, orElse: () => all.first);

  /// Friends whose unlock level is exactly [level].
  static List<Friend> unlockedAt(int level) => [for (final f in all) if (f.unlockLevel == level) f];
}
