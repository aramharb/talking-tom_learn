package com.aramharb.mimo

import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Slider
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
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
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.random.Random

// ===================================================================================
// Stories: Mimo reads aloud while each word lights up, so kids can follow along.
// ===================================================================================
@Composable
fun StoryScreen(game: GameState, voice: Voice, back: () -> Unit) {
    var open by remember { mutableStateOf<Story?>(null) }
    var category by remember { mutableStateOf<String?>(null) }
    val rewarded = remember { mutableStateOf(setOf<String>()) }
    val today = remember { StoryCatalog.storyOfTheDay() }

    ScreenScaffold("Story Time", "📚", game, {
        if (open != null) { voice.stop(); open = null } else back()
    }) {
        MimoTalk(
            game, voice, if (voice.speaking) Mood.NORMAL else Mood.HAPPY,
            hint = "I know ${StoryCatalog.all.size} stories! Pick one and I'll read it to you."
        )
        Spacer(Modifier.height(8.dp))

        val s = open
        if (s == null) {
            // category tabs
            Row(Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Chip("📚 All", bg = if (category == null) Orange.copy(alpha = 0.4f) else Color.White, onClick = { category = null })
                for ((name, emoji) in StoryCatalog.categories) {
                    Chip("$emoji $name", bg = if (category == name) Orange.copy(alpha = 0.4f) else Color.White, onClick = { category = name })
                }
            }
            Spacer(Modifier.height(8.dp))

            if (category == null) {
                Surface(
                    Modifier.fillMaxWidth().clip(RoundedCornerShape(18.dp)).clickable { open = today },
                    shape = RoundedCornerShape(18.dp), color = Color(0xFFFFF59D), shadowElevation = 3.dp
                ) {
                    Row(Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                        Text(today.emoji, fontSize = 38.sp)
                        Spacer(Modifier.width(12.dp))
                        Column(Modifier.weight(1f)) {
                            Text("⭐ Story of the day", fontSize = 12.sp, color = Color(0xFF6D4C41))
                            Text(today.title, fontSize = 18.sp, fontWeight = FontWeight.Bold, color = Ink)
                        }
                        Text("▶", fontSize = 22.sp, color = Orange)
                    }
                }
                Spacer(Modifier.height(4.dp))
            }

            val list = StoryCatalog.inCategory(category)
            Text("${list.size} stories", fontSize = 12.sp, color = Ink, modifier = Modifier.padding(vertical = 4.dp))
            for (story in list) {
                val read = story.title in rewarded.value
                Surface(
                    Modifier.fillMaxWidth().padding(vertical = 4.dp).clip(RoundedCornerShape(16.dp)).clickable { open = story },
                    shape = RoundedCornerShape(16.dp), color = Color.White, shadowElevation = 2.dp
                ) {
                    Row(Modifier.padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
                        Text(story.emoji, fontSize = 32.sp)
                        Spacer(Modifier.width(12.dp))
                        Column(Modifier.weight(1f)) {
                            Text(story.title, fontSize = 17.sp, fontWeight = FontWeight.Bold, color = Ink)
                            val cat = StoryCatalog.categories.firstOrNull { it.first == story.category }
                            Text("${cat?.second ?: ""} ${story.category}", fontSize = 12.sp, color = Color(0xFF6D4C41))
                        }
                        Text(if (read) "✅" else "▶", fontSize = 20.sp, color = Orange)
                    }
                }
            }
        } else {
            val reading = voice.currentText == s.text && voice.speaking
            val range = if (voice.currentText == s.text) voice.range else null
            Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(20.dp), color = Color.White, shadowElevation = 3.dp) {
                Column(Modifier.padding(16.dp)) {
                    Text("${s.emoji} ${s.title}", fontSize = 22.sp, fontWeight = FontWeight.Bold, color = Ink)
                    Spacer(Modifier.height(8.dp))
                    val text = buildAnnotatedString {
                        if (range == null || range.first < 0 || range.last >= s.text.length) {
                            append(s.text)
                        } else {
                            append(s.text.substring(0, range.first))
                            withStyle(SpanStyle(background = Color(0xFFFFEB3B), fontWeight = FontWeight.Bold)) {
                                append(s.text.substring(range.first, range.last + 1))
                            }
                            append(s.text.substring(range.last + 1))
                        }
                    }
                    Text(text, fontSize = 19.sp, lineHeight = 28.sp, color = Ink)
                    if (s.lesson.isNotEmpty()) {
                        Spacer(Modifier.height(10.dp))
                        Surface(shape = RoundedCornerShape(12.dp), color = Color(0xFFE8F5E9)) {
                            Text("💡 ${s.lesson}", Modifier.padding(10.dp), fontSize = 14.sp, color = Ink)
                        }
                    }
                }
            }
            Spacer(Modifier.height(10.dp))
            if (reading) {
                BigButton("⏹ Stop", color = Color(0xFFE53935)) { voice.stop() }
            } else {
                BigButton("▶ Read to me") {
                    voice.say(s.text, caption = s.title, rate = 0.85f)
                    if (s.title !in rewarded.value) {
                        rewarded.value = rewarded.value + s.title
                        game.storyRead()
                    }
                }
            }
            Spacer(Modifier.height(8.dp))
            BigButton("📚 More stories", color = Color(0xFF26A69A)) { voice.stop(); open = null }
        }
    }
}

