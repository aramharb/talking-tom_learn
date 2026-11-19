// Question banks for the character topics. Every row is
//   [question, right answer, wrong 1, wrong 2, wrong 3, explanation, (optional) big picture]
// The options are shuffled when a round is made, so the right answer is not always first.

// ------------------------------------------------------------------ Finn: science
const kAnimals = <List<String>>[
  ['Which animal is the biggest on Earth?', 'Blue whale', 'Elephant', 'Giraffe', 'Shark', 'The blue whale is the biggest animal that has ever lived.', '🐋'],
  ['How many legs does a spider have?', '8', '6', '10', '4', 'Spiders have eight legs. Insects have six.', '🕷️'],
  ['What do we call a baby cat?', 'Kitten', 'Puppy', 'Cub', 'Calf', 'A baby cat is a kitten.', '🐱'],
  ['Which bird cannot fly?', 'Penguin', 'Eagle', 'Parrot', 'Owl', 'Penguins swim with their flippers instead of flying.', '🐧'],
  ['What does a caterpillar turn into?', 'A butterfly', 'A beetle', 'A bee', 'A frog', 'A caterpillar wraps itself up and becomes a butterfly.', '🐛'],
  ['Which animal has the longest neck?', 'Giraffe', 'Lion', 'Zebra', 'Bear', 'A giraffe\'s neck can be two meters long.', '🦒'],
  ['What do bees make?', 'Honey', 'Milk', 'Silk', 'Sugar', 'Bees turn nectar from flowers into honey.', '🐝'],
  ['Which of these is a mammal?', 'Dolphin', 'Shark', 'Trout', 'Octopus', 'Dolphins breathe air and feed their babies milk.', '🐬'],
  ['Which animal sleeps hanging upside down?', 'Bat', 'Owl', 'Cat', 'Dog', 'Bats hang upside down by their feet to rest.', '🦇'],
  ['A group of fish is called a...', 'School', 'Herd', 'Pack', 'Flock', 'Fish swim together in a school.', '🐟'],
  ['Which animal can change color to hide?', 'Chameleon', 'Elephant', 'Pig', 'Cow', 'Chameleons change color to hide and to show how they feel.', '🦎'],
  ['What do pandas eat most?', 'Bamboo', 'Fish', 'Meat', 'Apples', 'A panda eats bamboo for most of the day.', '🐼'],
  ['Which animal is the fastest on land?', 'Cheetah', 'Horse', 'Lion', 'Dog', 'A cheetah can run faster than a car in a town.', '🐆'],
  ['What are baby frogs called?', 'Tadpoles', 'Calves', 'Chicks', 'Pups', 'Tadpoles grow legs and become frogs.', '🐸'],
  ['Which animal lays eggs?', 'Chicken', 'Dog', 'Horse', 'Cow', 'Birds like chickens lay eggs.', '🐔'],
  ['Where does a polar bear live?', 'The Arctic', 'The desert', 'The jungle', 'The farm', 'Polar bears live in the cold Arctic.', '🐻‍❄️'],
];

