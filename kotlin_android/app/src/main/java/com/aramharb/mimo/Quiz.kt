package com.aramharb.mimo

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.clickable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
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

/** One generic multiple-choice engine used by Math, Science, Languages, Counting and Clock. */
@Composable
fun QuizScreen(subject: Subject, game: GameState, voice: Voice, back: () -> Unit) {
    var lang by remember { mutableStateOf(game.targetLang) }
    var round by remember { mutableIntStateOf(0) }
    val questions = remember(subject, lang, round) { Content.round(subject, game.difficulty, lang, 8) }
    var idx by remember(questions) { mutableIntStateOf(0) }
    var picked by remember(questions) { mutableStateOf<Int?>(null) }
    var score by remember(questions) { mutableIntStateOf(0) }
    var mood by remember(questions) { mutableStateOf(Mood.NORMAL) }
    var reactKey by remember { mutableIntStateOf(0) }

    val done = idx >= questions.size
    val q = questions.getOrNull(idx)

    LaunchedEffect(questions, idx) {
        val cur = questions.getOrNull(idx)
        if (cur != null) voice.say(cur.speak, cur.speakLang)
    }
    LaunchedEffect(questions, done) {
        if (done && questions.isNotEmpty()) {
            game.finishRound(subject, score, questions.size)
            mood = if (score >= questions.size / 2) Mood.HAPPY else Mood.NORMAL
            reactKey++
            voice.say(
                if (score == questions.size) "Perfect score! You are a superstar!"
                else "Round finished! You got $score out of ${questions.size}."
            )
        }
    }

    fun choose(i: Int) {
        val cur = q ?: return
        if (picked != null) return
        picked = i
        val ok = i == cur.answer
        game.recordAnswer(subject, ok)
        reactKey++
        if (ok) { score++; mood = Mood.HAPPY } else mood = Mood.SAD
        val lead = if (ok) Content.praise.random() else Content.oops.random()
        if (cur.reveal.isNotEmpty()) {
            voice.say(cur.reveal, cur.revealLang, caption = "$lead ${cur.explain}")
        } else {
            voice.say("$lead ${cur.explain}")
        }
    }

    ScreenScaffold(subject.title, subject.emoji, game, back) {
        if (subject == Subject.LANGUAGE) {
            LangChips(lang, listOf("fr", "es", "ar")) { lang = it; game.targetLang = it; game.save() }
            VoiceWarning(voice)
        }
        MimoTalk(game, voice, mood, reactKey)
        Spacer(Modifier.height(8.dp))

        if (!done && q != null) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text("Question ${idx + 1}/${questions.size}", fontSize = 13.sp, color = Ink)
                Spacer(Modifier.width(8.dp))
                ProgressBar((idx + (if (picked != null) 1 else 0)) / questions.size.toFloat(), Orange, Modifier.weight(1f))
                Spacer(Modifier.width(8.dp))
                Text("⭐ $score", fontSize = 14.sp, fontWeight = FontWeight.Bold, color = Ink)
            }
            Spacer(Modifier.height(8.dp))

            Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(20.dp), color = Color.White, shadowElevation = 3.dp) {
                Column(Modifier.padding(16.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    val clk = q.clock
                    if (clk != null) {
                        ClockFace(clk.first, clk.second, Modifier.size(170.dp))
                        Spacer(Modifier.height(6.dp))
                    }
                    if (q.big.isNotEmpty()) {
                        val tooLong = q.big.length > 12
                        Text(
                            q.big, fontSize = if (tooLong) 30.sp else 54.sp, textAlign = TextAlign.Center,
                            lineHeight = if (tooLong) 38.sp else 62.sp
                        )
                    }
                    Text(
                        q.prompt, fontSize = 20.sp, fontWeight = FontWeight.Bold, color = Ink,
                        textAlign = TextAlign.Center, modifier = Modifier.padding(top = 4.dp)
                    )
                    Spacer(Modifier.height(6.dp))
                    Chip("🔊 Hear again", onClick = { voice.say(q.speak, q.speakLang) })
                }
            }
            Spacer(Modifier.height(10.dp))

            val tall = q.options.any { it.length > 14 }
            for (pair in q.options.indices.chunked(2)) {
                Row(Modifier.fillMaxWidth().padding(vertical = 4.dp), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    for (i in pair) {
                        val state = when {
                            picked == null -> 0
                            i == q.answer -> 1
                            i == picked -> 2
                            else -> 3
                        }
                        OptionButton(
                            q.options[i], state, Modifier.weight(1f),
                            fontSize = if (tall) 15 else if (q.options[i].length > 6) 18 else 24
                        ) { choose(i) }
                    }
                }
            }

            if (picked != null) {
                Spacer(Modifier.height(8.dp))
                Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(14.dp), color = Color(0xFFFFF9C4)) {
                    Text("💡 ${q.explain}", Modifier.padding(12.dp), fontSize = 14.sp, color = Ink)
                }
                Spacer(Modifier.height(8.dp))
                BigButton(if (idx == questions.size - 1) "Finish 🏁" else "Next ▶") {
                    picked = null
                    mood = Mood.NORMAL
                    idx++
                }
            }
        } else if (done) {
            val stars = when {
                score == questions.size -> "⭐⭐⭐"
                score >= questions.size * 0.6 -> "⭐⭐"
                score >= 1 -> "⭐"
                else -> "💪"
            }
            Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(20.dp), color = Color.White, shadowElevation = 3.dp) {
                Column(Modifier.padding(20.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(stars, fontSize = 48.sp)
                    Text("$score / ${questions.size} correct", fontSize = 24.sp, fontWeight = FontWeight.Bold, color = Ink)
                    Text(
                        "You earned ${score * 3 + (if (score == questions.size) 10 else 0)} 🪙 and ${score * 10} XP!",
                        fontSize = 15.sp, color = Ink, modifier = Modifier.padding(top = 6.dp)
                    )
                }
            }
            Spacer(Modifier.height(12.dp))
            BigButton("Play again 🔁") { round++ }
            Spacer(Modifier.height(8.dp))
            BigButton("Back home 🏠", color = Color(0xFF26A69A)) { back() }
        }
    }
}
