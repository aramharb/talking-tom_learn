import 'data.dart';

/// What a character says when swiped up (a jump). Full of sound effects and giggles, so the voice
/// acts the moment instead of just reading letters.
const jumpLines = [
  'Wheeeee! Look at me go! Boing, boing, boing!',
  'Hehehe! Up, up and awaaay! I am a rocket!',
  'Woohoo! Did you see that? I almost touched the clouds!',
  'Boing! Ha ha ha! My tummy is still up there!',
  'Yippee! Higher, higher! Whoa, whoa, whoaaa!',
  'Wahoo! Hi, sky! Hehe! Do it again, do it again!',
];

/// What a character says when its face is tapped: short, friendly and easy for a voice to read
/// smoothly (a bare "Hmph" is read letter by letter). One is picked at random, never twice in a row.
const faceTapLines = [
  'Hey! That tickles!',
  'Oh! Hello there, friend!',
  'Hehe, that is my nose!',
  'Boop! Gentle taps, please!',
  'Ha ha! You got me!',
  'Oopsie! Tickle, tickle!',
  'Yikes! That was a surprise!',
];

/// What a character says when swiped down (a flop on the ground).
const flopLines = [
  'Oof! Ha ha! Splat! I am a pancake now!',
  'Oopsie daisy! Hehe, the floor jumped up and hugged me!',
  'Oooof! Whoopsie! Ha ha, I meant to do that. Really!',
  'Thud! Ouchie! Hehe, I am all squishy and wobbly!',
  'Aaaand down I go! Flop! Ha ha, ground, you got me!',
  'Oh no, oh no, oh... boom! Hehe, I am okay! Just dizzy!',
];

/// A song: its title and the lines the cat sings.
class Song {
  final String title;
  final List<String> lines;
  const Song(this.title, this.lines);
}

/// Jokes, riddles and songs for each age band (0 = ages 4 to 6, 1 = 7 to 9, 2 = 10 to 12). The home
/// screen takes them in a shuffled order and does not repeat one until the whole pool was used
/// (see GameState.pickFresh).
class FunPools {
  /// How the cat starts talking, like a person and not like an announcer.
  static const jokeOpeners = [
    'Hey, guess what?',
    'Ooh, I just thought of something funny!',
    'Okay, okay, listen to this one.',
    'Hmm, you look like you could use a laugh.',
    'Psst, I have a good one for you.',
  ];

  static const riddleOpeners = [
    'Hmm, I have one for you.',
    'Ooh, here is a tricky one.',
    "Let's see if you can guess this one.",
    'Okay, think hard now.',
  ];

  /// Seconds the cat waits for a guess, by band: the youngest get the longest.
  static const guessSeconds = [10, 8, 6];

  /// [setup, punchline]
  static List<List<String>> jokes(int band) => switch (band) {
    0 => _jokes0,
    2 => _jokes2,
    _ => kJokes,
  };

  /// [riddle, answer]
  static List<List<String>> riddles(int band) => switch (band) {
    0 => _riddles0,
    2 => _riddles2,
    _ => kRiddles,
  };

  static List<Song> songs(int band) => switch (band) {
    0 => _songs0,
    2 => _songs2,
    _ => _songs1,
  };

  static const _jokes0 = [
    ['What do you call a sleeping dinosaur?', 'A dino-snore!'],
    ['What do cows like to drink?', 'Moo-ilk!'],
    ['Why did the cat sit on the computer?', 'To keep an eye on the mouse!'],
    ['What is a cat\'s favorite color?', 'Purr-ple!'],
    ['What do clouds wear under their raincoats?', 'Thunderwear!'],
    ['What did the big flower say to the little flower?', 'Hi, bud!'],
    ['Why did the banana go to the doctor?', 'It was not peeling well!'],
    ['What is orange and sounds like a parrot?', 'A carrot!'],
    ['What do you call a bear with no teeth?', 'A gummy bear!'],
  ];