const kPlants = <List<String>>[
  ['What do plants need to grow?', 'Sunlight and water', 'Only sand', 'Only candy', 'Plastic', 'Plants need light, water and air to grow.', '🌱'],
  ['Which part of a plant drinks water from the soil?', 'Roots', 'Petals', 'Leaves', 'Fruit', 'Roots soak up water and hold the plant in place.', '🌿'],
  ['Which gas do plants take in from the air?', 'Carbon dioxide', 'Oxygen', 'Helium', 'Smoke', 'Plants breathe in carbon dioxide to make food.', '🍃'],
  ['What do plants give out that we breathe?', 'Oxygen', 'Smoke', 'Dust', 'Steam', 'Plants make the oxygen that we breathe.', '🌳'],
  ['Which part of a plant holds it up?', 'Stem', 'Petal', 'Seed', 'Fruit', 'The stem carries water up and holds the leaves in the light.', '🌻'],
  ['What is the green stuff in leaves called?', 'Chlorophyll', 'Pollen', 'Nectar', 'Petal', 'Chlorophyll catches sunlight so the plant can make food.', '🍀'],
  ['What do bees collect from flowers?', 'Nectar', 'Soil', 'Bark', 'Seeds', 'Bees drink sweet nectar and carry pollen.', '🌼'],
  ['How can you tell how old a tree is?', 'Count its rings', 'Count its leaves', 'Measure its roots', 'Smell it', 'Every year a tree grows one new ring.', '🪵'],
  ['Which of these is a root vegetable?', 'Carrot', 'Tomato', 'Apple', 'Peach', 'We eat the root of a carrot.', '🥕'],
  ['Where does a cactus live?', 'In the desert', 'In the ocean', 'On ice', 'In a pond', 'A cactus stores water and lives in dry deserts.', '🌵'],
  ['What is it called when plants make food from sunlight?', 'Photosynthesis', 'Digestion', 'Evaporation', 'Freezing', 'Photosynthesis means making food with light.', '☀️'],
  ['What grows into a new plant?', 'A seed', 'A stone', 'A feather', 'A shell', 'A seed holds a tiny new plant inside.', '🌰'],
];

const kChemistry = <List<String>>[
  ['What is H2O?', 'Water', 'Salt', 'Air', 'Sugar', 'H2O is two hydrogen atoms and one oxygen atom: water!', '💧'],
  ['What do we call ice, water and steam?', 'States of water', 'Colors', 'Metals', 'Planets', 'Water can be a solid, a liquid or a gas.', '🧊'],
  ['What happens to water at 100 degrees?', 'It boils', 'It freezes', 'It turns to sand', 'It disappears forever', 'At 100 degrees water boils and becomes steam.', '♨️'],
  ['Which gas do we need to breathe?', 'Oxygen', 'Helium', 'Smoke', 'Steam', 'We breathe in oxygen from the air.', '🫁'],
  ['What happens when you mix baking soda and vinegar?', 'It fizzes with bubbles', 'It turns to ice', 'It makes a rainbow', 'Nothing at all', 'They make carbon dioxide gas, so it fizzes!', '🧪'],
  ['Which of these is a metal?', 'Iron', 'Wood', 'Glass', 'Plastic', 'Iron is a strong metal.', '🔩'],
  ['What does a magnet pull?', 'Iron', 'Paper', 'Wood', 'Glass', 'Magnets attract iron and steel.', '🧲'],
  ['Lemon juice is...', 'An acid', 'A metal', 'A gas', 'A rock', 'Lemon juice is a sour acid.', '🍋'],
  ['What is the lightest gas?', 'Hydrogen', 'Oxygen', 'Carbon dioxide', 'Chlorine', 'Hydrogen is the lightest gas of all.', '🎈'],
  ['What is the chemical symbol of gold?', 'Au', 'Go', 'Gd', 'Ag', 'Gold is Au, from the Latin word aurum.', '🥇'],
  ['What happens to iron left out in the rain?', 'It rusts', 'It floats', 'It turns to gold', 'It melts', 'Iron mixes with water and air and turns into rust.', '🌧️'],
  ['What do we call a solid turning into a liquid?', 'Melting', 'Freezing', 'Boiling', 'Growing', 'Ice melts into water when it gets warm.', '🫠'],
  ['Which gas makes a balloon float?', 'Helium', 'Oxygen', 'Carbon dioxide', 'Steam', 'Helium is lighter than air.', '🎈'],
  ['What are the tiny building blocks of everything?', 'Atoms', 'Marbles', 'Crumbs', 'Drops', 'Everything is made of tiny atoms.', '⚛️'],
];

