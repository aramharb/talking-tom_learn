package com.aramharb.mimo

/** The story library Mimo can read aloud. Each story is short enough to be read in about a minute. */
object StoryCatalog {

    val categories = listOf(
        "Science" to "🔬",
        "Nature" to "🌿",
        "Space" to "🚀",
        "Kindness" to "🤝",
        "Adventure" to "🏰",
        "World" to "🌍",
        "Math" to "🧮",
        "Bedtime" to "🌙"
    )

    val all: List<Story> = listOf(
        // ---------------- SCIENCE ----------------
        Story("💧", "The Water Cycle",
            "Once upon a time, a little water drop named Dewey lived in the sea. One sunny day, the Sun warmed him up, and Dewey floated up into the sky. This is called evaporation. High up it was cold, and Dewey met many friends. Together they made a fluffy cloud. This is called condensation. When the cloud got heavy, down they all fell as rain. This is called precipitation. Dewey splashed into a river, and the river carried him back to the sea. And the adventure started again.",
            "Science", "Water travels in a circle: evaporation, condensation, precipitation."),
        Story("🌈", "Rosa the Rainbow",
            "After a rainy day, the Sun peeked out from behind a cloud. Its white light shone through the tiny raindrops. Each drop bent the light like a little glass prism, and the light split into seven colors: red, orange, yellow, green, blue, indigo and violet. Rosa the rainbow stretched across the sky. The children cheered. Rosa whispered, I am not magic, I am just sunlight and rain working together.",
            "Science", "White light is made of many colors."),
        Story("⚡", "Zap and the Storm",
            "Zap was a tiny spark of static electricity living inside a storm cloud. Ice and water bumped against each other in the wind, and Zap grew bigger and bigger. Finally he could not hold on any longer, and he jumped to the ground as lightning! The air around him got so hot that it popped. That sound is called thunder. Light travels faster than sound, so we always see lightning first and hear thunder after.",
            "Science", "We see lightning before we hear thunder because light is faster than sound."),
        Story("🧲", "Maggie the Magnet",
            "Maggie the magnet loved to pick up things. She picked up paper clips, nails and keys. But she could not pick up wood, plastic or paper. Why? Maggie only pulls on special metals like iron. She also has two ends called poles. Opposite poles pull together, but the same poles push each other away. Maggie smiled and said, I may be small, but I have an invisible force.",
            "Science", "Magnets attract iron, and opposite poles attract."),
        Story("🍳", "The Three States of Water",
            "Wally the water lived in a glass. When it got very cold in the freezer, Wally turned into hard, cold ice. When Mom heated him in a pot, he jumped up as hot steam. But he was always Wally, always water! Solid, liquid or gas, the same tiny drops were inside him. The only thing that changed was how fast they were dancing. Cold makes them slow, and heat makes them zoom.",
            "Science", "Water can be solid, liquid or gas depending on temperature."),
        Story("🌱", "The Brave Little Seed",
            "A tiny seed fell into the soil and felt scared. It was dark and quiet. But the rain gave the seed a drink, and the warm soil gave it a hug. Slowly, the seed grew a root down and a small green stem up. The stem pushed through the soil and met the Sun. Leaves opened like little hands to catch the light. That is how plants make their own food. The little seed became a big strong tree, and birds built nests in it.",
            "Science", "Plants need soil, water and sunlight to grow."),

        // ---------------- NATURE ----------------
        Story("🐝", "The Busy Bee",
            "Bella the bee woke up early. She flew from flower to flower, drinking sweet nectar. Yellow dust called pollen stuck to her fuzzy legs. When she visited the next flower, some pollen fell off. This helps flowers make seeds and fruits. Without bees, we would have far fewer apples, almonds and strawberries. Bella flew home and danced a special wiggle dance to show her friends where the best flowers were.",
            "Nature", "Bees help plants make fruit by carrying pollen."),
        Story("🐛", "From Caterpillar to Butterfly",
            "Carlos was a very hungry caterpillar. He ate leaves all day long and grew bigger and bigger. One day he felt sleepy and hung from a twig. He made a hard shell called a chrysalis and rested inside. For two weeks nothing seemed to happen, but inside Carlos was changing completely. Then the shell cracked, and out came a beautiful butterfly with wet, folded wings. He waited for them to dry, and then he flew away. This change is called metamorphosis.",
            "Nature", "Butterflies change completely during their life: metamorphosis."),
        Story("🐢", "Tina the Sea Turtle",
            "Tina the sea turtle hatched on a warm sandy beach at night. She and her brothers and sisters scrambled toward the shining sea, following the light of the Moon on the water. Many dangers waited for them, but Tina swam and swam. She lived for many years in the ocean, eating jellyfish and sea grass. When she was grown up, she swam thousands of kilometers back to the very same beach to lay her own eggs.",
            "Nature", "Sea turtles return to the beach where they were born."),
        Story("🌳", "The Wise Old Forest",
            "Deep in the forest lived an old oak tree. Under the ground, her roots were connected to the roots of other trees by tiny threads of fungus. When a young tree was in the shade and hungry, the old oak sent it sugar through the threads. When bugs attacked one tree, it sent a warning message to its neighbors. The scientists call it the wood wide web. The forest was not just many trees, it was one big family.",
            "Nature", "Trees help and talk to each other underground."),
        Story("🦁", "Leo and the Savanna",
            "In the African savanna, the morning Sun painted the grass gold. Leo the lion cub watched the zebras, giraffes and elephants walk to the river. Leo's father taught him that every animal has a job. Grass feeds the zebras, zebras feed the lions, and when lions die, their bodies feed the soil so that the grass can grow again. Leo learned that everything in nature is connected, like links in a chain.",
            "Nature", "Every living thing is part of a food chain."),
        Story("🐧", "Penny the Penguin",
            "It was minus forty degrees in Antarctica, and Penny the penguin was cold. But Penny had a clever plan. She joined hundreds of other penguins and they huddled close together in a big circle. The ones on the outside slowly moved inside where it was warm, and the ones inside took a turn on the cold edge. Everybody took turns, and nobody froze. Penny learned that working together keeps everyone safe.",
            "Nature", "Penguins share warmth by taking turns."),

        // ---------------- SPACE ----------------
        Story("🌙", "Why the Moon Changes Shape",
            "Every night the Moon looks a little different. Sometimes it is a thin smile, and sometimes a big bright circle. But the Moon never really changes. It does not make its own light. It shines because the Sun lights it up. As the Moon travels around the Earth, we see more or less of its bright side. It takes about one month to go from a thin crescent to a full moon and back again.",
            "Space", "The Moon shines by reflecting sunlight."),
        Story("🚀", "Rocket's First Trip",
            "Countdown! Ten, nine, eight... Rocket was ready for his first trip to space. Three, two, one, blast off! He pushed hard against the Earth's gravity, which tries to pull everything down. Up, up he went, through the clouds, past the blue sky, until the sky turned black and full of stars. Inside, the astronauts floated like feathers. In space there is almost no gravity, so even a pencil can float in the air.",
            "Space", "Rockets must escape gravity, and astronauts float in space."),
        Story("☀️", "Sunny the Star",
            "Sunny is a star, and she is our very own. She is a giant ball of burning gas, so big that a million Earths could fit inside her. Her light takes eight minutes to reach us. Sunny gives us light, heat and the energy that makes plants grow. All the planets travel around her: Mercury, Venus, Earth, Mars, Jupiter, Saturn, Uranus and Neptune. They are her family, and she holds them with her gravity.",
            "Space", "The Sun is a star, and the planets orbit around it."),
        Story("👩‍🚀", "Luna the Little Astronaut",
            "Luna dreamed of becoming an astronaut. Every night she looked at the stars through her small telescope. She studied math to count the distance, science to understand the planets, and she exercised to stay strong. Years later, Luna floated outside a spaceship and saw Earth, a small blue marble hanging in the dark. She whispered, we are all living on the same beautiful planet. She decided to always take care of it.",
            "Space", "Hard work and learning can take you to the stars."),
        Story("🪐", "The Ringed Planet",
            "Saturn is the planet with the most famous rings. From far away they look like solid circles, but they are really made of billions of pieces of ice and rock, some as tiny as sand and some as big as houses. They all travel around Saturn in a graceful dance. Saturn is so light for its size that, if you had a giant bathtub, it would float on the water!",
            "Space", "Saturn's rings are made of ice and rock."),

        // ---------------- KINDNESS ----------------
        Story("🤝", "The Kind Little Cat",
            "There was once a little cat who found a lost puppy crying in the rain. The cat could have walked away, but she shared her umbrella instead. Together they walked home, and the puppy found his family. The next day the puppy brought the cat a bone to say thank you. The cat learned that kindness makes two hearts happy at the same time: yours and theirs.",
            "Kindness", "Kindness makes two hearts happy."),
        Story("🍎", "Sharing the Last Apple",
            "Two friends, Sam and Noor, found one big red apple under a tree. Sam said, I'm hungry! Noor said, so am I! They could have argued, but they had a better idea. They cut the apple into two equal pieces and each took one. It tasted sweeter than any apple they had ever eaten alone. Sharing does not make things smaller. It makes friendship bigger.",
            "Kindness", "Sharing makes friendship bigger."),
        Story("🙏", "The Magic Words",
            "Mimo the cat discovered four magic words. Please opens doors. Thank you makes people smile. Sorry fixes broken hearts. And excuse me lets you pass without bumping. He used them for a whole week, and everybody was so nice to him! The baker gave him an extra fish, the bird sang him a song, and his friends invited him to play. The words were not really magic, they just showed respect.",
            "Kindness", "Please, thank you, sorry and excuse me show respect."),
        Story("🌟", "The Honest Little Fox",
            "Felix the fox found a golden coin on the road. He could have kept it, but he saw a sign on a tree: lost coin, please return to the baker. Felix felt a tug in his tummy. He ran to the bakery and gave the coin back. The baker was so happy he gave Felix a warm loaf of bread. But Felix said that the best reward was the happy feeling inside, because honesty feels good.",
            "Kindness", "Being honest feels good, even when nobody is watching."),
        Story("🧸", "Bear Learns to Say Sorry",
            "Billy Bear was angry and broke his friend Rabbit's toy. He hid and felt terrible. His tummy hurt. Mama Bear said, when we make a mistake, the best thing is to say sorry and to help fix it. Billy took a deep breath. He walked to Rabbit and said, I'm sorry I broke your toy. Can I help repair it? Rabbit smiled. Together they glued the toy, and they became even better friends.",
            "Kindness", "Everyone makes mistakes; saying sorry and helping fix them is brave."),

        // ---------------- ADVENTURE ----------------
        Story("🏴‍☠️", "The Treasure Map",
            "Captain Pip the parrot found an old map in a bottle. X marks the spot, it said. To find the treasure, you must go ten steps north, turn right and walk five steps east. Pip counted carefully, one, two, three... He learned that maps use directions: north, south, east and west. At the X he dug in the sand and found a chest. Inside was not gold, but a note: the real treasure is learning to read maps.",
            "Adventure", "Maps use north, south, east and west."),
        Story("🐉", "The Dragon Who Was Afraid of Fire",
            "In a faraway mountain lived Dara the dragon. She had big wings and sharp claws, but she was secretly afraid of her own fire. Every time she sneezed, flames shot out! One day a little knight named Omar told her, everybody is afraid of something. He taught her to breathe slowly: in through the nose, out through the mouth. Dara practiced, and soon she could control her fire and light the village's lanterns every evening.",
            "Adventure", "Slow, deep breaths help us calm down when we feel afraid."),
        Story("🏰", "The Castle of Numbers",
            "Princess Zara was locked in the Castle of Numbers. The door said: to open me, tell me the next number. Two, four, six, eight... what comes next? Zara thought and smiled. Ten! The door clicked open. The next door asked: one, three, five, seven... Nine! Room after room, Zara solved patterns and escaped. She learned that patterns are everywhere, in numbers, in music, and even in the petals of flowers.",
            "Adventure", "Patterns help us predict what comes next."),
        Story("🚂", "The Little Train That Could",
            "A little blue train had to climb a very steep mountain. The big trains said, you are too small! But the little train whispered, I think I can, I think I can. Puff, puff, chug, chug. Slowly he climbed higher and higher. Whenever he felt tired he repeated his words. At last he reached the top and rolled down the other side shouting, I knew I could! Believing in yourself and trying again are the first steps to success.",
            "Adventure", "Believe in yourself and keep trying."),
        Story("🧞", "The Three Wishes of Hassan",
            "Hassan found an old lamp, and a genie floated out. You have three wishes, said the genie. Hassan wished for a mountain of candy, but he got a stomachache. He wished for a huge toy room, but he had nobody to play with. For the last wish he said, I wish all my friends could play with me. Suddenly the room was full of laughing friends. Hassan learned that the best things are not things at all.",
            "Adventure", "Friends and time together matter more than possessions."),

        // ---------------- WORLD ----------------
        Story("🏔️", "Juha and the Donkey",
            "Juha, the funny wise man of the old stories, was walking with his son and his donkey. When he rode the donkey, people said, how lazy, the poor boy is walking! When the boy rode, people said, how rude, the old man is walking! When both rode, people said, poor donkey! When both walked, people said, what foolish people with a donkey they do not ride! Juha laughed and said, my son, you can never please everyone, so do what you know is right.",
            "World", "You cannot please everyone, so do what you believe is right."),
        Story("🐫", "The Caravan in the Desert",
            "A long line of camels walked across the golden desert. They carried spices, cloth and water. The traveler Amira wore a scarf to protect her from the sand. Camels can go for days without a drink because they store fat in their humps, not water! At night the desert gets very cold, and the sky fills with millions of stars. Amira's grandfather taught her to find the way home by following the North Star.",
            "World", "Camels store fat in their humps, and the North Star helps us find direction."),
        Story("🗼", "Mia and the Eiffel Tower",
            "Mia visited Paris, the capital of France. She saw the Eiffel Tower, built from iron more than one hundred years ago. It is taller than an eighty-floor building! On a hot summer day the iron expands, so the tower grows about fifteen centimeters taller. Mia ate a warm croissant and said bonjour to everybody. Bonjour means good day in French. She decided to learn a new word in every country she visited.",
            "World", "Paris is the capital of France, and bonjour means hello."),
        Story("🥭", "Mango Season in India",
            "In summer, Asha's grandmother takes her to the market in India, where mangoes are piled in colorful mountains. The mango is the national fruit of India, and there are more than one thousand kinds! Asha learned that mangoes grow on tall trees in warm countries, and that the trees can live for hundreds of years. She and her grandmother made a sweet drink called lassi and shared it with the neighbors.",
            "World", "Different countries have different foods and traditions."),
        Story("🎶", "The Little Drummer of Africa",
            "Kofi lived in a village in Ghana, and he loved the talking drum. A talking drum can copy the tones of the human voice, so people used to send messages from village to village. Kofi squeezed the ropes to make the drum sound high or low. Boom-di-boom! He drummed, welcome, friends! Far away, another drummer answered. Kofi learned that music is a language that everyone can understand.",
            "World", "Music can carry messages across the world."),

        // ---------------- MATH ----------------
        Story("🍕", "Pizza Fractions",
            "Mimo ordered a big round pizza and cut it into four equal slices. Each slice is one quarter, or one fourth. If he eats one slice, he has eaten one fourth. If he eats two slices, he has eaten two fourths, which is the same as one half! His friend arrived, so they shared: two slices each. Mimo learned that fractions are just ways to show equal parts of a whole, and that sharing equally is fair.",
            "Math", "Fractions describe equal parts of a whole."),
        Story("🔢", "The Number Zero",
            "All the numbers were having a party, one, two, three and four. But the number zero sat alone, because he thought he was worth nothing. Then the number one invited him to stand next to her. Ten! Everyone cheered. Then two stood beside him: twenty! Zero was amazed. He learned that although he has no value alone, he can make other numbers ten times bigger. Everybody matters, even if they feel small.",
            "Math", "Zero is a placeholder that makes numbers bigger in place value."),
        Story("📏", "Measuring the Giraffe",
            "Gigi the giraffe wanted to know how tall she was. The little mouse measured her in acorns, and she was one hundred acorns tall. The bird measured her in feathers, and she was sixty feathers tall. They were confused! Then the owl said, we all must use the same unit, like meters. Gigi was five meters tall. Standard units like meters, kilograms and liters let everybody in the world measure in the same way.",
            "Math", "We need standard units like meters so everyone measures the same way."),
        Story("🕒", "Tick Tock the Clock",
            "Tick Tock the clock had two hands. The short one, the hour hand, moves very slowly. The long one, the minute hand, moves faster. When the long hand points at twelve and the short hand at three, it is three o'clock. When the long hand points at six, it is half past. One day has twenty four hours, and the hour hand goes around twice. Tick Tock said, time is precious, so use it for learning, playing and sleeping well.",
            "Math", "Learn the hour hand and minute hand to read the clock."),

        // ---------------- BEDTIME ----------------
        Story("😴", "Goodnight, Little Cat",
            "The Sun said goodnight and slid behind the hills. Little cat yawned a big yawn. He said goodnight to the birds in the tree. He said goodnight to the fish in the pond. He said goodnight to the stars that were starting to twinkle. He curled into a warm, soft ball and closed his eyes. The wind sang a quiet song. Breathe in, breathe out. Everything is calm, everything is safe. Goodnight.",
            "Bedtime", "A calm routine helps us fall asleep."),
        Story("⭐", "The Star Who Wanted to Sleep",
            "Little Star had been twinkling all night and was very sleepy. But the sky needed her light. The Moon whispered, you can rest by day, when the Sun takes over. At dawn, the sky turned pink, and Little Star slipped behind the blue. Down on Earth, a child looked up and said, where did the star go? Mama answered, she is sleeping now, and she will be back tonight, just like you.",
            "Bedtime", "Everyone needs rest, and sleep helps us grow."),
        Story("🦉", "Olive the Night Owl",
            "While everyone slept, Olive the owl woke up. Owls are nocturnal, which means they are active at night. Her big eyes see well in the dark, and her feathers are so soft that she flies without any sound. She listened to the crickets and watched the fireflies. At sunrise she went home and slept in a hollow tree, while the day animals woke up. Some creatures love the day, and some love the night, and both are wonderful.",
            "Bedtime", "Nocturnal animals are active at night."),
        Story("🌌", "Counting Sheep to the Moon",
            "Can't sleep? Let's count together. One fluffy sheep jumps over the fence. Two fluffy sheep jump over the fence. Three, four, five sheep, jumping slowly, higher and higher, all the way to the Moon. Six, seven, eight sheep, floating in the quiet sky. Nine, ten sheep, yawning softly. Your eyes are getting heavy, your arms are getting heavy, and the whole world is peaceful. Sweet dreams.",
            "Bedtime", "Counting and slow breathing can help us relax.")
    )

    fun inCategory(cat: String?): List<Story> = if (cat == null) all else all.filter { it.category == cat }

    /** A different story each day of the year. */
    fun storyOfTheDay(): Story = all[((System.currentTimeMillis() / 86_400_000L) % all.size).toInt()]
}
