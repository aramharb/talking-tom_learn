package com.aramharb.mimo

import kotlin.random.Random

enum class Subject(val title: String, val emoji: String) {
    MATH("Math Kitchen", "🍎"),
    SCIENCE("Science & World", "🔬"),
    LANGUAGE("Language Lab", "🗣️"),
    COUNTING("Counting Safari", "🦁"),
    CLOCK("Clock Class", "🕒"),
    SPELLING("Spelling Bee", "🔤"),
    MEMORY("Memory Match", "🧠"),
    ECHO("Echo & Speak", "🎤")
}

/** One multiple-choice question. [speak] is read aloud when it appears, [reveal] after answering. */
data class Question(
    val prompt: String,
    val speak: String,
    val options: List<String>,
    val answer: Int,
    val big: String = "",
    val explain: String = "",
    val clock: Pair<Int, Int>? = null,
    val speakLang: String = "en",
    val reveal: String = "",
    val revealLang: String = "en"
)

data class Word(val emoji: String, val en: String, val fr: String, val es: String, val ar: String, val arTr: String) {
    fun word(lang: String) = when (lang) {
        "fr" -> fr
        "es" -> es
        "ar" -> ar
        else -> en
    }

    fun shown(lang: String) = if (lang == "ar") "$ar · $arTr" else word(lang)
}

data class Story(val emoji: String, val title: String, val text: String, val category: String = "", val lesson: String = "")

data class SpellWord(val emoji: String, val word: String)

data class MCard(val pair: Int, val face: String, val isText: Boolean, val speakText: String, val speakLang: String)

object Content {

    val langNames = mapOf("fr" to "French", "es" to "Spanish", "ar" to "Arabic", "en" to "English")
    val langFlags = mapOf("fr" to "🇫🇷", "es" to "🇪🇸", "ar" to "🇸🇦", "en" to "🇬🇧")
    val recogTags = mapOf("fr" to "fr-FR", "es" to "es-ES", "ar" to "ar-SA", "en" to "en-US")

    val praise = listOf(
        "Purr-fect!", "Meow-velous!", "You are so smart!", "Yay! Correct!", "Great job!",
        "Wow, you did it!", "Brilliant!", "High five!", "Super star!", "That's right!"
    )
    val oops = listOf(
        "Oops! Let's learn from it.", "Not quite, but you're trying!", "Almost! Here's why.",
        "Good try! Listen.", "Every mistake helps us learn."
    )

    val facts = listOf(
        "Did you know? Honey never spoils. Archaeologists found edible honey in ancient tombs!",
        "Did you know? Octopuses have three hearts.",
        "Did you know? A day on Venus is longer than a year on Venus!",
        "Did you know? Bananas are berries, but strawberries are not!",
        "Did you know? Your heart beats about one hundred thousand times every day.",
        "Did you know? Cats sleep for about thirteen to sixteen hours a day. I'm very good at it!",
        "Did you know? Lightning is five times hotter than the surface of the Sun.",
        "Did you know? A group of flamingos is called a flamboyance.",
        "Did you know? Water covers about seventy percent of our planet.",
        "Did you know? The Eiffel Tower grows taller in summer because the metal expands in the heat.",
        "Did you know? Sound travels about four times faster in water than in air.",
        "Did you know? Butterflies taste with their feet!",
        "Did you know? The Moon is moving away from Earth about four centimeters every year.",
        "Did you know? Trees talk to each other through underground fungus networks.",
        "Did you know? There are more stars in the universe than grains of sand on Earth.",
        "Did you know? Arabic is written from right to left.",
        "Did you know? A snail can sleep for three years.",
        "Did you know? Your brain uses about twenty percent of your body's energy.",
        "Did you know? Zero is the only number that cannot be written in Roman numerals.",
        "Did you know? Rainbows are really full circles, we just see half from the ground!"
    )

    /** question to answer */
    val riddles = listOf(
        "I have hands but I cannot clap. What am I?" to "A clock",
        "The more you take, the more you leave behind. What am I?" to "Footsteps",
        "I have keys but no locks. I have space but no room. What am I?" to "A keyboard",
        "What has to be broken before you can use it?" to "An egg",
        "What gets wetter the more it dries?" to "A towel",
        "I'm tall when I'm young and short when I'm old. What am I?" to "A candle",
        "What has a face and two hands but no arms or legs?" to "A clock",
        "What can travel around the world while staying in a corner?" to "A stamp",
        "I fall but never get hurt. What am I?" to "Rain",
        "What has many teeth but cannot bite?" to "A comb"
    )