const kSpace = <List<String>>[
  ['Which planet is closest to the Sun?', 'Mercury', 'Venus', 'Earth', 'Mars', 'Mercury is the closest planet to the Sun.', '☀️'],
  ['Which is the biggest planet?', 'Jupiter', 'Saturn', 'Earth', 'Mars', 'Jupiter is bigger than all the other planets put together.', '🪐'],
  ['Which planet is famous for its rings?', 'Saturn', 'Mars', 'Venus', 'Mercury', 'Saturn has beautiful rings of ice and rock.', '🪐'],
  ['Which planet is called the red planet?', 'Mars', 'Jupiter', 'Venus', 'Neptune', 'Mars looks red because of rusty dust.', '🔴'],
  ['What makes day and night?', 'The Earth spinning', 'The Sun moving', 'The Moon hiding', 'Clouds', 'The Earth turns round once a day.', '🌍'],
  ['How long does the Earth take to go round the Sun?', 'One year', 'One day', 'One month', 'One week', 'One trip round the Sun is one year.', '🌞'],
  ['The Sun is a...', 'Star', 'Planet', 'Moon', 'Comet', 'The Sun is a star, our closest one.', '⭐'],
  ['What is rain made of?', 'Water drops from clouds', 'Melted sand', 'Milk', 'Smoke', 'Clouds hold tiny water drops that fall as rain.', '🌧️'],
  ['What is melted rock from a volcano called?', 'Lava', 'Sand', 'Ice', 'Mud', 'Lava is hot melted rock.', '🌋'],
  ['How many colors are in a rainbow?', '7', '5', '9', '3', 'A rainbow has seven colors.', '🌈'],
  ['Which is the largest ocean?', 'Pacific Ocean', 'Atlantic Ocean', 'Indian Ocean', 'Arctic Ocean', 'The Pacific is the biggest ocean.', '🌊'],
  ['What force keeps us on the ground?', 'Gravity', 'Magnetism', 'Wind', 'Friction', 'Gravity pulls everything toward the Earth.', '🍎'],
  ['What goes round the Earth?', 'The Moon', 'The Sun', 'Mars', 'Saturn', 'The Moon travels round the Earth.', '🌙'],
  ['What is a very strong spinning storm over the sea?', 'Hurricane', 'Rainbow', 'Snowflake', 'Breeze', 'A hurricane is a huge spinning storm.', '🌀'],
];

const kBody = <List<String>>[
  ['How many senses do we have?', '5', '3', '7', '10', 'Sight, hearing, smell, taste and touch.', '👀'],
  ['Which organ pumps blood round the body?', 'Heart', 'Lungs', 'Brain', 'Stomach', 'The heart pumps blood all day and night.', '❤️'],
  ['Which organ do we think with?', 'Brain', 'Heart', 'Stomach', 'Elbow', 'The brain is the boss of the body.', '🧠'],
  ['What do we breathe with?', 'Lungs', 'Kidneys', 'Liver', 'Ears', 'Our lungs take in oxygen.', '🫁'],
  ['How many teeth does a grown-up usually have?', '32', '20', '24', '40', 'A grown-up has 32 teeth. Children have 20 baby teeth.', '🦷'],
  ['What protects the brain?', 'The skull', 'The ribs', 'The knee', 'The skin', 'The skull is a hard helmet of bone.', '💀'],
  ['Which sense do we use the nose for?', 'Smell', 'Hearing', 'Taste', 'Sight', 'The nose smells.', '👃'],
  ['About how many bones does a grown-up have?', '206', '106', '306', '56', 'A grown-up has 206 bones.', '🦴'],
  ['Which drink helps make bones strong?', 'Milk', 'Soda', 'Juice with sugar', 'Tea', 'Milk has calcium for strong bones.', '🥛'],
  ['Which part of the eye lets light in?', 'Pupil', 'Eyelash', 'Eyebrow', 'Eyelid', 'The pupil is the black circle in the middle.', '👁️'],
  ['Where does food go after we swallow it?', 'Stomach', 'Lungs', 'Brain', 'Ears', 'The stomach breaks food down.', '🍽️'],
  ['What helps us hear?', 'Ears', 'Nose', 'Knees', 'Elbows', 'Sound travels into our ears.', '👂'],
  ['How much sleep does a child need?', 'About 10 hours', 'Two hours', 'Four hours', '15 hours', 'Children grow best with 9 to 11 hours of sleep.', '😴'],
];

