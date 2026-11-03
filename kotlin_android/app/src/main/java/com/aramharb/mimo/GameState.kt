package com.aramharb.mimo

import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.graphics.Color

data class ShopItem(
    val id: String,
    val slot: String,
    val name: String,
    val emoji: String,
    val price: Int,
    val food: Int = 0,
    val energy: Int = 0,
    val joy: Int = 0,
    val smarts: Int = 0
) {
    val consumable get() = slot == "food" || slot == "toy"
}

data class Achievement(val id: String, val emoji: String, val title: String, val desc: String)

object Catalog {
    val items = listOf(
        ShopItem("fish", "food", "Tasty Fish", "🐟", 5, food = 25),
        ShopItem("cake", "food", "Birthday Cake", "🍰", 12, food = 40, joy = 15),
        ShopItem("milk", "food", "Warm Milk", "🥛", 6, food = 10, energy = 30),
        ShopItem("brainfood", "food", "Brain Berries", "🫐", 10, food = 15, smarts = 25),
        ShopItem("ball", "toy", "Bouncy Ball", "⚽", 8, joy = 35),
        ShopItem("book", "toy", "Picture Book", "📚", 10, joy = 20, smarts = 15),
        ShopItem("cap", "hat", "Red Cap", "🧢", 30),
        ShopItem("party", "hat", "Party Hat", "🎉", 25),
        ShopItem("grad", "hat", "Graduation Cap", "🎓", 40),
        ShopItem("crown", "hat", "Golden Crown", "👑", 80),
        ShopItem("round", "glass", "Smart Glasses", "🤓", 35),
        ShopItem("sun", "glass", "Sunglasses", "😎", 45),
        ShopItem("bow", "neck", "Red Bow", "🎀", 20),
        ShopItem("tie", "neck", "Blue Tie", "👔", 25),
        ShopItem("orange", "fur", "Orange Fur", "🟧", 0),
        ShopItem("gray", "fur", "Gray Fur", "⬜", 15),
        ShopItem("white", "fur", "Snow Fur", "🤍", 15),
        ShopItem("black", "fur", "Night Fur", "🖤", 15),
        ShopItem("pink", "fur", "Pink Fur", "🩷", 25),
        ShopItem("blue", "fur", "Blue Fur", "💙", 25)
    )

    fun furColor(id: String): Color = when (id) {
        "gray" -> Color(0xFF9E9E9E)
        "white" -> Color(0xFFF5F5F5)
        "black" -> Color(0xFF424242)
        "pink" -> Color(0xFFF48FB1)
        "blue" -> Color(0xFF64B5F6)
        else -> Color(0xFFFFA726)
    }
}

class GameState(context: Context) {
    private val sp = context.getSharedPreferences("mimo_prefs", Context.MODE_PRIVATE)

    var name by mutableStateOf(sp.getString("name", "Mimo") ?: "Mimo")
    var coins by mutableIntStateOf(sp.getInt("coins", 20))
    var xp by mutableIntStateOf(sp.getInt("xp", 0))
    var food by mutableIntStateOf(sp.getInt("food", 70))
    var energy by mutableIntStateOf(sp.getInt("energy", 80))
    var joy by mutableIntStateOf(sp.getInt("joy", 70))
    var smarts by mutableIntStateOf(sp.getInt("smarts", 30))
    var streak by mutableIntStateOf(sp.getInt("streak", 0))
    var todayCorrect by mutableIntStateOf(sp.getInt("todayCorrect", 0))
    var goalClaimed by mutableStateOf(sp.getBoolean("goalClaimed", false))

    var sound by mutableStateOf(sp.getBoolean("sound", true))
    var difficulty by mutableIntStateOf(sp.getInt("difficulty", 1))
    var targetLang by mutableStateOf(sp.getString("targetLang", "fr") ?: "fr")
    var pitch by mutableFloatStateOf(sp.getFloat("pitch", 1.4f))
    var dailyGoal by mutableIntStateOf(sp.getInt("dailyGoal", 10))

    var hat by mutableStateOf(sp.getString("hat", "") ?: "")
    var glass by mutableStateOf(sp.getString("glass", "") ?: "")
    var neck by mutableStateOf(sp.getString("neck", "") ?: "")
    var fur by mutableStateOf(sp.getString("fur", "orange") ?: "orange")
    var owned by mutableStateOf(sp.getStringSet("owned", setOf("fur:orange"))?.toSet() ?: setOf("fur:orange"))
    var unlocked by mutableStateOf(sp.getStringSet("unlocked", emptySet())?.toSet() ?: emptySet())

    var sleeping by mutableStateOf(false)
    var banner by mutableStateOf<Achievement?>(null)
    var dailyGift by mutableStateOf(false)
    var greeted = false
    var shakeKey by mutableIntStateOf(0)