    val stories: List<Story> get() = StoryCatalog.all
    /** setup to punchline */
    val jokes = listOf(
        "Why did the cat sit on the computer?" to "To keep an eye on the mouse!",
        "What do you call a sleeping bull?" to "A bulldozer!",
        "Why was six afraid of seven?" to "Because seven eight nine!",
        "What is a cat's favorite color?" to "Purr-ple!",
        "Why did the student eat his homework?" to "Because the teacher said it was a piece of cake!",
        "What do you call a fish with no eyes?" to "A fsh!",
        "Why can't a bicycle stand up by itself?" to "Because it is two tired!",
        "What kind of tree fits in your hand?" to "A palm tree!",
        "Why is the math book sad?" to "Because it has too many problems!",
        "What do clouds wear under their raincoats?" to "Thunderwear!",
        "What did zero say to eight?" to "Nice belt!",
        "What building has the most stories?" to "The library!"
    )

    /** each song is a list of lines that Mimo sings one after another */
    val songs = listOf(
        "ABC song" to listOf(
            "A, B, C, D, E, F, G.", "H, I, J, K, L, M, N, O, P.", "Q, R, S, T, U and V.",
            "W, X, Y and Z.", "Now I know my A, B, C's. Next time won't you sing with me?"
        ),
        "Counting song" to listOf(
            "One, two, three, four, five.", "Once I caught a fish alive.", "Six, seven, eight, nine, ten.",
            "Then I let it go again!"
        ),
        "Twinkle twinkle" to listOf(
            "Twinkle, twinkle, little star.", "How I wonder what you are.", "Up above the world so high.",
            "Like a diamond in the sky."
        ),
        "Days of the week" to listOf(
            "Sunday, Monday, Tuesday, Wednesday.", "Thursday, Friday, Saturday.", "Seven days, seven days, seven days in a week!"
        )
    )

    // ---------- Vocabulary ----------
    val vocab = listOf(
        Word("🐶", "dog", "chien", "perro", "كلب", "kalb"),
        Word("🐱", "cat", "chat", "gato", "قطة", "qitta"),
        Word("🍎", "apple", "pomme", "manzana", "تفاحة", "tuffaha"),
        Word("💧", "water", "eau", "agua", "ماء", "maa"),
        Word("🏠", "house", "maison", "casa", "بيت", "bayt"),
        Word("📖", "book", "livre", "libro", "كتاب", "kitaab"),
        Word("☀️", "sun", "soleil", "sol", "شمس", "shams"),
        Word("🌙", "moon", "lune", "luna", "قمر", "qamar"),
        Word("🌳", "tree", "arbre", "árbol", "شجرة", "shajara"),
        Word("🚗", "car", "voiture", "coche", "سيارة", "sayyara"),
        Word("🐟", "fish", "poisson", "pez", "سمكة", "samaka"),
        Word("🍞", "bread", "pain", "pan", "خبز", "khubz"),
        Word("🌸", "flower", "fleur", "flor", "زهرة", "zahra"),
        Word("🐦", "bird", "oiseau", "pájaro", "طائر", "ta'ir"),
        Word("⭐", "star", "étoile", "estrella", "نجمة", "najma"),
        Word("🥛", "milk", "lait", "leche", "حليب", "haleeb"),
        Word("🍌", "banana", "banane", "plátano", "موز", "mawz"),
        Word("👁️", "eye", "œil", "ojo", "عين", "ayn"),
        Word("✋", "hand", "main", "mano", "يد", "yad"),
        Word("🎈", "balloon", "ballon", "globo", "بالون", "balloon")
    )