// ===================================================================================
// Shop: spend coins on food, toys, hats, glasses and fur colors.
// ===================================================================================
@Composable
fun ShopScreen(game: GameState, voice: Voice, back: () -> Unit) {
    var mood by remember { mutableStateOf(Mood.NORMAL) }
    var reactKey by remember { mutableIntStateOf(0) }
    val sections = listOf(
        "food" to "🍖 Food", "toy" to "🎾 Toys", "hat" to "🎩 Hats",
        "glass" to "🕶️ Glasses", "neck" to "🎀 Neckwear", "fur" to "🎨 Fur color"
    )

    ScreenScaffold("Shop", "🛍️", game, back) {
        MimoTalk(game, voice, mood, reactKey, hint = "Spend your coins on treats and style!")
        for ((slot, title) in sections) {
            Text(title, fontSize = 17.sp, fontWeight = FontWeight.Bold, color = Ink, modifier = Modifier.padding(top = 12.dp, bottom = 4.dp))
            for (item in Catalog.items.filter { it.slot == slot }) {
                val owned = game.owns(item) || (slot == "fur" && item.price == 0)
                val worn = game.equipped(item)
                Surface(
                    Modifier.fillMaxWidth().padding(vertical = 3.dp),
                    shape = RoundedCornerShape(14.dp), color = if (worn) Mint else Color.White, shadowElevation = 2.dp
                ) {
                    Row(Modifier.padding(horizontal = 12.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                        Text(item.emoji, fontSize = 28.sp)
                        Spacer(Modifier.width(10.dp))
                        Column(Modifier.weight(1f)) {
                            Text(item.name, fontSize = 15.sp, fontWeight = FontWeight.SemiBold, color = Ink)
                            val perks = buildList {
                                if (item.food > 0) add("🍖+${item.food}")
                                if (item.energy > 0) add("⚡+${item.energy}")
                                if (item.joy > 0) add("😊+${item.joy}")
                                if (item.smarts > 0) add("🧠+${item.smarts}")
                            }
                            if (perks.isNotEmpty()) Text(perks.joinToString("  "), fontSize = 12.sp, color = Color(0xFF6D4C41))
                        }
                        val label = when {
                            item.consumable -> "Buy ${item.price}🪙"
                            owned && worn && slot != "fur" -> "Take off"
                            owned && worn -> "Wearing ✓"
                            owned -> "Wear"
                            else -> "Buy ${item.price}🪙"
                        }
                        Chip(label, bg = Color(0xFFFFE0B2), onClick = {
                            if (item.consumable || !owned) {
                                if (game.buy(item)) {
                                    mood = if (item.consumable) Mood.EAT else Mood.HAPPY
                                    reactKey++
                                    voice.say(if (item.consumable) "Yum! Thank you!" else "Wow, I love my new ${item.name}!")
                                } else {
                                    mood = Mood.SAD
                                    voice.say("You need more coins. Answer questions to earn them!")
                                }
                            } else if (worn && slot != "fur") {
                                game.wear(slot, "")
                            } else {
                                game.wear(slot, item.id)
                                mood = Mood.HAPPY
                                reactKey++
                            }
                        })
                    }
                }
            }
        }
    }
}

// ===================================================================================
// Trophies: streak, daily goal and achievements for the child.
// ===================================================================================
@Composable
fun TrophiesScreen(game: GameState, back: () -> Unit) {
    ScreenScaffold("Trophies", "🏆", game, back) {
        Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(18.dp), color = Color.White, shadowElevation = 2.dp) {
            Column(Modifier.padding(14.dp)) {
                Text("Level ${game.level}  ·  ${game.xp} XP", fontSize = 18.sp, fontWeight = FontWeight.Bold, color = Ink)
                ProgressBar(game.xpInLevel / 100f, Orange, Modifier.fillMaxWidth().padding(vertical = 6.dp))
                Text("🔥 ${game.streak} day streak   ·   🎯 ${game.todayCorrect}/${game.dailyGoal} today", fontSize = 14.sp, color = Ink)
            }
        }
        Spacer(Modifier.height(8.dp))
        Text(
            "${game.unlocked.size}/${game.achievements.size} unlocked", fontSize = 14.sp, color = Ink,
            modifier = Modifier.padding(vertical = 4.dp)
        )
        for (a in game.achievements) {
            val got = a.id in game.unlocked
            Surface(
                Modifier.fillMaxWidth().padding(vertical = 3.dp),
                shape = RoundedCornerShape(14.dp), color = if (got) Color(0xFFFFF59D) else Color(0xFFEEEEEE)
            ) {
                Row(Modifier.padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text(if (got) a.emoji else "🔒", fontSize = 28.sp)
                    Spacer(Modifier.width(10.dp))
                    Column {
                        Text(a.title, fontSize = 16.sp, fontWeight = FontWeight.Bold, color = if (got) Ink else Color(0xFF757575))
                        Text(a.desc, fontSize = 12.sp, color = Color(0xFF6D4C41))
                    }
                }
            }
        }
    }
}