  static const _jokes2 = [
    [
      'Why did the scarecrow win a prize?',
      'Because he was outstanding in his field!',
    ],
    ['What do you call cheese that is not yours?', 'Nacho cheese!'],
    ['Why can\'t you trust an atom?', 'Because they make up everything!'],
    ['What has ears but cannot hear?', 'A cornfield!'],
    [
      'Why was the equal sign so humble?',
      'Because it knew it was not less than or greater than anyone!',
    ],
    ['How does the Moon cut his hair?', 'Eclipse it!'],
    ['Why did the computer go to the doctor?', 'Because it had a virus!'],
    ['What kind of music do planets like?', 'Neptunes!'],
    [
      'Why did the student eat his homework?',
      'Because the teacher said it was a piece of cake!',
    ],
  ];

  static const _riddles0 = [
    [
      'I am yellow and I shine in the sky in the daytime. What am I?',
      'The sun!',
    ],
    ['I have four legs and I say woof. What am I?', 'A dog!'],
    ['You peel me and monkeys love me. What am I?', 'A banana!'],
    ['I am white, I am cold, and I fall in the winter. What am I?', 'Snow!'],
    ['I have a trunk but I am not a tree. What am I?', 'An elephant!'],
    ['I am round and you kick me. What am I?', 'A ball!'],
    ['I buzz and I make honey. What am I?', 'A bee!'],
    ['I have two wheels and you pedal me. What am I?', 'A bicycle!'],
  ];

  static const _riddles2 = [
    ['What has a neck but no head?', 'A bottle'],
    ['What can you catch but not throw?', 'A cold'],
    ['What goes up but never comes down?', 'Your age'],
    ['What has one eye but cannot see?', 'A needle'],
    ['Which month has twenty eight days?', 'All of them'],
    ['What is full of holes but still holds water?', 'A sponge'],
    ['The more of me there is, the less you see. What am I?', 'Darkness'],
    ['I speak without a mouth and hear without ears. What am I?', 'An echo'],
  ];

  static const _twinkle = Song('Twinkle twinkle', [
    'Twinkle, twinkle, little star.',
    'How I wonder what you are.',
    'Up above the world so high.',
    'Like a diamond in the sky.',
  ]);

  static const _abc = Song('ABC song', [
    'A, B, C, D, E, F, G.',
    'H, I, J, K, L, M, N, O, P.',
    'Q, R, S, T, U and V.',
    'W, X, Y and Z.',
    "Now I know my A, B, C's. Next time won't you sing with me?",
  ]);

  static const _count = Song('Counting song', [
    'One, two, three, four, five.',
    'Once I caught a fish alive.',
    'Six, seven, eight, nine, ten.',
    'Then I let it go again!',
  ]);

  static const _days = Song('Days of the week', [
    'Sunday, Monday, Tuesday, Wednesday.',
    'Thursday, Friday, Saturday.',
    'Seven days, seven days, seven days in a week!',
  ]);

  static const _boat = Song('Row your boat', [
    'Row, row, row your boat, gently down the stream.',
    'Merrily, merrily, merrily, merrily, life is but a dream.',
  ]);

  static const _happy = Song("If you're happy", [
    "If you're happy and you know it, clap your hands.",
    "If you're happy and you know it, clap your hands.",
    "If you're happy and you know it, then your face will surely show it.",
    "If you're happy and you know it, clap your hands!",
  ]);

  static const _spider = Song('Itsy bitsy spider', [
    'The itsy bitsy spider climbed up the water spout.',
    'Down came the rain and washed the spider out.',
    'Out came the sun and dried up all the rain.',
    'And the itsy bitsy spider climbed up the spout again!',
  ]);

  static const _months = Song('Months of the year', [
    'January, February, March, April.',
    'May, June, July, August.',
    'September, October, November, December.',
    'Twelve months make a year!',
  ]);

  static const _songs0 = [_twinkle, _abc, _boat, _happy, _count, _spider];
  static const _songs1 = [_twinkle, _abc, _count, _days, _spider, _boat];
  static const _songs2 = [_days, _months, _twinkle, _count, _abc, _boat];
}