    private val spellWords = listOf(
        SpellWord("🐱", "cat"), SpellWord("🐶", "dog"), SpellWord("☀️", "sun"), SpellWord("🚌", "bus"),
        SpellWord("🎩", "hat"), SpellWord("🐷", "pig"), SpellWord("🐮", "cow"), SpellWord("🐟", "fish"),
        SpellWord("🐦", "bird"), SpellWord("🐸", "frog"), SpellWord("🦆", "duck"), SpellWord("🍰", "cake"),
        SpellWord("🥛", "milk"), SpellWord("⭐", "star"), SpellWord("🌙", "moon"), SpellWord("📖", "book"),
        SpellWord("⚽", "ball"), SpellWord("🍎", "apple"), SpellWord("🐴", "horse"), SpellWord("🐯", "tiger"),
        SpellWord("🦓", "zebra"), SpellWord("🐭", "mouse"), SpellWord("🏠", "house"), SpellWord("✈️", "plane"),
        SpellWord("🕒", "clock"), SpellWord("🤖", "robot"), SpellWord("🐰", "rabbit"), SpellWord("🌸", "flower"),
        SpellWord("🍌", "banana"), SpellWord("🚀", "rocket"), SpellWord("🐒", "monkey"), SpellWord("🍊", "orange"),
        SpellWord("🐢", "turtle"), SpellWord("🐬", "dolphin")
    )

    // ---------- Science bank: level|question|correct|w1|w2|w3|explanation ----------
    private val science: List<List<String>> = """
1|How many legs does a spider have?|8|6|4|10|Spiders are arachnids and have eight legs.
1|Which planet do we live on?|Earth|Mars|Venus|Jupiter|We live on planet Earth!
1|What do plants need to grow?|Sunlight and water|Only candy|Only sand|Plastic|Plants use sunlight, water and air to make their food.
1|What color do you get by mixing blue and yellow?|Green|Purple|Orange|Pink|Blue plus yellow makes green.
1|Which animal says meow?|Cat|Cow|Duck|Horse|Cats say meow. I should know!
1|How many days are in a week?|7|5|6|10|There are seven days in a week.
1|What is frozen water called?|Ice|Steam|Smoke|Cloud|Water turns into ice when it gets very cold.
1|Which body part do we use to see?|Eyes|Ears|Nose|Knees|We see with our eyes.
1|What is the biggest animal in the ocean?|Blue whale|Shark|Goldfish|Crab|The blue whale is the biggest animal ever!
1|What do bees make?|Honey|Milk|Bread|Juice|Bees make honey from flower nectar.
1|What shape is a ball?|Sphere|Cube|Triangle|Square|A ball is shaped like a sphere.
1|Which season is the coldest?|Winter|Summer|Spring|Autumn|Winter is the coldest season.
2|What is the capital of France?|Paris|Rome|Madrid|Berlin|Paris is the capital of France.
2|What is the capital of Lebanon?|Beirut|Cairo|Amman|Damascus|Beirut is the capital of Lebanon.
2|What is the capital of Egypt?|Cairo|Beirut|Tunis|Riyadh|Cairo is the capital of Egypt.
2|Which planet is called the Red Planet?|Mars|Venus|Saturn|Mercury|Mars looks red because of iron dust on its surface.
2|Which gas do humans need to breathe?|Oxygen|Helium|Carbon dioxide|Gold|We need oxygen to live.
2|How many continents are there?|7|5|6|9|Asia, Africa, North America, South America, Antarctica, Europe and Australia.
2|What is the largest ocean?|Pacific Ocean|Atlantic Ocean|Indian Ocean|Arctic Ocean|The Pacific is the biggest ocean on Earth.
2|Animals that eat only plants are called?|Herbivores|Carnivores|Omnivores|Insects|Herbivores eat plants.
2|Which organ pumps blood around the body?|Heart|Lungs|Stomach|Brain|The heart pumps blood to every part of you.
2|What is the Sun?|A star|A planet|A moon|A comet|The Sun is a star, our closest one!
2|How many sides does a hexagon have?|6|5|8|7|Hex means six.
2|What is the hardest natural material?|Diamond|Wood|Gold|Glass|Diamond is the hardest natural material.
2|What force pulls things toward the Earth?|Gravity|Magnetism|Wind|Friction|Gravity keeps our feet on the ground.
2|Which animal is a mammal?|Dolphin|Shark|Frog|Eagle|Dolphins breathe air and feed milk to their babies.
3|What is H2O?|Water|Salt|Air|Sugar|H2O is two hydrogen atoms and one oxygen atom. That makes water!
3|Which planet is famous for its rings?|Saturn|Mars|Earth|Mercury|Saturn's rings are made of ice and rock.
3|How do plants make food from light?|Photosynthesis|Evaporation|Digestion|Erosion|Photosynthesis turns light, water and carbon dioxide into sugar and oxygen.
3|What is the capital of Japan?|Tokyo|Beijing|Seoul|Bangkok|Tokyo is the capital of Japan.
3|Which is the longest river in Africa?|The Nile|The Amazon|The Danube|The Thames|The Nile flows through Egypt and many other countries.
3|About how many bones does an adult human have?|206|106|306|50|Adults have two hundred and six bones.
3|Which gas makes up most of Earth's air?|Nitrogen|Oxygen|Hydrogen|Helium|About seventy eight percent of air is nitrogen.
3|What is the smallest prime number?|2|1|0|3|Two is the smallest prime number, and the only even one!
3|On which layer of the Earth do we live?|Crust|Core|Mantle|Atmosphere|We live on the thin outer layer called the crust.
3|What do we call a baby frog?|Tadpole|Cub|Calf|Kitten|Tadpoles grow legs and become frogs.
3|What is the center of an atom called?|Nucleus|Cell|Orbit|Shell|The nucleus holds protons and neutrons.
3|Which blood cells carry oxygen?|Red blood cells|White blood cells|Platelets|Plasma|Red blood cells carry oxygen around your body.
""".trim().lines().map { it.split("|") }