// ------------------------------------------------------------------ Tilly: culture
const kLandmarks = <List<String>>[
  ['In which country is the Eiffel Tower?', 'France', 'Italy', 'Egypt', 'Japan', 'The Eiffel Tower stands in Paris, France.', '🗼'],
  ['In which country are the great pyramids?', 'Egypt', 'Mexico', 'Spain', 'Canada', 'The pyramids of Giza are in Egypt.', '🔺'],
  ['Where is the Statue of Liberty?', 'New York, USA', 'London', 'Paris', 'Sydney', 'The Statue of Liberty stands in New York.', '🗽'],
  ['Which city has Big Ben?', 'London', 'Rome', 'Madrid', 'Tokyo', 'Big Ben is the clock tower in London.', '🕰️'],
  ['Where is the Colosseum?', 'Rome, Italy', 'Athens', 'Cairo', 'Berlin', 'The Colosseum is an ancient arena in Rome.', '🏛️'],
  ['Which country is the Taj Mahal in?', 'India', 'Brazil', 'Morocco', 'Australia', 'The Taj Mahal is a white palace in India.', '🕌'],
  ['The Great Wall is in...', 'China', 'Peru', 'Spain', 'Kenya', 'The Great Wall of China is thousands of kilometers long.', '🧱'],
  ['Which country has Mount Fuji?', 'Japan', 'Norway', 'Egypt', 'Turkey', 'Mount Fuji is a famous volcano in Japan.', '🗻'],
  ['The Sydney Opera House is in...', 'Australia', 'Canada', 'Chile', 'India', 'It is in Sydney, Australia.', '🎭'],
  ['Where is the city of Petra, carved in rock?', 'Jordan', 'Norway', 'Peru', 'Iceland', 'Petra is a rose-red city in Jordan.', '🪨'],
  ['Which country is Machu Picchu in?', 'Peru', 'Spain', 'Japan', 'Kenya', 'Machu Picchu is an old mountain city in Peru.', '⛰️'],
  ['Where is the Leaning Tower?', 'Pisa, Italy', 'Paris', 'Madrid', 'Cairo', 'The tower of Pisa leans to one side.', '🗼'],
];

const kTraditions = <List<String>>[
  ['Which country is famous for sushi?', 'Japan', 'Mexico', 'Spain', 'Peru', 'Sushi comes from Japan.', '🍣'],
  ['Which country is pizza from?', 'Italy', 'Japan', 'Egypt', 'Canada', 'Pizza comes from Naples, Italy.', '🍕'],
  ['Tacos come from...', 'Mexico', 'Norway', 'India', 'China', 'Tacos are a Mexican food.', '🌮'],
  ['Where do croissants and baguettes come from?', 'France', 'Brazil', 'Chile', 'Iran', 'France is famous for its bakeries.', '🥐'],
  ['Which festival is the festival of lights?', 'Diwali', 'Halloween', 'Easter', 'Carnival', 'Diwali is celebrated with lamps in India.', '🪔'],
  ['Which festival comes after the month of Ramadan?', 'Eid al-Fitr', 'Diwali', 'Halloween', 'Christmas', 'Eid al-Fitr is the joyful end of Ramadan.', '🌙'],
  ['The big carnival with samba is in...', 'Brazil', 'Norway', 'Canada', 'Iceland', 'Rio de Janeiro hosts a huge carnival.', '💃'],
  ['What traditional clothes do people wear in Japan?', 'Kimono', 'Sombrero', 'Kilt', 'Poncho', 'A kimono is a long Japanese robe.', '👘'],
  ['Flamenco dancing comes from...', 'Spain', 'Japan', 'Egypt', 'Canada', 'Flamenco is Spanish music and dance.', '💃'],
  ['Which country is famous for tulips and windmills?', 'The Netherlands', 'Morocco', 'Peru', 'India', 'The Netherlands has fields of tulips.', '🌷'],
  ['Couscous is a traditional dish of...', 'North Africa', 'Antarctica', 'Iceland', 'Japan', 'Couscous is eaten across North Africa.', '🍲'],
  ['Which country do pandas live in the wild?', 'China', 'Egypt', 'Spain', 'Chile', 'Giant pandas live in the mountains of China.', '🐼'],
];

