package com.aramharb.mimo

import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

// ===================================================================================
// Spelling Bee: Mimo says a word, the child builds it from letter tiles.
// ===================================================================================
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun SpellingScreen(game: GameState, voice: Voice, back: () -> Unit) {
    var round by remember { mutableIntStateOf(0) }
    val words = remember(round) { Content.spellingRound(game.difficulty, 6) }
    var idx by remember(round) { mutableIntStateOf(0) }
    var score by remember(round) { mutableIntStateOf(0) }
    var mood by remember(round) { mutableStateOf(Mood.NORMAL) }
    var reactKey by remember { mutableIntStateOf(0) }

    val done = idx >= words.size
    val w = words.getOrNull(idx)
    val tiles = remember(round, idx) { if (w == null) emptyList() else Content.tiles(w.word, game.difficulty) }
    val slots = remember(round, idx) { mutableStateListOf<Int>() }
    var solved by remember(round, idx) { mutableStateOf(false) }
    var wrong by remember(round, idx) { mutableStateOf(false) }
    var failedOnce by remember(round, idx) { mutableStateOf(false) }

    LaunchedEffect(round, idx) {
        val cur = words.getOrNull(idx)
        if (cur != null) voice.say("Spell the word: ${cur.word}")
    }
    LaunchedEffect(wrong) {
        if (wrong) {
            delay(800)
            slots.clear()
            wrong = false
            mood = Mood.NORMAL
        }
    }
    LaunchedEffect(done) {
        if (done && words.isNotEmpty()) {
            game.finishRound(Subject.SPELLING, score, words.size)
            mood = Mood.HAPPY
            reactKey++
            voice.say("Spelling finished! You spelled $score words on the first try!")
        }
    }

    fun place(j: Int) {
        val cur = w ?: return
        if (solved || wrong || j in slots || slots.size >= cur.word.length) return
        slots.add(j)
        if (slots.size == cur.word.length) {
            val guess = slots.map { tiles[it] }.joinToString("")
            if (guess == cur.word) {
                solved = true
                if (!failedOnce) score++
                game.recordAnswer(Subject.SPELLING, true)
                mood = Mood.HAPPY
                reactKey++
                voice.say("${cur.word.toList().joinToString(", ")}. ${cur.word}! ${Content.praise.random()}")
            } else {
                wrong = true
                failedOnce = true
                game.recordAnswer(Subject.SPELLING, false)
                mood = Mood.SAD
                reactKey++
                voice.say("Hmm, that's not it. Try again!")
            }
        }
    }

    fun hint() {
        val cur = w ?: return
        if (solved || wrong) return
        if (!game.spend(2)) {
            voice.say("You need two coins for a hint.")
            return
        }
        failedOnce = true
        val prefixOk = slots.indices.all { tiles[slots[it]] == cur.word[it] }
        if (!prefixOk) slots.clear()
        val next = cur.word[slots.size]
        val j = tiles.indices.firstOrNull { it !in slots && tiles[it] == next } ?: return
        place(j)
    }

    ScreenScaffold("Spelling Bee", "🔤", game, back) {
        MimoTalk(game, voice, mood, reactKey)
        Spacer(Modifier.height(8.dp))

        if (!done && w != null) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text("Word ${idx + 1}/${words.size}", fontSize = 13.sp, color = Ink)
                Spacer(Modifier.width(8.dp))
                ProgressBar(idx / words.size.toFloat(), Orange, Modifier.weight(1f))
            }
            Spacer(Modifier.height(8.dp))
            Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(20.dp), color = Color.White, shadowElevation = 3.dp) {
                Column(Modifier.padding(16.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(w.emoji, fontSize = 72.sp)
                    Spacer(Modifier.height(8.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        for (i in w.word.indices) {
                            val ch = slots.getOrNull(i)?.let { tiles[it].uppercaseChar().toString() } ?: ""
                            Box(
                                Modifier
                                    .size(46.dp)
                                    .clip(RoundedCornerShape(10.dp))
                                    .background(
                                        when {
                                            solved -> Mint
                                            wrong -> Rose
                                            else -> Color(0xFFFFF3E0)
                                        }
                                    )
                                    .clickable(enabled = !solved && !wrong && ch.isNotEmpty()) { slots.removeAt(i) },
                                contentAlignment = Alignment.Center
                            ) { Text(ch, fontSize = 26.sp, fontWeight = FontWeight.Bold, color = Ink) }
                        }
                    }
                    Spacer(Modifier.height(8.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        Chip("🔊 Say it", onClick = { voice.say(w.word) })
                        Chip("💡 Hint (2 🪙)", onClick = { hint() })
                    }
                }
            }
            Spacer(Modifier.height(12.dp))
            FlowRow(
                Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                tiles.forEachIndexed { j, c ->
                    val used = j in slots
                    Box(
                        Modifier
                            .size(54.dp)
                            .clip(RoundedCornerShape(14.dp))
                            .background(if (used) Color(0x33FFFFFF) else Orange)
                            .clickable(enabled = !used) { place(j) },
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            if (used) "" else c.uppercaseChar().toString(),
                            fontSize = 28.sp, fontWeight = FontWeight.ExtraBold, color = Color.White
                        )
                    }
                }
            }
            if (solved) {
                Spacer(Modifier.height(12.dp))
                BigButton(if (idx == words.size - 1) "Finish 🏁" else "Next word ▶") { idx++ }
            }
        } else if (done) {
            Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(20.dp), color = Color.White, shadowElevation = 3.dp) {
                Column(Modifier.padding(20.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(if (score == words.size) "🏆" else "🐝", fontSize = 56.sp)
                    Text("$score / ${words.size} on the first try", fontSize = 22.sp, fontWeight = FontWeight.Bold, color = Ink)
                }
            }
            Spacer(Modifier.height(12.dp))
            BigButton("Play again 🔁") { round++ }
            Spacer(Modifier.height(8.dp))
            BigButton("Back home 🏠", color = Color(0xFF26A69A)) { back() }
        }
    }
}

