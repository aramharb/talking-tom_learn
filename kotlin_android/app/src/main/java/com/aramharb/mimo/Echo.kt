package com.aramharb.mimo

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private data class VoiceStyle(val emoji: String, val label: String, val pitch: Float, val rate: Float)

private val styles = listOf(
    VoiceStyle("🐱", "Kitten", 1.9f, 1.15f),
    VoiceStyle("🙂", "Normal", 1.0f, 0.95f),
    VoiceStyle("🧔", "Deep", 0.5f, 0.8f),
    VoiceStyle("🐿️", "Chipmunk", 2.0f, 1.5f),
    VoiceStyle("🐌", "Slow", 1.2f, 0.5f)
)

@Composable
fun EchoScreen(game: GameState, voice: Voice, ear: Ear, ensureMic: (() -> Unit) -> Unit, back: () -> Unit) {
    var coach by remember { mutableStateOf(false) } // false = echo, true = pronunciation coach
    var lang by remember { mutableStateOf("en") }
    var style by remember { mutableIntStateOf(0) }
    var heard by remember { mutableStateOf("") }
    var mood by remember { mutableStateOf(Mood.NORMAL) }
    var reactKey by remember { mutableIntStateOf(0) }
    var phraseIdx by remember { mutableIntStateOf(0) }
    var score by remember { mutableStateOf<Int?>(null) }

    val phrases = remember(lang, game.difficulty) { Content.phrases(lang, game.difficulty).shuffled() }
    val target = phrases[phraseIdx % phrases.size]
    val vs = styles[style]
    val effMood = if (ear.listening) Mood.LISTEN else mood

    fun onHeard(text: String) {
        heard = text
        if (!coach) {
            game.echoUsed()
            mood = Mood.HAPPY
            reactKey++
            voice.say(text, lang, pitch = vs.pitch, rate = vs.rate)
        } else {
            val sim = Content.similarity(text, target)
            val pct = (sim * 100).toInt()
            score = pct
            val ok = pct >= 75
            game.speakResult(ok)
            reactKey++
            if (ok) {
                mood = Mood.HAPPY
                voice.say("${Content.praise.random()} You said it ${pct} percent right!", "en")
            } else {
                mood = Mood.SAD
                voice.say("Good try! I heard: $text. Let's listen again.", "en")
            }
        }
    }

    fun listen() {
        ensureMic {
            voice.stop()
            score = null
            ear.start(Content.recogTags[lang] ?: "en-US") { onHeard(it) }
        }
    }

    ScreenScaffold("Echo & Speak", "🎤", game, back) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Chip("🦜 Echo", bg = if (!coach) Orange.copy(alpha = 0.35f) else Color.White, onClick = { coach = false; score = null; heard = "" })
            Chip("🎯 Say it right", bg = if (coach) Orange.copy(alpha = 0.35f) else Color.White, onClick = { coach = true; score = null; heard = "" })
        }
        LangChips(lang, listOf("en", "fr", "es", "ar")) { lang = it; phraseIdx = 0; score = null; heard = "" }
        VoiceWarning(voice)

        MimoTalk(
            game, voice, effMood, reactKey,
            hint = if (coach) "Listen to me, then say it back!" else "Say anything and I'll repeat it in a funny voice!"
        )
        Spacer(Modifier.height(8.dp))

        if (coach) {
            Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(20.dp), color = Color.White, shadowElevation = 3.dp) {
                Column(Modifier.padding(16.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    Text("Say this:", fontSize = 13.sp, color = Ink)
                    Text(
                        target, fontSize = 26.sp, fontWeight = FontWeight.Bold, color = Ink,
                        textAlign = TextAlign.Center, modifier = Modifier.padding(vertical = 6.dp)
                    )
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        Chip("🔊 Listen", onClick = { voice.say(target, lang, pitch = 1.0f, rate = 0.8f) })
                        Chip("⏭ Another", onClick = { phraseIdx++; score = null; heard = "" })
                    }
                    val sc = score
                    if (sc != null) {
                        Spacer(Modifier.height(8.dp))
                        Text(
                            "${if (sc >= 75) "✅" else "🔁"} $sc% match",
                            fontSize = 20.sp, fontWeight = FontWeight.Bold, color = if (sc >= 75) Color(0xFF2E7D32) else Color(0xFFC62828)
                        )
                    }
                }
            }
        } else {
            Text("Mimo's voice", fontSize = 13.sp, color = Ink, modifier = Modifier.padding(top = 4.dp))
            Row(Modifier.fillMaxWidth().padding(vertical = 4.dp), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                styles.forEachIndexed { i, s ->
                    Chip(
                        "${s.emoji}", bg = if (i == style) Orange.copy(alpha = 0.4f) else Color.White,
                        onClick = { style = i; voice.say("This is my ${s.label} voice!", lang, pitch = s.pitch, rate = s.rate) }
                    )
                }
            }
        }

        if (heard.isNotEmpty()) {
            Spacer(Modifier.height(6.dp))
            Bubble("You said: “$heard”", Modifier.fillMaxWidth())
        }
        if (ear.error.isNotEmpty()) {
            Text(ear.error, color = Color(0xFFC62828), fontSize = 13.sp, modifier = Modifier.padding(top = 6.dp))
        }

        Spacer(Modifier.height(14.dp))
        // microphone button; pulses with the loudness of the voice
        Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
            val pulse = 76 + (ear.rms * 28f).toInt()
            Box(
                Modifier.size(pulse.dp).clip(CircleShape).background(if (ear.listening) Color(0xFFE53935) else Orange)
                    .clickable { if (ear.listening) ear.stop() else listen() },
                contentAlignment = Alignment.Center
            ) { Text(if (ear.listening) "⏹" else "🎤", fontSize = 34.sp) }
        }
        Text(
            if (ear.listening) "Listening... speak now!" else "Tap the microphone and talk",
            Modifier.fillMaxWidth().padding(top = 8.dp), textAlign = TextAlign.Center, fontSize = 14.sp, color = Ink
        )
    }
}