const kContinents = <List<String>>[
  ['Which is the biggest continent?', 'Asia', 'Europe', 'Africa', 'Australia', 'Asia is the largest continent.', '🌏'],
  ['Egypt is on which continent?', 'Africa', 'Asia', 'Europe', 'South America', 'Egypt is in northern Africa.', '🌍'],
  ['Brazil is on which continent?', 'South America', 'Africa', 'Asia', 'Europe', 'Brazil is the biggest country in South America.', '🌎'],
  ['Which continent is covered in ice?', 'Antarctica', 'Asia', 'Africa', 'Europe', 'Antarctica is the frozen south.', '🧊'],
  ['How many continents are there?', '7', '5', '9', '4', 'There are seven continents.', '🗺️'],
  ['Which is the longest river in the world?', 'The Nile', 'The Seine', 'The Thames', 'The Danube', 'The Nile in Africa is about 6,650 km long.', '🏞️'],
  ['Which is the largest desert (hot)?', 'The Sahara', 'The Gobi', 'The Alps', 'The Amazon', 'The Sahara is in Africa.', '🏜️'],
  ['Which is the tallest mountain?', 'Mount Everest', 'Mount Fuji', 'Mont Blanc', 'Kilimanjaro', 'Mount Everest is about 8,849 meters tall.', '🏔️'],
];

// ------------------------------------------------------------------ Coco: words
const kSentences = <List<String>>[
  ['A ___ barks.', 'dog', 'cat', 'fish', 'bird', 'A dog barks.', '🐕'],
  ['Fish live in the ___.', 'water', 'sky', 'tree', 'sand', 'Fish live in water.', '🐟'],
  ['We wear ___ on our feet.', 'shoes', 'hats', 'gloves', 'scarves', 'Shoes go on our feet.', '👟'],
  ['Birds can ___.', 'fly', 'bark', 'swim like fish', 'drive', 'Birds can fly.', '🐦'],
  ['The sky is ___ on a sunny day.', 'blue', 'green', 'pink', 'black', 'On a sunny day the sky is blue.', '☀️'],
  ['Cows give us ___.', 'milk', 'honey', 'silk', 'juice', 'Cows give us milk.', '🐄'],
  ['We use a ___ to write.', 'pencil', 'spoon', 'brush for teeth', 'shoe', 'We write with a pencil.', '✏️'],
  ['Winter is very ___.', 'cold', 'hot', 'sandy', 'loud', 'Winter is cold.', '❄️'],
  ['We brush our ___ every day.', 'teeth', 'knees', 'elbows', 'toes', 'Brush your teeth morning and night.', '🪥'],
  ['Bees make ___.', 'honey', 'bread', 'ice', 'paper', 'Bees make honey.', '🐝'],
  ['A circle is ___.', 'round', 'square', 'flat like a line', 'pointy', 'A circle is round.', '⭕'],
  ['At night we see the ___ in the sky.', 'moon', 'rainbow', 'sun', 'rain', 'The moon shines at night.', '🌙'],
];

