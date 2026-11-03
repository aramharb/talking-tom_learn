package com.aramharb.mimo

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.random.Random

sealed interface Screen {
    object Home : Screen
    data class Quiz(val subject: Subject) : Screen
    object Spelling : Screen
    object Memory : Screen
    object Echo : Screen
    object Story : Screen
    object Shop : Screen
    object Trophies : Screen
    object Parent : Screen
}

@Composable
fun MimoApp(game: GameState, voice: Voice, ear: Ear, ensureMic: (() -> Unit) -> Unit) {
    var screen by remember { mutableStateOf<Screen>(Screen.Home) }
    val back = { voice.stop(); ear.stop(); screen = Screen.Home }
    BackHandler(screen != Screen.Home) { back() }

    Box(Modifier.fillMaxSize()) {
        when (val s = screen) {
            Screen.Home -> HomeScreen(game, voice, ear, ensureMic) { screen = it }
            is Screen.Quiz -> QuizScreen(s.subject, game, voice, back)
            Screen.Spelling -> SpellingScreen(game, voice, back)
            Screen.Memory -> MemoryScreen(game, voice, back)
            Screen.Echo -> EchoScreen(game, voice, ear, ensureMic, back)
            Screen.Story -> StoryScreen(game, voice, back)
            Screen.Shop -> ShopScreen(game, voice, back)
            Screen.Trophies -> TrophiesScreen(game, back)
            Screen.Parent -> ParentScreen(game, voice, back)
        }

        val b = game.banner
        if (b != null) {
            LaunchedEffect(b.id, b.title) { voice.say("${b.title}! ${b.desc}") }
            AlertDialog(
                onDismissRequest = { game.banner = null },
                confirmButton = { TextButton({ game.banner = null }) { Text("Yay! 🎉", fontSize = 18.sp) } },
                title = { Text("${b.emoji} ${b.title}", fontWeight = FontWeight.Bold) },
                text = { Text(if (b.id == "lvl") b.desc else "${b.desc}\n\nBonus: +15 🪙") }
            )
        }
    }
}

private data class Tile(val emoji: String, val label: String, val target: Screen?)