    private val counters = mutableStateMapOf<String, Int>()

    val level get() = xp / 100 + 1
    val xpInLevel get() = xp % 100

    init {
        for (k in sp.all.keys) if (k.startsWith("n_")) counters[k] = sp.getInt(k, 0)

        val now = System.currentTimeMillis()
        val last = sp.getLong("ts", now)
        val hours = ((now - last) / 3_600_000f).coerceIn(0f, 48f)
        food = (food - (hours * 5).toInt()).coerceAtLeast(10)
        joy = (joy - (hours * 4).toInt()).coerceAtLeast(10)
        smarts = (smarts - (hours * 1.5f).toInt()).coerceAtLeast(5)
        energy = (energy + (hours * 2).toInt()).coerceAtMost(100)

        val today = now / 86_400_000L
        val prev = sp.getLong("day", 0L)
        if (prev != today) {
            streak = if (prev == today - 1) streak + 1 else 1
            todayCorrect = 0
            goalClaimed = false
            coins += 10
            dailyGift = true
        }
        sp.edit().putLong("day", today).apply()
        save()
    }

    // ---------- counters ----------
    fun count(key: String): Int = counters["n_$key"] ?: 0
    private fun bump(key: String, by: Int = 1) {
        counters["n_$key"] = count(key) + by
    }

    fun correctOf(s: Subject) = count("c_${s.name}")
    fun totalOf(s: Subject) = count("t_${s.name}")
    private fun totalCorrect() = Subject.values().sumOf { correctOf(it) }

    // ---------- rules ----------
    private val rules: List<Pair<Achievement, () -> Boolean>> = listOf(
        Achievement("first", "🌱", "First Steps", "Answer your first question") to { totalCorrect() >= 1 },
        Achievement("c50", "🧠", "Brainy Cat", "50 correct answers") to { totalCorrect() >= 50 },
        Achievement("c200", "🎓", "Little Genius", "200 correct answers") to { totalCorrect() >= 200 },
        Achievement("math", "🧮", "Math Wizard", "30 correct in Math Kitchen") to { correctOf(Subject.MATH) >= 30 },
        Achievement("sci", "🔬", "Little Scientist", "30 correct in Science") to { correctOf(Subject.SCIENCE) >= 30 },
        Achievement("lang", "🌍", "Polyglot", "30 correct in Language Lab") to { correctOf(Subject.LANGUAGE) >= 30 },
        Achievement("count", "🦁", "Safari Counter", "25 correct in Counting") to { correctOf(Subject.COUNTING) >= 25 },
        Achievement("clock", "⏰", "Time Keeper", "20 correct in Clock Class") to { correctOf(Subject.CLOCK) >= 20 },
        Achievement("spell", "🐝", "Spelling Champ", "20 words spelled") to { correctOf(Subject.SPELLING) >= 20 },
        Achievement("perfect", "💯", "Perfect Round", "Get every question right in a round") to { count("perfect") >= 1 },
        Achievement("mem", "🃏", "Memory Master", "Win 5 memory games") to { count("memwin") >= 5 },
        Achievement("echo", "🦜", "Parrot Cat", "Use Echo & Speak 10 times") to { count("echo") >= 10 },
        Achievement("speak", "🎤", "Clear Speaker", "Pronounce 5 phrases correctly") to { count("speakwin") >= 5 },
        Achievement("story", "📚", "Story Lover", "Listen to 3 stories") to { count("story") >= 3 },
        Achievement("shop", "🛍️", "Shopper", "Buy something in the shop") to { count("buy") >= 1 },
        Achievement("streak3", "🔥", "On Fire", "3 day streak") to { streak >= 3 },
        Achievement("streak7", "🏅", "Weekly Hero", "7 day streak") to { streak >= 7 },
        Achievement("lvl5", "⭐", "Level 5", "Reach level 5") to { level >= 5 }
    )

    val achievements: List<Achievement> get() = rules.map { it.first }

    private fun check() {
        for ((a, f) in rules) {
            if (a.id !in unlocked && f()) {
                unlocked = unlocked + a.id
                coins += 15
                banner = a
            }
        }
    }

    // ---------- events ----------
    fun addXp(n: Int) {
        val before = level
        xp += n
        if (level > before) {
            banner = Achievement("lvl", "⬆️", "Level $level!", "$name is getting smarter!")
        }
    }