// ===================================================================================
// Memory Match: match each picture with its word in the language you're learning.
// ===================================================================================
@Composable
fun MemoryScreen(game: GameState, voice: Voice, back: () -> Unit) {
    var round by remember { mutableIntStateOf(0) }
    var lang by remember { mutableStateOf(game.targetLang) }
    val cards = remember(round, lang) { Content.memoryCards(game.difficulty, lang) }
    val up = remember(round, lang) { mutableStateListOf<Int>() }
    val matched = remember(round, lang) { mutableStateListOf<Int>() }
    var moves by remember(round, lang) { mutableIntStateOf(0) }
    var locked by remember(round, lang) { mutableStateOf(false) }
    var mood by remember(round, lang) { mutableStateOf(Mood.NORMAL) }
    var reactKey by remember { mutableIntStateOf(0) }
    val scope = rememberCoroutineScope()
    val won = matched.size == cards.size

    fun flip(i: Int) {
        if (locked || i in up || i in matched) return
        up.add(i)
        val c = cards[i]
        voice.say(c.speakText, c.speakLang)
        if (up.size == 2) {
            moves++
            val a = cards[up[0]]
            val b = cards[up[1]]
            if (a.pair == b.pair) {
                matched.addAll(up)
                up.clear()
                mood = Mood.HAPPY
                reactKey++
                if (matched.size == cards.size) {
                    game.winMemory()
                    voice.say("You matched them all in $moves moves! Amazing!")
                }
            } else {
                locked = true
                mood = Mood.THINK
                scope.launch {
                    delay(1000)
                    up.clear()
                    locked = false
                    mood = Mood.NORMAL
                }
            }
        }
    }

    val cols = 4
    ScreenScaffold("Memory Match", "🧠", game, back) {
        LangChips(lang, listOf("en", "fr", "es", "ar")) { lang = it; game.targetLang = if (it == "en") game.targetLang else it }
        MimoTalk(game, voice, mood, reactKey, hint = "Match each picture with its word!")
        VoiceWarning(voice)
        Text("Moves: $moves   ·   Pairs: ${matched.size / 2}/${cards.size / 2}", fontSize = 14.sp, color = Ink, modifier = Modifier.padding(vertical = 6.dp))

        for (r in cards.indices.chunked(cols)) {
            Row(Modifier.fillMaxWidth().padding(vertical = 4.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                for (i in r) {
                    val c = cards[i]
                    val shown = i in up || i in matched
                    Surface(
                        Modifier.weight(1f).aspectRatio(0.8f).clip(RoundedCornerShape(14.dp)).clickable { flip(i) },
                        shape = RoundedCornerShape(14.dp),
                        color = if (i in matched) Mint else if (shown) Color.White else Orange,
                        shadowElevation = 3.dp
                    ) {
                        Box(contentAlignment = Alignment.Center) {
                            if (shown) {
                                Text(
                                    c.face, fontSize = if (c.isText) 15.sp else 32.sp, fontWeight = FontWeight.Bold,
                                    color = Ink, textAlign = TextAlign.Center
                                )
                            } else {
                                Text("❓", fontSize = 28.sp)
                            }
                        }
                    }
                }
                repeat(cols - r.size) { Spacer(Modifier.weight(1f)) }
            }
        }
        if (won) {
            Spacer(Modifier.height(12.dp))
            Text("🎉 You won! +10 🪙", fontSize = 20.sp, fontWeight = FontWeight.Bold, color = Ink, modifier = Modifier.align(Alignment.CenterHorizontally))
            Spacer(Modifier.height(8.dp))
            BigButton("Play again 🔁") { round++ }
        }
    }
}
