import 'dart:math';

import 'duo.dart';

/// A dance that belongs to one character, with a few words about it for the dance list.
class Dance extends Move {
  final String about;
  const Dance(super.id, super.name, super.emoji, super.beat, super.loops, super.keys, {super.fx, required this.about})
      : super(mirrorSecond: false);
}

/// Every character has six dances of its own, and no dance is shared. Flips are real full-body
/// turns (see [Pose]): a flip that goes all the way round ends on 360 (or 720 for a double), which
/// looks the same as standing and lets the move loop without unwinding.
class Dances {
  static final Map<String, List<Dance>> byFriend = {
    // -------------------------------------------------------------- Ollie the owl
    'owl': [
      const Dance('owl_backflip', 'Backflip', '🤸', 330, 2, [
        Pose(lA: 30, rA: 30, bob: 9, lean: -4),
        Pose(lA: 175, rA: 175, bob: -24, lean: -8, tumble: 60),
        Pose(lA: 130, lE: 70, rA: 130, rE: 70, bob: -34, tumble: 180, flip: -12),
        Pose(lA: 80, rA: 80, bob: -20, tumble: 300, flip: -8),
        Pose(lA: 25, rA: 25, bob: 10, tumble: 360),
        Pose(lA: 170, rA: 170, bob: -3, tumble: 360),
      ], fx: ['✨', '🤸'], about: 'A big jump and a flip backwards.'),
      const Dance('owl_flight', 'Wing Flight', '🪽', 170, 4, [
        Pose(lA: 165, rA: 165, bob: -18, lean: -6, dx: -10),
        Pose(lA: 60, rA: 60, bob: -6, lean: 6),
        Pose(lA: 165, rA: 165, bob: -18, lean: -6, dx: 10),
        Pose(lA: 60, rA: 60, bob: -6, lean: 6),
      ], fx: ['🪶', '🌬️'], about: 'Flaps both wings and glides left and right.'),
      const Dance('owl_pirouette', 'Pirouette', '🩰', 320, 3, [
        Pose(lA: 110, lE: 30, rA: 110, rE: 30, bob: 2),
        Pose(lA: 150, rA: 150, bob: -8, spin: 180),
        Pose(lA: 110, lE: 30, rA: 110, rE: 30, bob: 2, spin: 360),
      ], fx: ['🩰', '✨'], about: 'Spins all the way round like a ballerina.'),
      const Dance('owl_waltz', 'Professor Waltz', '🎻', 520, 3, [
        Pose(lA: 130, rA: 40, lean: 7, head: 6, dx: -8, legL: 3),
        Pose(lA: 110, rA: 60, bob: 2),
        Pose(lA: 40, rA: 130, lean: -7, head: -6, dx: 8, legR: 3),
        Pose(lA: 60, rA: 110, bob: 2),
      ], fx: ['🎻', '🎶'], about: 'A slow, proper waltz across the floor.'),
      const Dance('owl_jump', 'Graduation Jump', '🎓', 260, 5, [
        Pose(lA: 50, rA: 50, bob: 7),
        Pose(lA: 178, rA: 178, bob: -24, head: -4),
        Pose(lA: 178, rA: 178, bob: -8),
      ], fx: ['🎓', '🎉'], about: 'Jumps for joy with both wings in the air.'),
      const Dance('owl_groove', 'Hoot Groove', '🎶', 170, 10, [
        Pose(lA: 40, rA: 20, head: 10, bob: 3, lean: 3),
        Pose(lA: 20, rA: 40, head: -10, bob: -3, lean: -3),
      ], fx: ['🎶', '🦉'], about: 'Nods along to the beat.'),
    ],

    // ---------------------------------------------------------- Pip the hedgehog
    'hedgehog': [
      const Dance('hog_frontflip', 'Frontflip', '🤸‍♂️', 320, 2, [
        Pose(lA: 60, rA: 60, bob: 9, lean: 6),
        Pose(lA: 85, lE: 85, rA: 85, rE: 85, bob: -24, lean: 10, tumble: 90, flip: 14),
        Pose(lA: 75, lE: 95, rA: 75, rE: 95, bob: -32, tumble: 200, flip: 22),
        Pose(lA: 100, rA: 100, bob: -16, tumble: 310, flip: 10),
        Pose(lA: 30, rA: 30, bob: 9, tumble: 360),
        Pose(lA: 170, rA: 170, bob: -3, tumble: 360),
      ], fx: ['🌟', '🤸'], about: 'Tucks into a ball and flips forwards.'),
      const Dance('hog_roll', 'Spike Roll', '🌀', 260, 2, [
        Pose(lA: 70, lE: 100, rA: 70, rE: 100, bob: 7, dx: -14),
        Pose(lA: 80, lE: 100, rA: 80, rE: 100, bob: -8, flip: 120, dx: -5),
        Pose(lA: 80, lE: 100, rA: 80, rE: 100, bob: -10, flip: 240, dx: 5),
        Pose(lA: 70, lE: 100, rA: 70, rE: 100, bob: 6, flip: 360, dx: 14),
      ], fx: ['🌀', '💨'], about: 'Rolls across the floor like a spiky ball.'),
      Dance('hog_dab', 'Dab', '😎', 300, 2, [
        const Pose(),
        _dabL,
        _dabL,
        const Pose(),
        _dabL.mirrored(),
        _dabL.mirrored(),
      ], fx: ['😎', '🔥'], about: 'The classic dab, left and right.'),
      Dance('hog_point', 'Pencil Point', '✏️', 340, 4, [
        _point,
        _point.mirrored(),
      ], fx: ['✏️', '⭐'], about: 'Points with his pencil arm, hip to hip.'),
      const Dance('hog_moonwalk', 'Moonwalk', '🌙', 260, 2, [
        Pose(lA: 40, lE: 30, rA: 25, rE: 40, legL: 7, lean: -3),
        Pose(lA: 25, lE: 40, rA: 40, rE: 30, legR: 7, dx: -6, lean: -3),
        Pose(lA: 40, lE: 30, rA: 25, rE: 40, legL: 7, dx: -12, lean: -3),
        Pose(lA: 25, lE: 40, rA: 40, rE: 30, legR: 7, dx: -6, lean: -3),
        Pose(lA: 40, lE: 30, rA: 25, rE: 40, legL: 7, lean: -3),
        Pose(lA: 25, lE: 40, rA: 40, rE: 30, legR: 7, dx: 6, lean: -3),
        Pose(lA: 40, lE: 30, rA: 25, rE: 40, legL: 7, dx: 12, lean: -3),
        Pose(lA: 25, lE: 40, rA: 40, rE: 30, legR: 7, dx: 6, lean: -3),
      ], fx: ['🌙', '✨'], about: 'Slides backwards without moving his feet.'),
      const Dance('hog_sprinkler', 'Sprinkler', '💦', 230, 3, [
        Pose(rA: 110, lA: 60, lE: 110, head: 6, lean: 3, dx: -4),
        Pose(rA: 135, lA: 60, lE: 110, head: 4, lean: 3, dx: -1.5),
        Pose(rA: 160, lA: 60, lE: 110, head: 2, lean: 3, dx: 1.5),
        Pose(rA: 110, lA: 60, lE: 110, head: 6, lean: 3, dx: 4),
      ], fx: ['💦', '🌈'], about: 'One arm sweeps round like a garden sprinkler.'),
    ],

    // ------------------------------------------------------------- Tilly the turtle
    'turtle': [
      const Dance('turtle_sideflip', 'Side Flip', '🤸‍♀️', 300, 2, [
        Pose(lA: 170, rA: 170, bob: 8, dx: -12, lean: -5),
        Pose(lA: 140, rA: 140, bob: -18, flip: 120, dx: -5),
        Pose(lA: 140, rA: 140, bob: -24, flip: 240, dx: 4),
        Pose(lA: 170, rA: 170, bob: 2, flip: 360, dx: 12),
      ], fx: ['🌟', '🤸'], about: 'A cartwheel right across the stage.'),
      const Dance('turtle_spin', 'Shell Spin', '🐢', 480, 2, [
        Pose(lA: 100, rA: 100, lean: 14, bob: 2),
        Pose(lA: 110, rA: 110, lean: 14, bob: -4, spin: 360),
        Pose(lA: 100, rA: 100, lean: 14, bob: 2, spin: 720),
      ], fx: ['🐢', '🌀'], about: 'A slow, leaning spin like a breakdancer.'),
      const Dance('turtle_globe', 'Globe Trot', '🌍', 420, 3, [
        Pose(rA: 150, lA: 50, lean: 6, head: 5, dx: -7),
        Pose(rA: 160, lA: 60, bob: -4),
        Pose(rA: 172, lA: 70, lean: -6, head: -5, dx: 7),
        Pose(rA: 160, lA: 60, bob: -4),
      ], fx: ['🌍', '🧭'], about: 'Sways round the world with the globe held high.'),
      const Dance('turtle_floss', 'Tortoise Floss', '🪥', 250, 3, [
        Pose(lA: 250, rA: 80, lean: -7, bob: 1),
        Pose(lA: 80, rA: 250, lean: 7, bob: 1),
        Pose(lA: 250, rA: 80, lean: -7, bob: 1),
        Pose(lA: 80, rA: 250, lean: 7, bob: 1),
      ], fx: ['✨', '🎵'], about: 'Swings both arms across the body, hips the other way.'),
      const Dance('turtle_slide', 'Shell Slide', '🛷', 380, 3, [
        Pose(lA: 120, rA: 120, lean: -8, legL: 4, dx: -18),
        Pose(lA: 80, rA: 80),
        Pose(lA: 120, rA: 120, lean: 8, legR: 4, dx: 18),
        Pose(lA: 80, rA: 80),
      ], fx: ['💨', '🛷'], about: 'Glides smoothly from one side to the other.'),
      const Dance('turtle_bow', 'Explorer Bow', '🎩', 520, 3, [
        Pose(lA: 20, rA: 60, rE: 90, lean: 16, head: 16, bob: 6),
        Pose(lA: 30, rA: 155, head: -4),
        Pose(lA: 20, rA: 60, rE: 90, lean: 16, head: 16, bob: 6),
        Pose(lA: 30, rA: 155, head: -4),
      ], fx: ['🎩', '🧭'], about: 'A polite bow and a big wave, like a true explorer.'),
    ],

    // --------------------------------------------------------------- Finn the penguin
    'penguin': [
      const Dance('penguin_waddle', 'Waddle', '🐧', 230, 6, [
        Pose(lean: 12, legL: 6, lA: 70, rA: 70, bob: -2),
        Pose(lean: -12, legR: 6, lA: 70, rA: 70, bob: -2),
      ], fx: ['🐧', '🧊'], about: 'The famous penguin waddle.'),
      const Dance('penguin_barrel', 'Barrel Roll', '🛢️', 280, 2, [
        Pose(lA: 50, rA: 50, bob: 8),
        Pose(lA: 170, rA: 170, bob: -24, flip: 240),
        Pose(lA: 140, rA: 140, bob: -34, flip: 480),
        Pose(lA: 100, rA: 100, bob: 9, flip: 720),
        Pose(lA: 170, rA: 170, bob: -3, flip: 720),
      ], fx: ['🛢️', '💫'], about: 'Rolls twice round in the air on the spot.'),
      const Dance('penguin_skater', 'Ice Skater', '⛸️', 280, 3, [
        Pose(lA: 170, rA: 170, lean: 6, bob: -3),
        Pose(lA: 170, rA: 170, lean: 6, bob: -6, spin: 360),
        Pose(lA: 170, rA: 170, lean: 6, bob: -3, spin: 720),
      ], fx: ['⛸️', '❄️'], about: 'A fast double spin with both flippers up.'),
      const Dance('penguin_flap', 'Flipper Flap', '🪽', 140, 12, [
        Pose(lA: 130, rA: 130, head: -4, bob: -3),
        Pose(lA: 50, rA: 50, head: 4, bob: 2),
      ], fx: ['🪽', '❄️'], about: 'Flaps the flippers as fast as a hummingbird.'),
      const Dance('penguin_lab', 'Lab Boogie', '🧪', 240, 5, [
        Pose(rA: 160, rE: 40, lA: 40, lE: 100, lean: 8, bob: -3),
        Pose(rA: 130, rE: -30, lA: 40, lE: 100, lean: -8, bob: 2),
      ], fx: ['🧪', '🫧'], about: 'Swirls the flask and shakes the hips.'),
      const Dance('penguin_belly', 'Belly Slide', '🧊', 300, 3, [
        Pose(lean: 24, lA: 20, rA: 20, head: 10, bob: 5, dx: -16),
        Pose(lean: 24, lA: 20, rA: 20, head: 10, bob: 5),
        Pose(lean: 24, lA: 20, rA: 20, head: 10, bob: 5, dx: 16),
        Pose(lean: 24, lA: 20, rA: 20, head: 10, bob: 5),
      ], fx: ['🧊', '💨'], about: 'Slides along the ice on his tummy.'),
    ],

    // ---------------------------------------------------------------- Inky the octopus
    'octopus': [
      const Dance('octopus_double', 'Double Flip', '🌀', 260, 2, [
        Pose(lA: 40, rA: 40, bob: 10),
        Pose(lA: 170, rA: 170, bob: -26, tumble: 90),
        Pose(lA: 90, lE: 90, rA: 90, rE: 90, bob: -36, tumble: 270, flip: 10),
        Pose(lA: 90, lE: 90, rA: 90, rE: 90, bob: -34, tumble: 450, flip: -10),
        Pose(lA: 120, rA: 120, bob: -22, tumble: 630),
        Pose(lA: 30, rA: 30, bob: 11, tumble: 720),
        Pose(lA: 175, rA: 175, bob: -4, tumble: 720),
      ], fx: ['🌀', '🤩'], about: 'Two flips in one jump.'),
      const Dance('octopus_swirl', 'Paint Swirl', '🎨', 230, 4, [
        Pose(lA: 170, rA: 60, lean: 5),
        Pose(lA: 110, rA: 110, bob: -6, spin: 120),
        Pose(lA: 60, rA: 170, lean: -5, spin: 240),
        Pose(lA: 110, rA: 110, bob: -6, spin: 360),
      ], fx: ['🎨', '🖌️'], about: 'Twirls round painting the air with both arms.'),
      const Dance('octopus_wave', 'Tentacle Wave', '🌊', 300, 4, [
        Pose(lA: 150, rA: 40, lean: 6),
        Pose(lA: 100, rA: 90),
        Pose(lA: 40, rA: 150, lean: -6),
        Pose(lA: 90, rA: 100),
      ], fx: ['🌊', '🫧'], about: 'A wave rolls from one tentacle to the other.'),
      const Dance('octopus_jelly', 'Jelly Bounce', '🫧', 190, 8, [
        Pose(lA: 70, rA: 150, bob: -16, lean: 3),
        Pose(lA: 130, rA: 80, bob: 7, lean: -3),
      ], fx: ['🫧', '💜'], about: 'Bounces up and down like a happy jellyfish.'),
      const Dance('octopus_gallery', 'Gallery Pose', '🖼️', 650, 3, [
        Pose(rA: 160, lA: 90, lE: 70, head: -10, lean: -5),
        Pose(rA: 90, lA: 160, head: 10, lean: 5),
        Pose(rA: 150, rE: 60, lA: 60, lE: 100),
        Pose(rA: 100, lA: 100, head: -6, bob: -4),
      ], fx: ['🖼️', '✨'], about: 'Strikes one artistic pose after another.'),
      const Dance('octopus_jive', 'Eight Arm Jive', '🕺', 150, 12, [
        Pose(lA: 150, rA: 30, lE: 40, rE: 100, bob: -3, lean: 4),
        Pose(lA: 30, rA: 150, lE: 100, rE: 40, bob: -3, lean: -4),
      ], fx: ['🕺', '🎵'], about: 'Arms go in every direction at once.'),
    ],

    // ------------------------------------------------------------------ Cleo the crow
    'crow': [
      const Dance('crow_twist', 'Aerial Twist', '🌪️', 290, 2, [
        Pose(lA: 40, rA: 60, bob: 9, lean: -4),
        Pose(lA: 170, rA: 170, bob: -26, spin: 90, tumble: 90),
        Pose(lA: 140, lE: 60, rA: 140, rE: 60, bob: -34, spin: 180, tumble: 180),
        Pose(lA: 100, rA: 100, bob: -24, spin: 270, tumble: 270),
        Pose(lA: 30, rA: 30, bob: 10, spin: 360, tumble: 360),
        Pose(lA: 160, rA: 160, bob: -3, spin: 360, tumble: 360),
      ], fx: ['🌪️', '⭐'], about: 'A flip and a twirl at the same time.'),
      const Dance('crow_strut', 'Raven Strut', '🪶', 220, 3, [
        Pose(head: 10, dx: -6, lean: 4, legL: 5, lA: 50, rA: 100),
        Pose(head: -10, lean: -2, bob: -2, lA: 70, rA: 80),
        Pose(head: 10, dx: 6, lean: 4, legR: 5, lA: 100, rA: 50),
        Pose(head: -10, lean: -2, bob: -2, lA: 80, rA: 70),
      ], fx: ['🪶', '😎'], about: 'Struts about with a proud, bobbing head.'),
      const Dance('crow_shuffle', 'Card Shuffle', '🃏', 130, 14, [
        Pose(lA: 55, rA: 110, lean: 4, bob: -1),
        Pose(lA: 110, rA: 55, lean: -4, bob: -1),
      ], fx: ['🃏', '♠️'], about: 'Shuffles the wings like a deck of cards.'),
      const Dance('crow_caw', 'Caw Caw Flap', '📢', 210, 6, [
        Pose(lA: 160, rA: 160, head: -14, bob: -10, lean: -5, rE: 20),
        Pose(lA: 50, rA: 50, head: -4, bob: 2),
      ], fx: ['📢', '🪽'], about: 'Throws the head back and flaps while cawing.'),
      const Dance('crow_glide', 'Midnight Glide', '🌙', 620, 3, [
        Pose(lA: 150, rA: 150, dx: -14, lean: -9, bob: -8),
        Pose(lA: 140, rA: 140, bob: -12),
        Pose(lA: 150, rA: 150, dx: 14, lean: 9, bob: -8),
        Pose(lA: 140, rA: 140, bob: -12),
      ], fx: ['🌙', '✨'], about: 'Soars slowly from side to side under the moon.'),
      const Dance('crow_lean', 'Anti-Gravity Lean', '🕴️', 700, 3, [
        Pose(lean: 24, lA: 100, rA: 100, head: -8),
        Pose(lA: 60, rA: 60),
        Pose(lean: -24, lA: 100, rA: 100, head: 8),
        Pose(lA: 60, rA: 60),
      ], fx: ['🕴️', '✨'], about: 'Leans over further than anybody should.'),
    ],

    // ------------------------------------------------------------------- Coco the cat
    'cat': [
      const Dance('cat_somersault', 'Somersault', '🐈', 300, 2, [
        Pose(lA: 50, rA: 50, bob: 11, lean: 8),
        Pose(lA: 70, lE: 90, rA: 70, rE: 90, bob: -14, tumble: 120, lean: 4),
        Pose(lA: 60, lE: 100, rA: 60, rE: 100, bob: -20, tumble: 240),
        Pose(lA: 90, rA: 90, bob: -8, tumble: 330),
        Pose(lA: 30, rA: 30, bob: 10, tumble: 360),
        Pose(lA: 170, rA: 170, bob: -3, tumble: 360),
      ], fx: ['🐈', '⭐'], about: 'A neat forward roll, landing on her feet.'),
      const Dance('cat_stretch', 'Cat Stretch', '🧘', 700, 2, [
        Pose(lA: 175, rA: 175, lean: -10, head: -10, bob: -4),
        Pose(lA: 40, rA: 40, lean: 20, head: 14, bob: 8),
        Pose(lA: 175, rA: 175, lean: -10, head: -10, bob: -4),
        Pose(lA: 60, rA: 60),
      ], fx: ['🧘', '💤'], about: 'A long, lazy stretch, up high then down low.'),
      const Dance('cat_samba', 'Samba Sway', '💃', 280, 6, [
        Pose(lA: 130, rA: 30, lean: 12, dx: -10, bob: -3, legL: 3),
        Pose(lA: 30, rA: 130, lean: -12, dx: 10, bob: -3, legR: 3),
      ], fx: ['💃', '🎶'], about: 'Hips swaying side to side to the samba.'),
      const Dance('cat_tailspin', 'Tail Spin', '🌀', 220, 5, [
        Pose(lA: 60, lE: 100, rA: 60, rE: 100, bob: -4),
        Pose(lA: 60, lE: 100, rA: 60, rE: 100, bob: -8, spin: 360),
      ], fx: ['🌀', '🐾'], about: 'Spins round fast with her paws tucked in.'),
      const Dance('cat_pounce', 'Pounce Leap', '🐾', 330, 3, [
        Pose(lA: 40, rA: 40, bob: 14, lean: 12, head: 8),
        Pose(lA: 110, rA: 110, bob: -30, lean: -14, dx: 10),
        Pose(lA: 80, rA: 80, bob: 8, lean: 6),
      ], fx: ['🐾', '💨'], about: 'Crouches low, then pounces with a giant leap.'),
      const Dance('cat_disco', 'Disco Fever', '🪩', 330, 5, [
        Pose(lA: 170, rA: 35, lean: 8),
        Pose(lA: 100, rA: 100, bob: -3),
        Pose(lA: 35, rA: 170, lean: -8),
        Pose(lA: 100, rA: 100, bob: -3),
      ], fx: ['🪩', '✨'], about: 'Points to the sky and back to the floor.'),
    ],

    // ---------------------------------------------------------- Bao the football panda
    // (the ball is always at his feet, so every dance is a football dance)
    'panda': [
      const Dance('panda_bicycle', 'Bicycle Kick', '🚲', 320, 2, [
        Pose(lA: 40, rA: 40, bob: 8, lean: 6),
        Pose(lA: 160, rA: 160, bob: -22, lean: -10, tumble: -70, legR: 7),
        Pose(lA: 130, lE: 60, rA: 130, rE: 60, bob: -32, tumble: -180, legR: 7, legL: 4),
        Pose(lA: 90, rA: 90, bob: -18, tumble: -290, legL: 5),
        Pose(lA: 30, rA: 30, bob: 9, tumble: -360),
        Pose(lA: 170, rA: 170, bob: -4, tumble: -360),
      ], fx: ['⚽', '🔥'], about: 'Flips upside down and kicks the ball over his head.'),
      const Dance('panda_juggle', 'Juggle Dance', '🤹', 240, 4, [
        Pose(lA: 70, rA: 70, legL: 8, bob: -3, head: 6),
        Pose(lA: 90, rA: 90, bob: -6, head: -4),
        Pose(lA: 70, rA: 70, legR: 8, bob: -3, head: -6),
        Pose(lA: 90, rA: 90, bob: -6, head: 4),
      ], fx: ['⚽', '✨'], about: 'Keeps the ball in the air with both feet.'),
      const Dance('panda_goal', 'Goal Celebration', '🎉', 300, 3, [
        Pose(lA: 60, rA: 60, bob: 6),
        Pose(lA: 178, rA: 178, bob: -18, spin: 180, head: 8),
        Pose(lA: 170, rA: 170, bob: -4, spin: 360),
      ], fx: ['🎉', '🥅'], about: 'Spins with both arms up after scoring.'),
      const Dance('panda_dribble', 'Dribble Shuffle', '👟', 200, 4, [
        Pose(lA: 50, rA: 100, legL: 6, dx: -12, lean: 6, bob: -2),
        Pose(lA: 70, rA: 70, bob: -4),
        Pose(lA: 100, rA: 50, legR: 6, dx: 12, lean: -6, bob: -2),
        Pose(lA: 70, rA: 70, bob: -4),
      ], fx: ['👟', '💨'], about: 'Zigzags quickly with the ball between his feet.'),
      const Dance('panda_header', 'Header Hop', '🤕', 260, 5, [
        Pose(lA: 40, rA: 40, bob: 8, head: -6),
        Pose(lA: 120, rA: 120, bob: -22, head: 16, lean: 4),
        Pose(lA: 90, rA: 90, bob: -4, head: -4),
      ], fx: ['⚽', '💪'], about: 'Jumps high and nods the ball with his head.'),
      const Dance('panda_slide', 'Knee Slide', '🧎', 420, 2, [
        Pose(lA: 60, rA: 60, bob: 4),
        Pose(lA: 170, rA: 170, dx: -16, lean: 22, bob: 12, head: -8),
        Pose(lA: 160, rA: 160, dx: 16, lean: 22, bob: 12, head: 8),
        Pose(lA: 60, rA: 60, bob: 2),
      ], fx: ['🧎', '🔥'], about: 'Slides across the grass on his knees, arms wide.'),
    ],
  };

  static const _dabL = Pose(lA: 112, lE: 118, rA: 152, rE: 0, head: -16, lean: -5, bob: 1);
  static const _point = Pose(rA: 150, lA: 52, lE: -75, lean: 7, head: 8);

  /// The dances of a character (by friend id).
  static List<Dance> of(String friendId) => byFriend[friendId] ?? const [];

  static Dance pick(String friendId, [Random? rnd]) {
    final list = of(friendId);
    return list[(rnd ?? Random()).nextInt(list.length)];
  }

  /// Every dance of every character.
  static Iterable<Dance> get all => byFriend.values.expand((d) => d);
}