// ===================================================================================
// Parent zone: math gate, progress report and settings.
// ===================================================================================
@Composable
fun ParentScreen(game: GameState, voice: Voice, back: () -> Unit) {
    val a = remember { Random.nextInt(6, 10) }
    val b = remember { Random.nextInt(6, 10) }
    var answer by remember { mutableStateOf("") }
    var open by remember { mutableStateOf(false) }
    var confirmReset by remember { mutableStateOf(false) }
    var nameDraft by remember { mutableStateOf(game.name) }

    ScreenScaffold("Parent Zone", "👨‍👩‍👧", game, back) {
        if (!open) {
            Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(18.dp), color = Color.White, shadowElevation = 2.dp) {
                Column(Modifier.padding(16.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    Text("Grown-ups only 🔐", fontSize = 20.sp, fontWeight = FontWeight.Bold, color = Ink)
                    Text("Solve to continue: $a × $b = ?", fontSize = 16.sp, color = Ink, modifier = Modifier.padding(vertical = 8.dp))
                    OutlinedTextField(
                        value = answer, onValueChange = { answer = it.filter { c -> c.isDigit() }.take(3) },
                        singleLine = true, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number)
                    )
                    Spacer(Modifier.height(10.dp))
                    BigButton("Unlock") { if (answer == (a * b).toString()) open = true else answer = "" }
                }
            }
            return@ScreenScaffold
        }

        Text("📊 Learning report", fontSize = 18.sp, fontWeight = FontWeight.Bold, color = Ink, modifier = Modifier.padding(vertical = 6.dp))
        Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(18.dp), color = Color.White, shadowElevation = 2.dp) {
            Column(Modifier.padding(14.dp)) {
                for (s in Subject.values()) {
                    val t = game.totalOf(s)
                    val c = game.correctOf(s)
                    val acc = if (t == 0) 0f else c / t.toFloat()
                    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.padding(vertical = 4.dp)) {
                        Text("${s.emoji} ${s.title}", Modifier.weight(1f), fontSize = 13.sp, color = Ink)
                        Text(if (t == 0) "—" else "$c/$t · ${(acc * 100).toInt()}%", fontSize = 13.sp, fontWeight = FontWeight.Bold, color = Ink)
                    }
                    ProgressBar(acc, Color(0xFF26A69A), Modifier.fillMaxWidth(), 6.dp)
                }
                Text(
                    "Tip: topics with low accuracy are great to practise together. Ask your child to explain the answer back to you!",
                    fontSize = 12.sp, color = Color(0xFF6D4C41), modifier = Modifier.padding(top = 10.dp)
                )
            }
        }

        Text("⚙️ Settings", fontSize = 18.sp, fontWeight = FontWeight.Bold, color = Ink, modifier = Modifier.padding(top = 16.dp, bottom = 6.dp))
        Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(18.dp), color = Color.White, shadowElevation = 2.dp) {
            Column(Modifier.padding(14.dp)) {
                Text("Pet name", fontSize = 13.sp, color = Ink)
                OutlinedTextField(
                    value = nameDraft,
                    onValueChange = { nameDraft = it.take(12); if (nameDraft.isNotBlank()) game.name = nameDraft.trim() },
                    singleLine = true
                )
                Spacer(Modifier.height(10.dp))
                Text("Difficulty", fontSize = 13.sp, color = Ink)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.padding(vertical = 4.dp)) {
                    listOf(1 to "🌱 Easy (4-6)", 2 to "🌿 Medium (7-9)", 3 to "🌳 Hard (10+)").forEach { (d, label) ->
                        Chip(label, bg = if (game.difficulty == d) Orange.copy(alpha = 0.4f) else Color(0xFFF5F5F5), onClick = { game.difficulty = d; game.save() })
                    }
                }
                Text("Daily goal (correct answers)", fontSize = 13.sp, color = Ink, modifier = Modifier.padding(top = 8.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.padding(vertical = 4.dp)) {
                    listOf(5, 10, 20).forEach { g ->
                        Chip("$g", bg = if (game.dailyGoal == g) Orange.copy(alpha = 0.4f) else Color(0xFFF5F5F5), onClick = { game.dailyGoal = g; game.save() })
                    }
                }
                Text("Language to learn", fontSize = 13.sp, color = Ink, modifier = Modifier.padding(top = 8.dp))
                LangChips(game.targetLang, listOf("fr", "es", "ar")) { game.targetLang = it; game.save() }
                Row(Modifier.fillMaxWidth().padding(top = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text("🔊 Mimo speaks out loud", Modifier.weight(1f), fontSize = 14.sp, color = Ink)
                    Switch(checked = game.sound, onCheckedChange = { game.sound = it; game.save(); if (!it) voice.stop() })
                }
                Text("Mimo's voice pitch", fontSize = 13.sp, color = Ink, modifier = Modifier.padding(top = 8.dp))
                Slider(
                    value = game.pitch, onValueChange = { game.pitch = it },
                    onValueChangeFinished = { game.save(); voice.say("Hello! This is how I sound.") },
                    valueRange = 0.6f..2.0f
                )
                Spacer(Modifier.height(6.dp))
                BigButton("🗑️ Reset all progress", color = Color(0xFFE53935)) { confirmReset = true }
            }
        }
    }

    if (confirmReset) {
        AlertDialog(
            onDismissRequest = { confirmReset = false },
            title = { Text("Reset everything?") },
            text = { Text("Coins, level, outfits and trophies will be deleted. This cannot be undone.") },
            confirmButton = {
                TextButton({ game.resetAll(); nameDraft = game.name; confirmReset = false }) { Text("Reset", color = Color(0xFFE53935)) }
            },
            dismissButton = { TextButton({ confirmReset = false }) { Text("Cancel") } }
        )
    }
}