// ------------------------------------------------------------------ Inky: art
const kColorLab = <List<String>>[
  ['What color do you get from red and yellow?', 'Orange', 'Green', 'Purple', 'Brown', 'Red and yellow make orange.', '🟠'],
  ['What color do you get from blue and yellow?', 'Green', 'Orange', 'Pink', 'Gray', 'Blue and yellow make green.', '🟢'],
  ['What color do you get from red and blue?', 'Purple', 'Green', 'Orange', 'Yellow', 'Red and blue make purple.', '🟣'],
  ['What color do you get from red and white?', 'Pink', 'Brown', 'Blue', 'Green', 'Adding white makes a color lighter.', '🩷'],
  ['What do black and white make?', 'Gray', 'Brown', 'Purple', 'Pink', 'Black and white make gray.', '⚪'],
  ['Which of these is NOT a primary color?', 'Green', 'Red', 'Blue', 'Yellow', 'The primary colors are red, yellow and blue.', '🎨'],
  ['Which color is a warm color?', 'Red', 'Blue', 'Green', 'Purple', 'Red, orange and yellow feel warm.', '🔥'],
  ['Which color is a cool color?', 'Blue', 'Red', 'Orange', 'Yellow', 'Blue, green and purple feel cool.', '❄️'],
  ['What happens if you mix all your paints together?', 'A muddy brown', 'A rainbow', 'Pure white', 'Glitter', 'Mixing every color gives a dull brown.', '🟤'],
  ['Which color is the first in the rainbow?', 'Red', 'Violet', 'Green', 'Yellow', 'A rainbow starts with red and ends with violet.', '🌈'],
  ['How do you make blue lighter?', 'Add white', 'Add black', 'Add red', 'Add water to a pencil', 'White makes colors lighter.', '💙'],
  ['Which two colors make green?', 'Blue and yellow', 'Red and blue', 'Red and yellow', 'Black and white', 'Blue and yellow mix to make green.', '🟩'],
];

const kArt = <List<String>>[
  ['Who painted the Mona Lisa?', 'Leonardo da Vinci', 'Picasso', 'Van Gogh', 'Monet', 'Leonardo da Vinci painted the Mona Lisa.', '🖼️'],
  ['Who painted The Starry Night?', 'Vincent van Gogh', 'Leonardo da Vinci', 'Picasso', 'Dali', 'Van Gogh painted swirling stars.', '🌌'],
  ['What do we call a picture of a person?', 'A portrait', 'A landscape', 'A cartoon', 'A map', 'A portrait shows a person.', '🧑‍🎨'],
  ['What do we call a picture of the countryside?', 'A landscape', 'A portrait', 'A sculpture', 'A plan', 'A landscape shows nature.', '🏞️'],
  ['What do artists mix their paints on?', 'A palette', 'A ladder', 'A pillow', 'A plate of soup', 'A palette holds and mixes paint.', '🎨'],
  ['What do sculptors make?', 'Statues', 'Maps', 'Songs', 'Poems', 'Sculptors carve or shape statues.', '🗿'],
  ['The Japanese art of folding paper is called...', 'Origami', 'Pottery', 'Weaving', 'Karaoke', 'Origami turns paper into animals and flowers.', '🕊️'],
  ['What is a pot made from clay called?', 'Pottery', 'Origami', 'A poster', 'A puppet', 'Pottery is made from clay.', '🏺'],
  ['Which tool do you use to paint?', 'A brush', 'A hammer', 'A fork', 'A spade', 'A brush spreads the paint.', '🖌️'],
  ['What kind of drawing makes people laugh?', 'A cartoon', 'A map', 'A sum', 'A blueprint', 'Cartoons are funny drawings.', '😆'],
  ['What do we call art made of lots of tiny colored pieces?', 'A mosaic', 'A poem', 'A shadow', 'A recipe', 'A mosaic is made from small tiles.', '🧩'],
  ['What is a picture of fruit and flowers in a bowl called?', 'Still life', 'Portrait', 'Landscape', 'Cartoon', 'A still life shows objects that stand still.', '🍎'],
];

