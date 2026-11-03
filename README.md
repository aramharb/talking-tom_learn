# 🐱 Mimo Learns — a Talking-Tom-style educational app (Flutter, Android)

Mimo is a talking teacher cat. Kids look after him (feed, play, dress up, put him to bed) and
**learn by doing it**: every correct answer earns coins, XP and food for Mimo.

![Mimo in different moods and outfits](test/goldens/mimo_moods.png)

## ▶️ Run it in Android Studio (3 steps)

1. **Install** [Flutter](https://docs.flutter.dev/get-started/install) and [Android Studio](https://developer.android.com/studio),
   then in Android Studio: *Settings → Plugins →* install **Flutter** (this also installs Dart).
   Run `flutter doctor` and accept the Android licences (`flutter doctor --android-licenses`).
2. **Open this folder** (the one containing `pubspec.yaml`) in Android Studio: *File → Open*.
   If asked, click **Pub get** (or run `flutter pub get`).
3. **Pick a device** (a USB phone with debugging on, or an emulator) and press ▶ **Run**,
   or from a terminal:
   ```bash
   flutter run
   ```

Build an installable APK: `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk`.

No Android Studio? Push to GitHub and open **Actions → "Build Flutter APK" → Artifacts** to download a debug APK.

> **Emulator tip:** speech recognition and some voices only work on emulators with Google Play and a microphone
> enabled (*Extended controls → Microphone*). On a real phone it just works. Languages other than English
> need their text-to-speech voice installed (*Settings → System → Languages → Text-to-speech*).

## Features
| Area | What it does |
|---|---|
| 🐱 **Living pet** | Cat drawn in code (no image assets): blinks, breathes, wags his tail, eyes follow your finger, mouth moves while talking. Hats, glasses, bow ties and fur colors. |
| ✋ **Touch & motion** | Stroke him to pet (purring + hearts), double-tap to make him dance, tap nose (sneeze), ears, tail, belly, toes; long-press to purr; shake the phone or shake him and he gets dizzy. He yawns, waves and chats on his own when idle. |
| 🎙️ **Voice mode** | Mimo listens continuously and reacts to your voice: ears perk up while you talk, he startles at loud sounds, and he understands commands: *"tell me a joke"*, *"sing a song"*, *"dance"*, *"tell me a riddle"*, *"what is 7 times 8"*, *"spell banana"*, *"how do you say dog in French"*, *"open spelling"*, *"goodnight"*. Anything else he repeats back in a funny voice. |
| 🍎 **Math Kitchen** | Add/subtract/multiply/divide + word problems, 3 difficulty levels. Correct answers feed Mimo. |
| 🔬 **Science & World** | 38 multiple-choice questions (science, geography, body, space) with spoken explanations. |
| 🗣️ **Language Lab** | French / Spanish / Arabic vocabulary: translate, *listen & pick the picture*, meaning quiz. |
| 🦁 **Counting Safari** | Count emoji groups (up to 20). |
| 🕒 **Clock Class** | Read an analog clock (o'clock → 5-minute steps). |
| 🔤 **Spelling Bee** | Mimo says a word, kid builds it from letter tiles. Hints cost coins. |
| 🧠 **Memory Match** | Match pictures with their words in the language you're learning. |
| 🎤 **Echo & Speak** | Mimo repeats you in a funny voice (Kitten / Deep / Chipmunk / Slow). **"Say it right"** scores your pronunciation in English, French, Spanish or Arabic. |
| 📚 **Story Time** | 40 stories in 8 categories with a story of the day. Mimo reads aloud while each word lights up; every story ends with a lesson. |
| 🛍️ **Shop** | Spend coins on food, toys, hats, glasses, bow ties and fur colors. |
| 🏆 **Trophies** | 18 achievements, daily goal, daily streak, levels. |
| 💤 **Sleep** | Put Mimo to bed to restore energy. Food, energy, joy and brain meters change over time. |
| 👨‍👩‍👧 **Parent Zone** | Math-gated: accuracy per subject, difficulty, daily goal, language, voice pitch, sound on/off, rename pet, reset. |

Everything works **offline** (speech recognition may need internet on some phones). No ads, no accounts, no tracking;
progress is stored locally on the device.

## Project layout
```
lib/
  main.dart        app entry, achievement popups
  home.dart        pet room, gestures, voice mode, idle behaviour
  mimo_cat.dart    the animated cat (CustomPainter) + touch handling
  voice.dart       text-to-speech (Voice) and speech recognition (Ear)
  content.dart     question generators + spoken-command parser
  data.dart        stories, vocabulary, science questions, jokes, riddles, facts
  game_state.dart  coins/XP/needs/shop/trophies, saved with shared_preferences
  quiz.dart  games.dart  echo.dart  extra.dart   the screens
test/              logic, screen and golden-image tests
android/           Flutter's Android host project (permissions are in AndroidManifest.xml)
kotlin_android/    the original native Kotlin + Jetpack Compose version (kept for reference)
```

## Develop
```bash
flutter pub get
flutter analyze
flutter test                       # 19 tests: parser, question generators, every screen, a golden image
flutter test --update-goldens      # re-create test/goldens/mimo_moods.png after changing the cat
```

**Packages:** `flutter_tts`, `speech_to_text`, `shared_preferences`, `sensors_plus`.
