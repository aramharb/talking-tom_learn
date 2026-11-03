# 🐱 Mimo Learns — a Talking-Tom-style educational Android app

Mimo is a talking teacher cat. Kids look after him (feed, play, dress up, put him to bed) and
**learn by doing it**: every correct answer earns coins, XP and food for Mimo.

## Features
| Area | What it does |
|---|---|
| 🐱 **Living pet** | Canvas-drawn cat (no image assets): blinks, breathes, wags tail, eyes follow your finger, mouth moves while talking. Tap head = fun fact, belly = giggle, toes = dizzy, long-press = riddle. |
| 🎙️ **Voice mode** | Mimo listens continuously and reacts to your voice: ears perk up while you talk, he startles at loud sounds, and he understands commands: *"tell me a joke"*, *"sing a song"*, *"dance"*, *"tell me a riddle"*, *"what is 7 times 8"*, *"spell banana"*, *"how do you say dog in French"*, *"open spelling"*, *"goodnight"*. Anything else he repeats back in a funny voice. |
| ✋ **Touch & motion** | Stroke him to pet (purring + hearts), double-tap to make him dance, tap nose (sneeze), ears, tail, belly, toes; long-press to purr; shake the phone or shake him and he gets dizzy. He also yawns, waves and chats on his own when idle. |
| 🍎 **Math Kitchen** | Add/subtract/multiply/divide + word problems, 3 difficulty levels. Correct answers feed Mimo. |
| 🔬 **Science & World** | 38 multiple-choice questions (science, geography, body, space) with spoken explanations. |
| 🗣️ **Language Lab** | French / Spanish / Arabic vocabulary: translate, *listen & pick the picture*, meaning quiz. Real pronunciation through Android TTS. |
| 🦁 **Counting Safari** | Count emoji groups (up to 20). |
| 🕒 **Clock Class** | Read an analog clock (o'clock → 5-minute steps). |
| 🔤 **Spelling Bee** | Mimo says a word, kid builds it from letter tiles. Hints cost coins. |
| 🧠 **Memory Match** | Match pictures with their words in the language you're learning. |
| 🎤 **Echo & Speak** | Say anything and Mimo repeats it in a funny voice (Kitten / Deep / Chipmunk / Slow). **"Say it right"** mode scores your pronunciation in English, French, Spanish or Arabic. |
| 📚 **Story Time** | Library of 40 stories in 8 categories (Science, Nature, Space, Kindness, Adventure, World, Math, Bedtime) with a story of the day. Mimo reads aloud while each word lights up, and every story ends with a lesson. |
| 🛍️ **Shop** | Spend coins on food, toys, hats, glasses, bow ties and fur colors. |
| 🏆 **Trophies** | 18 achievements, daily goal, daily streak, levels. |
| 💤 **Sleep** | Put Mimo to bed to restore energy. Needs (food, energy, joy, brain) change over time. |
| 👨‍👩‍👧 **Parent Zone** | Math-gated: accuracy per subject, difficulty, daily goal, language, voice pitch, sound on/off, rename pet, reset. |

Everything works **offline** (speech recognition may need internet on some phones). No ads, no accounts, no tracking; progress is stored locally in SharedPreferences.

## Get the APK (no Android Studio needed)
Push to GitHub, then **Actions → "Build Mimo Learns APK" → latest run → Artifacts → `MimoLearns-debug-apk`**.
Unzip it and install `app-debug.apk` on your phone (allow "install unknown apps").

## Build locally
Open this folder in **Android Studio** (Hedgehog or newer) and press ▶, or with Gradle 8.9+ and the Android SDK:
```bash
gradle assembleDebug
```

## Tech
Kotlin · Jetpack Compose (Material 3) · `TextToSpeech` · `SpeechRecognizer` · minSdk 24 / targetSdk 34 · package `com.aramharb.mimo`.

## Ideas for next versions
More languages & subjects, multiple pets, mini-games (drawing letters, music rhythm), cloud sync for parents, AI-generated questions via the Claude API.