@Composable
fun HomeScreen(game: GameState, voice: Voice, ear: Ear, ensureMic: (() -> Unit) -> Unit, go: (Screen) -> Unit) {
    var moodOverride by remember { mutableStateOf<Mood?>(null) }
    var overrideKey by remember { mutableIntStateOf(0) }
    var overrideMs by remember { mutableLongStateOf(2600L) }
    var reactKey by remember { mutableIntStateOf(0) }
    var voiceMode by remember { mutableStateOf(false) }
    var lastHeard by remember { mutableStateOf("") }
    var lastLoud by remember { mutableLongStateOf(0L) }
    var petCount by remember { mutableIntStateOf(0) }
    var routine by remember { mutableStateOf<Job?>(null) }
    val scope = rememberCoroutineScope()

    val baseMood = when {
        game.sleeping -> Mood.SLEEP
        game.food < 25 || game.joy < 20 -> Mood.SAD
        else -> Mood.NORMAL
    }
    // While the microphone is open Mimo perks up his ears.
    val mood = moodOverride ?: if (ear.listening && !game.sleeping) Mood.LISTEN else baseMood

    fun reactWith(m: Mood, ms: Long = 2600L) {
        moodOverride = m
        overrideMs = ms
        overrideKey++
        reactKey++
    }

    /** Starts a multi-step performance (joke, song, riddle...) and cancels the previous one. */
    fun perform(block: suspend CoroutineScope.() -> Unit) {
        routine?.cancel()
        voice.stop()
        routine = scope.launch {
            block()
        }
    }

    fun tellJoke() = perform {
        val j = Content.jokes.random()
        reactWith(Mood.THINK, 20000L)
        voice.sayWait(j.first)
        delay(900)
        reactWith(Mood.HAPPY, 5000L)
        voice.sayWait(j.second, pitch = 1.8f)
        delay(400)
        voice.say("Hehehe! Get it?", pitch = 1.9f)
    }

    fun tellRiddle() = perform {
        val r = Content.riddles.random()
        reactWith(Mood.THINK, 30000L)
        voice.sayWait("Here is a riddle. ${r.first}")
        delay(6000)
        reactWith(Mood.HAPPY, 4000L)
        voice.say("The answer is: ${r.second}!")
    }

    fun sing() = perform {
        val song = Content.songs.random()
        reactWith(Mood.DANCE, 120000L)
        voice.sayWait("Let's sing the ${song.first}!", pitch = 1.5f)
        for (line in song.second) {
            voice.sayWait(line, pitch = 1.7f, rate = 0.7f)
        }
        reactWith(Mood.HAPPY, 3000L)
        voice.say("Yay! That was fun!", pitch = 1.8f)
        game.touch(joyAdd = 10, smartsAdd = 3)
    }

    fun dance() = perform {
        reactWith(Mood.DANCE, 6000L)
        game.touch(joyAdd = 4)
        voice.sayWait("Let's dance! La la la!", pitch = 1.8f, rate = 0.8f)
    }

    fun goToSleep() {
        routine?.cancel()
        voice.say("Goodnight! Zzz... I'll rest and get my energy back.")
        game.sleeping = true
    }

    fun wake() {
        game.sleeping = false
        reactWith(Mood.HAPPY)
        voice.say("Good morning! I feel great!")
    }

    fun openTarget(t: String) {
        val screen: Screen = when (t) {
            "math" -> Screen.Quiz(Subject.MATH)
            "science" -> Screen.Quiz(Subject.SCIENCE)
            "language" -> Screen.Quiz(Subject.LANGUAGE)
            "counting" -> Screen.Quiz(Subject.COUNTING)
            "clock" -> Screen.Quiz(Subject.CLOCK)
            "spelling" -> Screen.Spelling
            "memory" -> Screen.Memory
            "echo" -> Screen.Echo
            "shop" -> Screen.Shop
            "trophies" -> Screen.Trophies
            else -> Screen.Story
        }
        voiceMode = false
        ear.stop()
        go(screen)
    }

    /** Called with whatever the child said. */
    fun hear(text: String) {
        lastHeard = text
        game.echoUsed()
        if (game.sleeping) {
            wake()
            return
        }
        when (val c = Commands.parse(text)) {
            Cmd.Joke -> tellJoke()
            Cmd.Riddle -> tellRiddle()
            Cmd.Sing -> sing()
            Cmd.Dance -> dance()
            Cmd.Sleep -> goToSleep()
            Cmd.Wave -> {
                reactWith(Mood.WAVE, 3000L)
                voice.say("Hello! I'm ${game.name}. Nice to hear you!", pitch = 1.7f)
            }
            Cmd.HowAreYou -> {
                reactWith(if (game.food < 30 || game.joy < 30) Mood.SAD else Mood.HAPPY)
                voice.say(
                    when {
                        game.food < 30 -> "I'm hungry! Answer some math questions to feed me."
                        game.energy < 25 -> "I'm so sleepy. Maybe it's time for bed?"
                        game.joy < 30 -> "I'm a little bored. Let's play a game!"
                        else -> "I'm purr-fect! Thank you for asking."
                    }
                )
            }
            Cmd.Name -> {
                reactWith(Mood.HAPPY)
                voice.say("My name is ${game.name}! I'm your teacher cat. What's your name?")
            }
            Cmd.Fact -> {
                reactWith(Mood.THINK, 6000L)
                voice.say(Content.facts.random())
            }
            Cmd.Help -> voice.say(Commands.helpText)
            Cmd.Story -> openTarget("story")
            is Cmd.Open -> {
                voice.say("Okay, let's go!")
                openTarget(c.target)
            }
            is Cmd.Spell -> perform {
                reactWith(Mood.THINK, 15000L)
                val letters = c.word.uppercase().toList().joinToString(", ")
                voice.sayWait("${c.word} is spelled: $letters.", rate = 0.75f)
                reactWith(Mood.HAPPY, 3000L)
                voice.say("${c.word}! Did you get it?")
            }
            is Cmd.Reply -> perform {
                reactWith(Mood.HAPPY, 8000L)
                if (c.intro.isNotEmpty()) {
                    voice.sayWait(c.intro)
                    voice.say(c.text, c.lang)
                } else {
                    voice.say(c.text)
                }
            }
            is Cmd.Say -> {
                // Classic talking-pet behavior: repeat what the child said in a funny voice.
                reactWith(Mood.HAPPY, 4000L)
                voice.say(c.text, pitch = 1.9f, rate = 1.1f)
            }
        }
    }

    fun toggleVoiceMode() {
        if (voiceMode) {
            voiceMode = false
            ear.stop()
            voice.say("Okay, I'll stop listening.")
        } else {
            ensureMic {
                if (ear.available()) {
                    voiceMode = true
                    voice.say("I'm listening! Try saying: tell me a joke.")
                } else {
                    voice.say("Sorry, this phone can't do speech recognition.")
                }
            }
        }
    }

    // ---- effects ----
    LaunchedEffect(overrideKey) {
        if (overrideKey > 0) {
            delay(overrideMs)
            moodOverride = null
        }
    }

    LaunchedEffect(Unit) {
        if (!game.greeted) {
            game.greeted = true
            delay(600)
            if (game.dailyGift) {
                game.dailyGift = false
                voice.say("Welcome back! Here are ten coins for visiting today. You are on a ${game.streak} day streak!")
            } else {
                voice.say("Hi! I'm ${game.name}, your teacher cat. Tap me, talk to me, or pick something to learn!")
            }
        }
    }

    LaunchedEffect(game.sleeping) {
        while (true) {
            delay(if (game.sleeping) 3000L else 30000L)
            game.tick()
        }
    }

    // continuous listening: reopen the microphone whenever Mimo is quiet
    LaunchedEffect(voiceMode) {
        while (voiceMode) {
            if (!voice.speaking && !ear.listening) {
                ear.start("en-US") { hear(it) }
            }
            delay(700)
        }
        ear.stop()
    }
    LaunchedEffect(ear.error) {
        if (voiceMode && (ear.error.contains("microphone") || ear.error.contains("not available"))) voiceMode = false
    }

    // reacting to loud sounds
    val loud = ear.rms > 0.88f
    LaunchedEffect(loud) {
        val t = System.currentTimeMillis()
        if (voiceMode && loud && t - lastLoud > 9000L && !voice.speaking) {
            lastLoud = t
            reactWith(Mood.DIZZY, 1800L)
            voice.say("Whoa! That's loud!", pitch = 1.9f)
        }
    }

    // shaking the phone
    LaunchedEffect(game.shakeKey) {
        if (game.shakeKey > 0 && !game.sleeping) {
            reactWith(Mood.DIZZY, 3500L)
            voice.say("Whoa! Earthquake! Everything is spinning!", pitch = 1.9f)
        }
    }

    // idle behavior: yawns, waves and hints so Mimo feels alive
    LaunchedEffect(Unit) {
        while (true) {
            delay(Random.nextLong(15000L, 28000L))
            if (!game.sleeping && moodOverride == null && !voice.speaking && !ear.listening) {
                when (Random.nextInt(5)) {
                    0 -> {
                        if (game.energy < 60) {
                            reactWith(Mood.YAWN, 3200L)
                            voice.say("Yaaaawn... I'm a little sleepy.", pitch = 1.1f, rate = 0.7f)
                        } else {
                            reactWith(Mood.WAVE, 2800L)
                            voice.say("Hi there! Want to learn something?")
                        }
                    }
                    1 -> {
                        reactWith(Mood.WAVE, 2800L)
                        voice.say("Psst! Try saying: tell me a joke.")
                    }
                    2 -> voice.say(
                        if (game.food < 50) "My tummy is rumbling! Math questions feed me."
                        else "Tap my nose, I dare you!"
                    )
                    3 -> {
                        reactWith(Mood.HAPPY)
                        voice.say("Meow!", pitch = 1.8f)
                    }
                    else -> voice.say("Did you know you can pet me? Slide your finger over my head!")
                }
            }
        }
    }

    val tiles = listOf(
        Tile("🍎", "Math", Screen.Quiz(Subject.MATH)),
        Tile("🔬", "Science", Screen.Quiz(Subject.SCIENCE)),
        Tile("🗣️", "Languages", Screen.Quiz(Subject.LANGUAGE)),
        Tile("🦁", "Counting", Screen.Quiz(Subject.COUNTING)),
        Tile("🕒", "Clock", Screen.Quiz(Subject.CLOCK)),
        Tile("🔤", "Spelling", Screen.Spelling),
        Tile("🧠", "Memory", Screen.Memory),
        Tile("🎤", "Echo", Screen.Echo),
        Tile("📚", "Stories", Screen.Story),
        Tile("🛍️", "Shop", Screen.Shop),
        Tile("🏆", "Trophies", Screen.Trophies),
        Tile("💤", "Sleep", null)
    )

    Box(Modifier.fillMaxSize()) {
        Column(
            Modifier
                .fillMaxSize()
                .background(Brush.verticalGradient(listOf(Color(0xFFFFE0B2), Color(0xFFFFF3E0), Color(0xFFD7B98E))))
                .padding(horizontal = 12.dp)
        ) {
            // top bar
            Row(Modifier.fillMaxWidth().padding(top = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text("${game.name} · Level ${game.level}", fontWeight = FontWeight.Bold, fontSize = 15.sp, color = Ink)
                    ProgressBar(game.xpInLevel / 100f, Orange, Modifier.fillMaxWidth(0.9f), 8.dp)
                }
                Chip("🪙 ${game.coins}")
                Spacer(Modifier.width(6.dp))
                Chip("🔥 ${game.streak}")
                Spacer(Modifier.width(6.dp))
                Chip("⚙️", onClick = { go(Screen.Parent) })
            }
            // needs
            Row(Modifier.fillMaxWidth().padding(top = 6.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                StatBar("🍖", game.food, Color(0xFFEF5350), Modifier.weight(1f))
                StatBar("⚡", game.energy, Color(0xFFFFCA28), Modifier.weight(1f))
                StatBar("😊", game.joy, Color(0xFF66BB6A), Modifier.weight(1f))
                StatBar("🧠", game.smarts, Color(0xFF42A5F5), Modifier.weight(1f))
            }
            // daily goal
            Row(Modifier.fillMaxWidth().padding(top = 4.dp), verticalAlignment = Alignment.CenterVertically) {
                Text(
                    if (game.goalClaimed) "🎯 Daily goal done! +20 🪙" else "🎯 Daily goal ${game.todayCorrect}/${game.dailyGoal}",
                    fontSize = 12.sp, color = Ink
                )
                Spacer(Modifier.width(8.dp))
                ProgressBar(game.todayCorrect / game.dailyGoal.toFloat(), Color(0xFF26A69A), Modifier.weight(1f), 6.dp)
            }

            // speech bubble
            Bubble(
                voice.bubble.ifEmpty { "Tap, pet or talk to me! Turn on 🎙️ Voice mode to chat." },
                Modifier.fillMaxWidth().padding(top = 8.dp)
            )
            if (voiceMode) {
                Text(
                    if (lastHeard.isEmpty()) "🎙️ Listening... say “tell me a joke”" else "🎙️ You said: “$lastHeard”",
                    fontSize = 12.sp, color = Color(0xFFC62828), textAlign = TextAlign.Center,
                    modifier = Modifier.fillMaxWidth().padding(top = 2.dp)
                )
            }

            // Mimo
            Box(Modifier.weight(1f).fillMaxWidth(), contentAlignment = Alignment.Center) {
                Text("🪟", fontSize = 44.sp, modifier = Modifier.align(Alignment.TopStart))
                Text("🪴", fontSize = 44.sp, modifier = Modifier.align(Alignment.BottomEnd))
                MimoHere(
                    game, voice, mood,
                    Modifier.fillMaxHeight(),
                    reactKey = reactKey,
                    earLevel = ear.rms,
                    onTap = { zone ->
                        if (game.sleeping) {
                            wake()
                        } else when (zone) {
                            Zone.HEAD -> {
                                routine?.cancel()
                                reactWith(Mood.HAPPY)
                                game.touch(joyAdd = 2, smartsAdd = 1)
                                voice.say(Content.facts.random())
                            }
                            Zone.BELLY -> {
                                routine?.cancel()
                                reactWith(Mood.HAPPY)
                                game.touch(joyAdd = 3)
                                voice.say(listOf("Hehe! That tickles!", "Meow ha ha ha!", "Stop it, I'm giggling!").random(), pitch = 1.8f)
                            }
                            Zone.FEET -> {
                                routine?.cancel()
                                reactWith(Mood.DIZZY)
                                voice.say("Whoa! Watch my toes! Boing boing!", pitch = 1.9f)
                            }
                            Zone.EARS -> {
                                routine?.cancel()
                                reactWith(Mood.LISTEN, 2200L)
                                voice.say("Hehe, my ears are ticklish!", pitch = 1.8f)
                            }
                            Zone.NOSE -> {
                                routine?.cancel()
                                reactWith(Mood.SNEEZE, 2000L)
                                voice.say("Ah... ah... achoo!", pitch = 1.8f, rate = 0.8f)
                            }
                            Zone.TAIL -> {
                                routine?.cancel()
                                reactWith(Mood.HAPPY)
                                voice.say("Meow! Careful with my tail!", pitch = 1.7f)
                            }
                        }
                    },
                    onDoubleTap = {
                        if (!game.sleeping) {
                            routine?.cancel()
                            reactWith(Mood.DANCE, 2600L)
                            game.touch(joyAdd = 3)
                            voice.say("Wheeee!", pitch = 1.9f)
                        }
                    },
                    onLongPress = {
                        if (!game.sleeping) {
                            routine?.cancel()
                            reactWith(Mood.PURR, 4200L)
                            game.touch(joyAdd = 4)
                            voice.say("Purrrrrr... that feels so nice.", pitch = 0.9f, rate = 0.6f)
                        }
                    },
                    onPet = {
                        if (!game.sleeping) {
                            petCount++
                            if (mood != Mood.PURR) reactWith(Mood.PURR, 3200L)
                            game.touch(joyAdd = 1)
                            if (petCount % 4 == 0 && !voice.speaking) {
                                voice.say(listOf("Purr purr purr.", "Mmm, right there!", "I love head scratches.").random(), pitch = 1.0f, rate = 0.7f)
                            }
                        }
                    },
                    onShake = {
                        if (!game.sleeping) {
                            routine?.cancel()
                            reactWith(Mood.DIZZY, 3500L)
                            voice.say("Whoa! Everything is spinning!", pitch = 1.9f)
                        }
                    }
                )
            }

            // quick actions
            Row(
                Modifier.fillMaxWidth().padding(vertical = 6.dp).horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Chip(
                    if (voiceMode) "🎙️ Listening… (tap to stop)" else "🎙️ Voice mode",
                    bg = if (voiceMode) Color(0xFFFFCDD2) else Color.White,
                    onClick = { toggleVoiceMode() }
                )
                Chip("😂 Joke", onClick = { if (!game.sleeping) tellJoke() })
                Chip("🎵 Sing", onClick = { if (!game.sleeping) sing() })
                Chip("💃 Dance", onClick = { if (!game.sleeping) dance() })
                Chip("🧩 Riddle", onClick = { if (!game.sleeping) tellRiddle() })
            }

            // activities
            Column(Modifier.fillMaxWidth().padding(bottom = 8.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                for (row in tiles.chunked(4)) {
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        for (t in row) {
                            TileButton(t, Modifier.weight(1f)) {
                                if (t.target != null) {
                                    game.sleeping = false
                                    voiceMode = false
                                    ear.stop()
                                    go(t.target)
                                } else {
                                    goToSleep()
                                }
                            }
                        }
                    }
                }
            }
        }

        if (game.sleeping) {
            Box(
                Modifier.fillMaxSize().background(Color(0xAA0D1B2A)).clickable { wake() },
                contentAlignment = Alignment.TopCenter
            ) {
                Text(
                    "😴 ${game.name} is sleeping... Energy ${game.energy}%\nTap (or say hello) to wake up",
                    Modifier.padding(top = 120.dp), color = Color.White, fontSize = 18.sp, textAlign = TextAlign.Center
                )
            }
        }
    }
}

@Composable
private fun TileButton(t: Tile, modifier: Modifier, onClick: () -> Unit) {
    Surface(
        modifier.clip(RoundedCornerShape(16.dp)).clickable { onClick() },
        shape = RoundedCornerShape(16.dp), color = Color.White.copy(alpha = 0.92f), shadowElevation = 3.dp
    ) {
        Column(Modifier.padding(vertical = 8.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Text(t.emoji, fontSize = 26.sp)
            Text(t.label, fontSize = 11.sp, fontWeight = FontWeight.SemiBold, color = Ink, maxLines = 1)
        }
    }
}