const kSymmetry = <List<String>>[
  ['How many lines of symmetry does a square have?', '4', '1', '2', '8', 'A square folds evenly 4 ways.', '⬜'],
  ['How many lines of symmetry does a rectangle have?', '2', '4', '1', '0', 'A rectangle folds in half 2 ways.', '▭'],
  ['Which letter looks the same in a mirror?', 'H', 'F', 'G', 'J', 'H is the same on both sides.', '🪞'],
  ['Which word reads the same backwards?', 'MOM', 'DOG', 'CAT', 'SUN', 'MOM is the same forwards and backwards.', '🔁'],
  ['A butterfly\'s wings are...', 'Mirror images', 'Totally different', 'Always blue', 'Square', 'Both wings match, like a mirror.', '🦋'],
  ['In a mirror, your right hand looks like your...', 'Left hand', 'Right hand', 'Foot', 'Head', 'A mirror swaps left and right.', '🤚'],
  ['How many lines of symmetry does a circle have?', 'Lots and lots', 'None', '1', '2', 'You can fold a circle through the middle in any direction.', '⭕'],
  ['Which shape has 1 line of symmetry?', 'A heart', 'A square', 'A circle', 'A star with 5 points', 'A heart folds in half down the middle.', '❤️'],
  ['Which letter has NO line of symmetry?', 'F', 'A', 'H', 'O', 'F looks different on both sides.', '🔤'],
  ['What is a mirror image of the letter b?', 'd', 'p', 'q', 'a', 'A mirror turns b into d.', '🪞'],
  ['Which number looks the same turned upside down?', '8', '2', '5', '7', 'The number 8 looks the same upside down.', '8️⃣'],
  ['An equilateral triangle has how many lines of symmetry?', '3', '1', '2', '6', 'It folds evenly in 3 directions.', '🔺'],
];

// ------------------------------------------------------------------ Pip: grammar
const kGrammar = <List<String>>[
  ['One cat, two ___.', 'cats', 'cat', 'cates', 'catts', 'Add an s to make more than one.', '🐱'],
  ['He ___ a boy.', 'is', 'are', 'am', 'be', 'Use "is" with he, she and it.', '👦'],
  ['I ___ happy.', 'am', 'is', 'are', 'be', 'Use "am" with I.', '😊'],
  ['They ___ playing.', 'are', 'is', 'am', 'was', 'Use "are" with they.', '🎾'],
  ['___ apple a day.', 'An', 'A', 'The two', 'Some a', 'Use "an" before a vowel sound.', '🍎'],
  ['Which is the plural of "child"?', 'children', 'childs', 'childes', 'childen', 'Child becomes children.', '🧒'],
  ['Which is the plural of "mouse"?', 'mice', 'mouses', 'mices', 'mousees', 'Mouse becomes mice.', '🐭'],
  ['Yesterday I ___ to school.', 'went', 'go', 'goed', 'going', 'The past of go is went.', '🏫'],
  ['Which word is a verb?', 'jump', 'table', 'blue', 'happy', 'A verb is an action word.', '🤸'],
  ['Which word is a noun?', 'table', 'run', 'quickly', 'small', 'A noun names a thing.', '🪑'],
  ['Which word is an adjective?', 'tall', 'dog', 'sing', 'under', 'An adjective describes something.', '🦒'],
  ['Which sentence is right?', 'She likes cake.', 'She like cake.', 'She liking cake.', 'She likes cakes the.', 'With she we say likes.', '🍰'],
];

