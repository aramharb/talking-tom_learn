package com.aramharb.mimo

/** What Mimo understood from something the child said. Pure logic, no Android dependencies. */
sealed interface Cmd {
    object Joke : Cmd
    object Riddle : Cmd
    object Sing : Cmd
    object Dance : Cmd
    object Sleep : Cmd
    object Wave : Cmd
    object HowAreYou : Cmd
    object Name : Cmd
    object Fact : Cmd
    object Help : Cmd
    object Story : Cmd
    data class Open(val target: String) : Cmd
    data class Spell(val word: String) : Cmd
    data class Reply(val text: String, val lang: String = "en", val intro: String = "") : Cmd
    data class Say(val text: String) : Cmd
}

object Commands {

    private val numberWords = mapOf(
        "zero" to 0, "one" to 1, "two" to 2, "three" to 3, "four" to 4, "five" to 5, "six" to 6, "seven" to 7,
        "eight" to 8, "nine" to 9, "ten" to 10, "eleven" to 11, "twelve" to 12, "thirteen" to 13, "fourteen" to 14,
        "fifteen" to 15, "sixteen" to 16, "seventeen" to 17, "eighteen" to 18, "nineteen" to 19, "twenty" to 20,
        "thirty" to 30, "forty" to 40, "fifty" to 50, "sixty" to 60, "seventy" to 70, "eighty" to 80, "ninety" to 90,
        "hundred" to 100
    )

    private val mathRegex = Regex("""(\d+)\s*(multiplied by|divided by|plus|minus|times|over|[+\-x*/÷×])\s*(\d+)""")
    private val spellRegex = Regex("""spell (?:the word |out )?([a-z]+)""")
    private val translateRegex = Regex("""(?:how do you say|how do i say|translate|say) ([a-z ]+?) (?:in|to|into) (french|spanish|arabic)""")
    private val sayRegex = Regex("""^(?:say|repeat after me|repeat|tell me) (.+)$""")

    private fun normalize(raw: String): String {
        var t = raw.lowercase().trim().replace("?", "").replace("!", "").replace(",", "")
        for ((w, n) in numberWords) t = t.replace(Regex("\\b$w\\b"), n.toString())
        return t
    }

    private fun has(t: String, vararg words: String) =
        words.any { Regex("\\b" + Regex.escape(it) + "\\b").containsMatchIn(t) }

    fun parse(raw: String): Cmd {
        val t = normalize(raw)
        if (t.isEmpty()) return Cmd.Say(raw)

        mathRegex.find(t)?.let { m ->
            val a = m.groupValues[1].toLongOrNull()
            val b = m.groupValues[3].toLongOrNull()
            if (a != null && b != null) {
                val op = m.groupValues[2]
                val (sym, word) = when (op) {
                    "plus", "+" -> "+" to "plus"
                    "minus", "-" -> "−" to "minus"
                    "divided by", "over", "/", "÷" -> "÷" to "divided by"
                    else -> "×" to "times"
                }
                val result = when (sym) {
                    "+" -> (a + b).toString()
                    "−" -> (a - b).toString()
                    "×" -> (a * b).toString()
                    else -> when {
                        b == 0L -> return Cmd.Reply("I can't divide by zero! Nobody can, not even a cat.")
                        a % b == 0L -> (a / b).toString()
                        else -> "${a / b} remainder ${a % b}"
                    }
                }
                return Cmd.Reply("$a $word $b equals $result. Now you try one!")
            }
        }

        spellRegex.find(t)?.let {
            return Cmd.Spell(it.groupValues[1])
        }

        translateRegex.find(t)?.let { m ->
            val en = m.groupValues[1].trim().removePrefix("the ").removePrefix("a ")
            val lang = when (m.groupValues[2]) { "french" -> "fr"; "spanish" -> "es"; else -> "ar" }
            val w = Content.vocab.firstOrNull { it.en == en }
            val langName = Content.langNames[lang] ?: lang
            return if (w == null) {
                Cmd.Reply("I don't know how to say $en in $langName yet. Try dog, cat, apple or water!")
            } else {
                Cmd.Reply(w.word(lang), lang, "In $langName, $en is")
            }
        }

        when {
            has(t, "joke", "jokes", "funny", "make me laugh") -> return Cmd.Joke
            has(t, "riddle", "riddles", "puzzle") -> return Cmd.Riddle
            has(t, "sing", "song", "songs") -> return Cmd.Sing
            has(t, "dance", "dancing") -> return Cmd.Dance
            has(t, "story", "stories", "read me", "book") -> return Cmd.Story
            has(t, "sleep", "goodnight", "good night", "bedtime", "go to bed", "tired") -> return Cmd.Sleep
            has(t, "how are you", "how do you feel", "are you okay") -> return Cmd.HowAreYou
            has(t, "your name", "who are you") -> return Cmd.Name
            has(t, "fact", "facts", "teach me", "something interesting", "tell me something") -> return Cmd.Fact
            has(t, "help", "what can you do", "commands") -> return Cmd.Help
        }

        val open = when {
            has(t, "math", "maths", "numbers", "add") -> "math"
            has(t, "science", "quiz") -> "science"
            has(t, "language", "languages", "french", "spanish", "arabic") -> "language"
            has(t, "counting", "count") -> "counting"
            has(t, "clock", "time") -> "clock"
            has(t, "spelling", "spelling bee") -> "spelling"
            has(t, "memory", "cards") -> "memory"
            has(t, "echo", "parrot") -> "echo"
            has(t, "shop", "store") -> "shop"
            has(t, "trophies", "trophy", "achievements") -> "trophies"
            else -> null
        }
        if (open != null && has(t, "open", "play", "let's", "lets", "start", "go to", "show", "i want", "want to", "take me")) {
            return Cmd.Open(open)
        }

        sayRegex.find(t)?.let { return Cmd.Say(it.groupValues[1]) }

        if (has(t, "hello", "hi", "hey", "hey mimo", "salam", "bonjour", "hola", "good morning", "wake up", "marhaba")) return Cmd.Wave

        // Classic Talking-Tom behavior: anything else gets repeated back in a funny voice.
        return Cmd.Say(raw.trim())
    }

    val helpText =
        "You can ask me to tell a joke, sing a song, dance, tell a riddle, or read a story. " +
            "Ask me math like seven times eight, ask me to spell banana, or ask how do you say dog in French. " +
            "Say open spelling to play a game, or say goodnight to put me to bed!"
}