    fun recordAnswer(s: Subject, ok: Boolean) {
        bump("t_${s.name}")
        if (ok) {
            bump("c_${s.name}")
            coins += 3
            addXp(10)
            smarts = (smarts + 4).coerceAtMost(100)
            joy = (joy + 2).coerceAtMost(100)
            if (s == Subject.MATH) food = (food + 8).coerceAtMost(100)
            todayCorrect++
            if (todayCorrect >= dailyGoal && !goalClaimed) {
                goalClaimed = true
                coins += 20
            }
        } else {
            joy = (joy - 2).coerceAtLeast(0)
        }
        check()
        save()
    }

    fun finishRound(s: Subject, score: Int, total: Int) {
        if (total > 0 && score == total) {
            bump("perfect")
            coins += 10
        }
        check()
        save()
    }

    fun winMemory() {
        bump("memwin"); coins += 10; addXp(25); joy = (joy + 15).coerceAtMost(100); smarts = (smarts + 8).coerceAtMost(100)
        bump("t_${Subject.MEMORY.name}"); bump("c_${Subject.MEMORY.name}")
        check(); save()
    }

    fun echoUsed() {
        bump("echo"); coins += 1; addXp(3); joy = (joy + 3).coerceAtMost(100)
        check(); save()
    }

    fun speakResult(ok: Boolean) {
        bump("t_${Subject.ECHO.name}")
        if (ok) {
            bump("speakwin"); bump("c_${Subject.ECHO.name}")
            coins += 5; addXp(15); smarts = (smarts + 5).coerceAtMost(100)
        }
        check(); save()
    }

    fun storyRead() {
        bump("story"); addXp(10); smarts = (smarts + 10).coerceAtMost(100); joy = (joy + 5).coerceAtMost(100)
        check(); save()
    }

    fun touch(joyAdd: Int = 0, smartsAdd: Int = 0) {
        joy = (joy + joyAdd).coerceIn(0, 100)
        smarts = (smarts + smartsAdd).coerceIn(0, 100)
    }

    fun spend(n: Int): Boolean {
        if (coins < n) return false
        coins -= n
        save()
        return true
    }

    fun tick() {
        if (sleeping) {
            energy = (energy + 3).coerceAtMost(100)
        } else {
            food = (food - 1).coerceAtLeast(0)
            joy = (joy - 1).coerceAtLeast(0)
            energy = (energy - 1).coerceAtLeast(0)
        }
        save()
    }

    // ---------- shop ----------
    fun buy(item: ShopItem): Boolean {
        if (!spend(item.price)) return false
        bump("buy")
        if (item.consumable) {
            food = (food + item.food).coerceAtMost(100)
            energy = (energy + item.energy).coerceAtMost(100)
            joy = (joy + item.joy).coerceAtMost(100)
            smarts = (smarts + item.smarts).coerceAtMost(100)
            addXp(2)
        } else {
            owned = owned + "${item.slot}:${item.id}"
            wear(item.slot, item.id)
        }
        check(); save()
        return true
    }

    fun owns(item: ShopItem) = "${item.slot}:${item.id}" in owned

    fun equipped(item: ShopItem) = when (item.slot) {
        "hat" -> hat == item.id
        "glass" -> glass == item.id
        "neck" -> neck == item.id
        "fur" -> fur == item.id
        else -> false
    }

    fun wear(slot: String, id: String) {
        when (slot) {
            "hat" -> hat = id
            "glass" -> glass = id
            "neck" -> neck = id
            "fur" -> if (id.isNotEmpty()) fur = id
        }
        save()
    }

    // ---------- persistence ----------
    fun save() {
        val e = sp.edit()
        e.putString("name", name).putInt("coins", coins).putInt("xp", xp)
            .putInt("food", food).putInt("energy", energy).putInt("joy", joy).putInt("smarts", smarts)
            .putInt("streak", streak).putInt("todayCorrect", todayCorrect).putBoolean("goalClaimed", goalClaimed)
            .putBoolean("sound", sound).putInt("difficulty", difficulty).putString("targetLang", targetLang)
            .putFloat("pitch", pitch).putInt("dailyGoal", dailyGoal)
            .putString("hat", hat).putString("glass", glass).putString("neck", neck).putString("fur", fur)
            .putStringSet("owned", owned.toSet()).putStringSet("unlocked", unlocked.toSet())
            .putLong("ts", System.currentTimeMillis())
        for ((k, v) in counters) e.putInt(k, v)
        e.apply()
    }

    fun resetAll() {
        sp.edit().clear().apply()
        counters.clear()
        name = "Mimo"; coins = 20; xp = 0; food = 70; energy = 80; joy = 70; smarts = 30
        streak = 1; todayCorrect = 0; goalClaimed = false
        hat = ""; glass = ""; neck = ""; fur = "orange"
        owned = setOf("fur:orange"); unlocked = emptySet()
        sp.edit().putLong("day", System.currentTimeMillis() / 86_400_000L).apply()
        save()
    }
}