// ------------------------------------------------------------------ Ollie: logic
const kTeasers = <List<String>>[
  ['You have 3 apples and eat 1. How many apples have you?', '2', '3', '1', '4', '3 take away 1 leaves 2.', '🍎'],
  ['Which is heavier: 1 kg of feathers or 1 kg of iron?', 'They weigh the same', 'The iron', 'The feathers', 'Neither', 'A kilogram is a kilogram!', '⚖️'],
  ['A farmer has 17 sheep. All but 9 run away. How many are left?', '9', '8', '17', '0', '"All but 9" means 9 stay.', '🐑'],
  ['How many months have 28 days?', 'All 12', 'Only 1', '2', '6', 'Every month has at least 28 days!', '📅'],
  ['What comes next: Monday, Tuesday, Wednesday, ...?', 'Thursday', 'Friday', 'Sunday', 'Monday', 'Thursday follows Wednesday.', '📆'],
  ['If today is Friday, what was the day before yesterday?', 'Wednesday', 'Thursday', 'Monday', 'Saturday', 'Yesterday was Thursday, the day before was Wednesday.', '🗓️'],
  ['What has hands but cannot clap?', 'A clock', 'A chair', 'A tree', 'A cup', 'A clock has hands but no arms.', '🕰️'],
  ['Which number is odd?', '7', '4', '10', '12', 'Odd numbers cannot be shared evenly in two.', '🔢'],
  ['What is half of a dozen?', '6', '12', '3', '24', 'A dozen is 12 and half of 12 is 6.', '🥚'],
  ['Which is the odd one out: 2, 4, 6, 9?', '9', '2', '4', '6', '9 is odd; the others are even.', '🧩'],
  ['A bus has 5 stops. How many stops after the first one?', '4', '5', '3', '6', 'After the first stop there are 4 left.', '🚌'],
  ['Mia is taller than Sam. Sam is taller than Leo. Who is the tallest?', 'Mia', 'Sam', 'Leo', 'They are equal', 'Mia > Sam > Leo.', '📏'],
  ['What is next in the pattern: red, blue, red, blue, ...?', 'red', 'blue', 'green', 'yellow', 'The pattern repeats: red then blue.', '🔴'],
  ['I have 2 coins that add up to 30 cents. One is not a quarter. What are they?', 'A quarter and a nickel', 'Two dimes', 'Three nickels', 'A dime and a penny', 'One of them is not a quarter, but the other is.', '🪙'],
];

// ------------------------------------------------------------------ Ollie: geometry
const kGeometry = <List<String>>[
  ['How many sides does a triangle have?', '3', '4', '5', '6', 'Tri means three.', '🔺'],
  ['How many sides does a hexagon have?', '6', '5', '8', '4', 'A hexagon has six sides, like honeycomb cells.', '⬡'],
  ['How many corners does a rectangle have?', '4', '3', '5', '2', 'A rectangle has four corners.', '▭'],
  ['Which shape has no corners?', 'Circle', 'Square', 'Triangle', 'Rectangle', 'A circle is round all the way.', '⭕'],
  ['How many degrees is a right angle?', '90', '45', '180', '60', 'A right angle is a square corner: 90 degrees.', '📐'],
  ['How many faces does a cube have?', '6', '4', '8', '12', 'A cube has six square faces.', '🧊'],
  ['How many sides does a pentagon have?', '5', '6', '4', '8', 'Penta means five.', '⬠'],
  ['How many sides does an octagon have?', '8', '6', '10', '7', 'Octo means eight, like the stop sign.', '🛑'],
  ['Which of these is a 3D shape?', 'Sphere', 'Square', 'Triangle', 'Circle', 'A sphere is a ball. It is solid and round.', '🔮'],
  ['A ball has the shape of a...', 'Sphere', 'Cube', 'Cone', 'Pyramid', 'A ball is a sphere.', '⚽'],
  ['An ice cream cone has the shape of a...', 'Cone', 'Cube', 'Sphere', 'Cylinder', 'It is a cone.', '🍦'],
  ['Which shape has 4 equal sides and 4 right angles?', 'Square', 'Rectangle', 'Triangle', 'Circle', 'All the sides of a square are equal.', '⬜'],
  ['The angles of a triangle add up to...', '180 degrees', '90 degrees', '360 degrees', '100 degrees', 'Every triangle has angles that total 180 degrees.', '🔺'],
  ['How many edges does a cube have?', '12', '6', '8', '4', 'A cube has 12 edges.', '🧊'],
  ['A can of soup has the shape of a...', 'Cylinder', 'Cone', 'Sphere', 'Cube', 'It is a cylinder.', '🥫'],
  ['What do we call a line that goes round a circle?', 'Circumference', 'Diameter', 'Radius', 'Corner', 'The distance round a circle is the circumference.', '⭕'],
];