    private val countThings = listOf(
        "🐟" to "fish", "🍎" to "apples", "⭐" to "stars", "🎈" to "balloons",
        "🐞" to "ladybugs", "🌸" to "flowers", "🦋" to "butterflies", "🍪" to "cookies"
    )

    // ---------- Round builders ----------

    fun round(subject: Subject, d: Int, lang: String, n: Int = 8): List<Question> {
        if (subject == Subject.SCIENCE) {
            val pool = science.filter { it[0].toInt() <= d }.shuffled()
            return pool.take(n).map { science(it) }
        }
        val out = ArrayList<Question>()
        var tries = 0
        while (out.size < n && tries < 100) {
            tries++
            val q = when (subject) {
                Subject.MATH -> math(d)
                Subject.COUNTING -> counting(d)
                Subject.CLOCK -> clock(d)
                Subject.LANGUAGE -> language(d, lang)
                else -> math(d)
            }
            if (out.none { it.prompt == q.prompt && it.big == q.big }) out.add(q)
        }
        return out
    }

    private fun science(p: List<String>): Question {
        val correct = p[2]
        val opts = listOf(p[2], p[3], p[4], p[5]).shuffled()
        return Question(p[1], p[1], opts, opts.indexOf(correct), explain = p[6])
    }

    private fun numberOptions(ans: Int, spread: Int): Pair<List<String>, Int> {
        val set = LinkedHashSet<Int>()
        set.add(ans)
        var guard = 0
        while (set.size < 4 && guard < 200) {
            guard++
            val c = ans + Random.nextInt(-spread, spread + 1)
            if (c >= 0) set.add(c)
        }
        var k = 1
        while (set.size < 4) {
            set.add(ans + k); k++
        }
        val list = set.toList().shuffled()
        return list.map { it.toString() } to list.indexOf(ans)
    }

    fun math(d: Int): Question {
        val r = Random
        if (d <= 2 && r.nextInt(100) < 35) {
            val a = r.nextInt(3, 10 + 6 * (d - 1))
            val b = r.nextInt(1, a)
            return if (r.nextBoolean()) {
                val (o, i) = numberOptions(a + b, 3)
                Question(
                    "Mimo has $a 🐟 and catches $b more. How many fish now?", "Mimo has $a fish and catches $b more. How many fish now?",
                    o, i, big = "🐟 $a + 🐟 $b", explain = "$a plus $b equals ${a + b}."
                )
            } else {
                val (o, i) = numberOptions(a - b, 3)
                Question(
                    "Mimo has $a 🍪 and eats $b. How many cookies are left?", "Mimo has $a cookies and eats $b. How many cookies are left?",
                    o, i, big = "🍪 $a − 🍪 $b", explain = "$a minus $b equals ${a - b}."
                )
            }
        }
        val text: String
        val ans: Int
        when (d) {
            1 -> if (r.nextBoolean()) {
                val a = r.nextInt(1, 10); val b = r.nextInt(1, 10); text = "$a + $b"; ans = a + b
            } else {
                val a = r.nextInt(5, 17); val b = r.nextInt(1, a); text = "$a − $b"; ans = a - b
            }
            2 -> when (r.nextInt(3)) {
                0 -> { val a = r.nextInt(10, 61); val b = r.nextInt(10, 41); text = "$a + $b"; ans = a + b }
                1 -> { val a = r.nextInt(30, 100); val b = r.nextInt(5, a - 4); text = "$a − $b"; ans = a - b }
                else -> { val a = r.nextInt(2, 7); val b = r.nextInt(2, 11); text = "$a × $b"; ans = a * b }
            }
            else -> when (r.nextInt(4)) {
                0 -> { val a = r.nextInt(3, 13); val b = r.nextInt(3, 13); text = "$a × $b"; ans = a * b }
                1 -> { val b = r.nextInt(2, 13); val q = r.nextInt(2, 13); text = "${b * q} ÷ $b"; ans = q }
                2 -> { val a = r.nextInt(100, 500); val b = r.nextInt(50, 400); text = "$a + $b"; ans = a + b }
                else -> { val a = r.nextInt(200, 900); val b = r.nextInt(20, 190); text = "$a − $b"; ans = a - b }
            }
        }
        val spoken = "What is " + text.replace("+", " plus ").replace("−", " minus ")
            .replace("×", " times ").replace("÷", " divided by ") + "?"
        val spread = when (d) { 1 -> 3; 2 -> 8; else -> 15 }
        val (o, i) = numberOptions(ans, spread)
        return Question("What is $text ?", spoken, o, i, big = "", explain = "$text equals $ans.")
    }

    fun counting(d: Int): Question {
        val max = when (d) { 1 -> 6; 2 -> 12; else -> 20 }
        val n = Random.nextInt(1, max + 1)
        val (e, name) = countThings.random()
        val (o, i) = numberOptions(n, 2)
        return Question(
            "How many $name can you count?", "How many $name can you count?", o, i,
            big = List(n) { e }.joinToString(" "), explain = "There are $n $name!"
        )
    }

    fun clock(d: Int): Question {
        val h = Random.nextInt(1, 13)
        val m = when (d) {
            1 -> listOf(0, 30).random()
            2 -> listOf(0, 15, 30, 45).random()
            else -> Random.nextInt(0, 12) * 5
        }
        fun fmt(hh: Int, mm: Int) = "$hh:${mm.toString().padStart(2, '0')}"
        val ans = fmt(h, m)
        val set = LinkedHashSet<String>()
        set.add(ans)
        var guard = 0
        while (set.size < 4 && guard < 100) {
            guard++
            val hh = if (Random.nextBoolean()) h else Random.nextInt(1, 13)
            val mm = when (d) {
                1 -> listOf(0, 30).random()
                2 -> listOf(0, 15, 30, 45).random()
                else -> Random.nextInt(0, 12) * 5
            }
            set.add(fmt(hh, mm))
        }
        var extra = 1
        while (set.size < 4) { set.add(fmt((h + extra - 1) % 12 + 1, 0)); extra++ }
        val opts = set.toList().shuffled()
        val words = if (m == 0) "$h o'clock" else if (m == 30) "half past $h" else if (m == 15) "quarter past $h" else if (m == 45) "quarter to ${h % 12 + 1}" else "$h $m"
        return Question(
            "What time does the clock show?", "What time does the clock show?", opts, opts.indexOf(ans),
            explain = "The short hand points to $h and the long hand shows $m minutes. It is $words.", clock = h to m
        )
    }

    fun language(d: Int, lang: String): Question {
        val w = vocab.random()
        val name = langNames[lang] ?: "French"
        val type = if (d == 1) Random.nextInt(2) else Random.nextInt(3)
        val others = vocab.filter { it != w }.shuffled().take(3)
        return when (type) {
            0 -> {
                val opts = (others.map { it.shown(lang) } + w.shown(lang)).shuffled()
                Question(
                    "How do you say \"${w.en}\" in $name?", "How do you say ${w.en} in $name?", opts, opts.indexOf(w.shown(lang)),
                    big = w.emoji, explain = "In $name, ${w.en} is ${w.shown(lang)}.", reveal = w.word(lang), revealLang = lang
                )
            }
            1 -> {
                val opts = (others.map { it.emoji } + w.emoji).shuffled()
                Question(
                    "Listen and pick the picture! ${langFlags[lang]}", w.word(lang), opts, opts.indexOf(w.emoji),
                    explain = "${w.word(lang)} means ${w.en} in $name.", speakLang = lang
                )
            }
            else -> {
                val opts = (others.map { it.en } + w.en).shuffled()
                Question(
                    "What does \"${w.shown(lang)}\" mean?", w.word(lang), opts, opts.indexOf(w.en),
                    big = langFlags[lang] ?: "", explain = "${w.word(lang)} means ${w.en}.", speakLang = lang
                )
            }
        }
    }

    // ---------- Spelling ----------
    fun spellingRound(d: Int, n: Int): List<SpellWord> {
        val pool = spellWords.filter {
            when (d) { 1 -> it.word.length <= 4; 2 -> it.word.length in 4..5; else -> it.word.length >= 5 }
        }.shuffled()
        return pool.take(n)
    }

    fun tiles(word: String, d: Int): List<Char> {
        val list = word.toMutableList()
        if (d >= 3) {
            val abc = ('a'..'z').filter { it !in word }.shuffled().take(2)
            list.addAll(abc)
        }
        var out = list.shuffled()
        var guard = 0
        while (out.joinToString("") == word && guard < 10) { out = list.shuffled(); guard++ }
        return out
    }

    // ---------- Memory ----------
    fun memoryCards(d: Int, lang: String): List<MCard> {
        val pairs = when (d) { 1 -> 6; 2 -> 8; else -> 10 }
        val words = vocab.shuffled().take(pairs)
        val cards = ArrayList<MCard>()
        words.forEachIndexed { i, w ->
            cards.add(MCard(i, w.emoji, false, w.en, "en"))
            cards.add(MCard(i, w.word(lang), true, w.word(lang), lang))
        }
        return cards.shuffled()
    }

    // ---------- Speech challenge ----------
    fun phrases(lang: String, d: Int): List<String> = when (lang) {
        "fr" -> listOf("Bonjour", "Merci beaucoup", "Je m'appelle Mimo", "Comment ça va", "Bonne nuit", "J'aime apprendre")
        "es" -> listOf("Hola", "Gracias", "Buenos días", "Me gusta aprender", "Buenas noches", "Mucho gusto")
        "ar" -> listOf("مرحبا", "شكرا", "صباح الخير", "كيف حالك", "مع السلامة", "أنا أحب التعلم")
        else -> when (d) {
            1 -> listOf("apple", "banana", "elephant", "butterfly", "rainbow", "computer")
            2 -> listOf(
                "Good morning my friend", "I love learning new things", "The cat sits on the mat",
                "Where is my red ball", "Reading makes me happy"
            )
            else -> listOf(
                "She sells seashells by the seashore", "Red lorry yellow lorry",
                "How much wood would a woodchuck chuck", "Peter Piper picked a peck of pickled peppers"
            )
        }
    }

    fun similarity(a: String, b: String): Float {
        fun norm(s: String) = s.lowercase().filter { it.isLetterOrDigit() || it == ' ' }.trim()
        val x = norm(a); val y = norm(b)
        if (x.isEmpty() && y.isEmpty()) return 1f
        if (x.isEmpty() || y.isEmpty()) return 0f
        val dp = Array(x.length + 1) { IntArray(y.length + 1) }
        for (i in 0..x.length) dp[i][0] = i
        for (j in 0..y.length) dp[0][j] = j
        for (i in 1..x.length) for (j in 1..y.length) {
            val cost = if (x[i - 1] == y[j - 1]) 0 else 1
            dp[i][j] = minOf(dp[i - 1][j] + 1, dp[i][j - 1] + 1, dp[i - 1][j - 1] + cost)
        }
        return 1f - dp[x.length][y.length].toFloat() / maxOf(x.length, y.length)
    }
}
