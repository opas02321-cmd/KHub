-- 모방 금지! / Rayfield Gen2 / 모바일 터치 조작 유지
-- 화면의 한국어 주제와 Roblox TextBox를 찾는다. 서버의 정답 목록은 읽지 않는다.
local env=(type(getgenv)=='function' and getgenv()) or _G
if env.NoCopyAnswers and env.NoCopyAnswers.stop then pcall(env.NoCopyAnswers.stop) end
local Players=game:GetService('Players')
local player=Players.LocalPlayer
local gui=player:WaitForChild('PlayerGui')
local active=true
local auto=false
local showHints=true
local typing=0.08
local before=0.5
local after=0.4
local scale=0.8
local lastQuestion=''
local lastSubmit=0
local working=false

local topics={
 {en="brand",ko="브랜드",words={"Lamborghini","Balenciaga","Bugatti","Samsung","Nike","Adidas","Ferrari","Sony","Gucci","Prada","Apple","Google","Microsoft","Nintendo","Coca-Cola","Pepsi","IKEA","LEGO","Starbucks","McDonald's","Toyota","Honda","Hyundai","Kia","Porsche","Mercedes-Benz","Chanel","Louis Vuitton"}},
 {en="movie",ko="영화",words={"Interstellar","Inception","Spirited Away","Big Hero 6","The Matrix","Avatar","Titanic","Frozen","Parasite","Coco","The Godfather","The Shawshank Redemption","Jurassic Park","Star Wars","Harry Potter","The Avengers","The Dark Knight","The Lion King","Finding Nemo","Toy Story","The Lord of the Rings","Barbie","Oppenheimer","Dune","The Super Mario Bros. Movie","Zootopia","Black Panther","Spider-Man","The Conjuring","Scream","The Ring","Get Out","Home Alone","The Mask","Mean Girls","The Hangover"}},
 {en="sports team",ko="스포츠 팀",words={"Manchester United","Real Madrid","Barcelona","Bayern Munich","Lakers","Chelsea","Arsenal","Manchester City","Liverpool","Paris Saint-Germain","Juventus","Golden State Warriors","Boston Celtics","New York Yankees","Los Angeles Dodgers","KIA Tigers","Samsung Lions"}},
 {en="animal",ko="동물",words={"axolotl","platypus","capybara","pangolin","elephant","giraffe","otter","zebra","lion","tiger","bear","wolf","fox","dog","cat","horse","cow","sheep","pig","deer","kangaroo","koala","panda","monkey","dolphin","whale","penguin","shark","octopus","frog","snake","elephant seal","flamingo","eagle","owl","parrot","sparrow","duck","goose","swan","peacock","ostrich","emu","hummingbird","seagull","crow","raven","woodpecker","human","bat","seal","gecko","iguana","turtle","crocodile","alligator","tortoise","chameleon","cobra","python","viper","monitor lizard","salmon","trout","tuna","clownfish","cod","carp","goldfish","guppy","anchovy","mackerel","sardine","halibut","catfish","swordfish","tilapia","butterfly","dragonfly","beetle","ant","bee","wasp","moth","mosquito","grasshopper","ladybug","fly","cockroach","termite","firefly","jellyfish","seahorse","sea turtle","sea lion","sea otter","starfish","crab","shrimp","lobster","coral","orca","stingray","hamster","rabbit","guinea pig","parakeet","betta","ferret","salamander","toad","chicken","goat","leopard","jaguar","polar bear","brown bear","black bear","giant panda","great white shark"}},
 {en="country",ko="나라",words={"Liechtenstein","Turkmenistan","Kazakhstan","France","Canada","Brazil","Japan","South Korea","United States","United Kingdom","Germany","Spain","Italy","Portugal","Netherlands","Belgium","Switzerland","Sweden","Norway","Finland","Denmark","Poland","Turkey","India","China","Thailand","Vietnam","Singapore","Indonesia","Australia","New Zealand","Mexico","Argentina","Chile","Egypt","Kenya","South Africa","Nigeria","Greece","Austria","Ireland","Croatia","Malaysia","Philippines","Nepal","Mongolia","Morocco","Ghana","Ethiopia","Tanzania","Uganda","Tunisia","Peru","Colombia","Ecuador","Uruguay","Paraguay","Bolivia","Venezuela","Cuba","Guatemala","Jamaica","Haiti","Costa Rica","Panama","Iceland","Madagascar","Fiji","Sri Lanka","Maldives","Samoa","Papua New Guinea","Tonga","Vanuatu"}},
 {en="food",ko="음식",words={"carbonara","lasagna","hamburger","sushi","pizza","ramen","taco","curry","fried rice","bibimbap","kimchi","bulgogi","dumplings","fried chicken","spaghetti","pad thai","pho","biryani","paella","risotto","hot dog","steak","sandwich","salad","soup","noodles","fried egg","omelette","tteokbokki","kimchi jjigae","samgyeopsal","gimbap","samgyetang","japchae","naengmyeon","udon","tempura","soba","yakitori","okonomiyaki","tonkatsu","onigiri","takoyaki","gnocchi","ravioli","focaccia","tiramisu","gelato","burrito","quesadilla","enchilada","nachos","guacamole","tamale","churros","pozole","mapo tofu","Peking duck","hot pot","chow mein","wonton soup","kung pao chicken","samosa","naan","butter chicken","tom yum","green curry","mango sticky rice","banh mi","spring rolls","bun cha","gazpacho","tortilla espanola","gyros","moussaka","souvlaki","Greek salad","kebab","baklava","pide","menemen","mac and cheese","barbecue ribs","feijoada","pao de queijo","brigadeiro","churrasco","hummus","falafel","shawarma","tabbouleh","jollof rice","injera","couscous","fufu","cheesecake","ice cream","macaron","fries","scrambled eggs","egg benedict","frittata","mashed potatoes","french fries","hash browns","potato salad"}},
 {en="fruit",ko="과일",words={"apple","banana","orange","mango","grape","strawberry","watermelon","pineapple","kiwi","peach","cherry","pear","lemon","blueberry","coconut","papaya","dragon fruit","passion fruit","lime","grapefruit","raspberry","blackberry","plum","apricot","fig","guava","lychee","persimmon","pomegranate","durian","jackfruit","starfruit","cranberry","date","cantaloupe","honeydew melon"}},
 {en="color",ko="색깔",words={"turquoise","magenta","violet","orange","blue","green","yellow","red","pink","purple","black","white","gray","brown","beige","cyan","teal","navy","indigo","maroon","gold","silver","coral","lavender"}},
 {en="job",ko="직업",words={"astronaut","architect","engineer","teacher","doctor","pilot","chef","lawyer","nurse","dentist","firefighter","police officer","scientist","programmer","designer","writer","artist","actor","singer","farmer","mechanic","electrician","plumber","accountant","veterinarian","pharmacist","athlete","surgeon","principal","librarian","counselor","waiter","host","dishwasher","flight attendant","air traffic controller","security officer","paramedic","rescue worker","painter","sculptor","illustrator","photographer","composer","conductor","producer","data scientist","judge","prosecutor","paralegal","coach","referee","trainer"}},
 {en="video game",ko="게임",words={"Minecraft","Roblox","Tetris","Fortnite","Stardew Valley","Overwatch","The Legend of Zelda","Super Mario Bros.","Mario Kart","Pokémon","Pac-Man","The Sims","Grand Theft Auto","League of Legends","Valorant","Terraria","Among Us","Animal Crossing","Elden Ring","Genshin Impact","Clash Royale","Subway Surfers","Candy Crush","Sudoku","Portal","Minesweeper","Space Invaders","Pong","Street Fighter","Forza Horizon","Gran Turismo","Tekken","Mortal Kombat","Cities: Skylines","Microsoft Flight Simulator","StarCraft","Civilization","Age of Empires","Final Fantasy","Skyrim","Baldur's Gate 3","Sonic the Hedgehog","Celeste","Resident Evil","Five Nights at Freddy's","Silent Hill","EA Sports FC","NBA 2K","Wii Sports","Just Dance","Beat Saber","Osu!"}},
 {en="city",ko="도시",words={"Buenos Aires","Istanbul","Seoul","London","Tokyo","Paris","Toronto","New York","Los Angeles","Chicago","Berlin","Rome","Madrid","Barcelona","Amsterdam","Beijing","Shanghai","Hong Kong","Singapore","Bangkok","Hanoi","Sydney","Melbourne","Dubai","Mumbai","Cairo","Cape Town","Mexico City","Sao Paulo","Lima","Prague","Lagos","Nairobi","Casablanca","Vancouver","Bogota","Rio de Janeiro","Ottawa","Washington D.C.","Canberra","Wellington","Lisbon","Vienna","Warsaw","Athens","Moscow","Jakarta","New Delhi","Brasilia"}},
 {en="fictional character",ko="캐릭터",words={"SpongeBob","Pikachu","Mario","Batman","Elsa","Sonic","Harry Potter","Darth Vader","Sherlock Holmes","Iron Man","Spider-Man","Superman","Wonder Woman","Naruto","Goku","Luffy","Kirby","Link","Cinderella","Shrek","Mickey Mouse","Donald Duck","Simba","Thor","Black Panther","The Flash","Sailor Moon","Luigi","Lara Croft","Snow White","Pinocchio","Rapunzel"}},
 {en="musical instrument",ko="악기",words={"xylophone","clarinet","violin","piano","guitar","trumpet","drums","flute","oboe","saxophone","harp","trombone","ukulele","cello","double bass","accordion","organ","recorder","banjo","harmonica","drum","tambourine","triangle","harpsichord","synthesizer"}},
 {en="car brand",ko="자동차 브랜드",words={"Lamborghini","Rolls-Royce","Bugatti","Ferrari","Toyota","BMW"}},
 {en="body part",ko="신체 부위",words={"shoulder","elbow","knee","ankle","wrist","thumb","head","face","eye","ear","nose","mouth","neck","arm","hand","finger","chest","back","stomach","leg","foot","toe","hip","hair","heart","lung","eyebrow","forehead","cheek","chin","eyelid","liver","kidney","skull","femur","rib","spine"}},
 {en="sport",ko="스포츠",words={"basketball","football","tennis","badminton","volleyball","hockey","soccer","golf","baseball","cricket","rugby","swimming","boxing","cycling","skiing","ice skating","gymnastics","surfing","archery","fencing","table tennis","taekwondo","judo","rowing","ice hockey","curling","snowboarding","triathlon","athletics","sailing","kayaking","wrestling","squash"}},
 {en="drink",ko="음료",words={"lemonade","coffee","orange juice","tea","milkshake","cola","ginger ale","root beer","hot chocolate","herbal tea","iced tea","smoothie","espresso","latte","cappuccino","americano","mocha","flat white","macchiato","cold brew","affogato","apple juice","grape juice","green tea","black tea","oolong tea","chamomile tea"}},
 {en="vegetable",ko="채소",words={"broccoli","cauliflower","spinach","carrot","cucumber","potato","tomato","onion","garlic","eggplant","pepper","cabbage","kale","lettuce","radish","beetroot","turnip","celery","asparagus","corn","peas","lentil","chickpea","soybean","pea"}},
 {en="dessert",ko="디저트",words={"cheesecake","tiramisu","ice cream","macaron","churros","bingsu","hotteok","yakgwa","songpyeon","mochi","dorayaki","taiyaki","daifuku","crepe","eclair","madeleine","gelato","cannoli","panna cotta","brownie","chocolate cake","chocolate mousse","chocolate ice cream","carrot cake"}},
 {en="snack",ko="간식",words={"popcorn","pretzel","chocolate","cookies","chips"}},
 {en="fast food",ko="패스트푸드",words={"hamburger","fried chicken","hot dog","fries","pizza"}},
 {en="restaurant",ko="식당",words={"McDonald's","KFC","Subway","Burger King","Taco Bell"}},
 {en="school subject",ko="학교 과목",words={"mathematics","physics","history","geography","biology"}},
 {en="school supply",ko="학용품",words={"pencil","eraser","ruler","marker","notebook"}},
 {en="piece of furniture",ko="가구",words={"sofa","armchair","cabinet","table","shelf"}},
 {en="piece of clothing",ko="옷",words={"jacket","sweater","trousers","hoodie","shirt"}},
 {en="shoe brand",ko="신발 브랜드",words={"Nike","Adidas","Puma","New Balance","Converse"}},
 {en="clothing brand",ko="의류 브랜드",words={"Uniqlo","Zara","Nike","Adidas","Gucci"}},
 {en="phone brand",ko="휴대전화 브랜드",words={"Samsung","Apple","Google","Xiaomi","Motorola"}},
 {en="social media app",ko="소셜 미디어",words={"Instagram","TikTok","Snapchat","Reddit","Facebook"}},
 {en="website",ko="웹사이트",words={"YouTube","Wikipedia","Google","Reddit","Twitch"}},
 {en="app",ko="앱",words={"WhatsApp","Discord","Spotify","Netflix","YouTube","Instagram","TikTok","Snapchat","Reddit","Facebook","Photoshop","Lightroom","Snapseed","Canva","CapCut","Premiere Pro","DaVinci Resolve","iMovie","Apple Music","YouTube Music","Melon","Telegram","KakaoTalk","Google Maps","Apple Maps","Naver Map","PayPal","Apple Pay","Google Pay","Kakao Pay","Uber Eats","DoorDash","Baemin"}},
 {en="electronic device",ko="전자 기기",words={"smartphone","tablet","laptop","camera","headphones","smartwatch","printer","television","speaker","game console","projector","microphone"}},
 {en="programming language",ko="프로그래밍 언어",words={"Python","JavaScript","Lua","Rust","Java"}},
 {en="console",ko="게임기",words={"PlayStation","Nintendo Switch","Xbox","Game Boy"}},
 {en="board game",ko="보드게임",words={"chess","Monopoly","Scrabble","Clue","Catan"}},
 {en="card game",ko="카드게임",words={"poker","UNO","blackjack","solitaire"}},
 {en="toy",ko="장난감",words={"Lego","Rubik's Cube","teddy bear","yo-yo"}},
 {en="book",ko="책",words={"The Hobbit","Harry Potter","Matilda","The Little Prince"}},
 {en="author",ko="작가",words={"Shakespeare","Tolkien","Roald Dahl","Agatha Christie"}},
 {en="superhero",ko="슈퍼히어로",words={"Batman","Spider-Man","Superman","Iron Man"}},
 {en="animated movie",ko="애니메이션 영화",words={"Frozen","Toy Story","Coco","Zootopia"}},
 {en="TV show",ko="텔레비전 프로그램",words={"Friends","The Simpsons","Stranger Things"}},
 {en="cartoon",ko="만화",words={"SpongeBob","Adventure Time","Tom and Jerry"}},
 {en="anime",ko="애니메이션",words={"Naruto","One Piece","Dragon Ball","Demon Slayer"}},
 {en="song",ko="노래",words={"Dynamite","Shape of You","Blinding Lights","Bad Romance"}},
 {en="singer",ko="가수",words={"Adele","Taylor Swift","Bruno Mars","Billie Eilish","Ariana Grande","Beyonce","The Weeknd","IU","Ed Sheeran"}},
 {en="band",ko="밴드",words={"Coldplay","Queen","The Beatles","Imagine Dragons","Nirvana","BTS","BLACKPINK","Maroon 5","Radiohead"}},
 {en="music genre",ko="음악 장르",words={"jazz","hip hop","rock","pop","classical","electronic","country","blues","reggae","metal","R&B","folk","disco"}},
 {en="movie genre",ko="영화 장르",words={"horror","comedy","thriller","fantasy","science fiction","action","romance","adventure","musical","animation","western","crime","war"}},
 {en="actor",ko="배우",words={"Tom Hanks","Emma Watson","Leonardo DiCaprio","Denzel Washington","Robert Downey Jr.","Brad Pitt","Morgan Freeman","Jackie Chan","Song Kang-ho"}},
 {en="actress",ko="여배우",words={"Emma Watson","Scarlett Johansson","Margot Robbie","Meryl Streep","Emma Stone","Viola Davis","Natalie Portman","Anne Hathaway","Kim Hye-soo"}},
 {en="celebrity",ko="유명인",words={"Taylor Swift","Lionel Messi","Beyonce"}},
 {en="historical figure",ko="역사 인물",words={"Albert Einstein","Napoleon","Cleopatra"}},
 {en="scientist",ko="과학자",words={"Isaac Newton","Marie Curie","Charles Darwin","Albert Einstein","Galileo Galilei","Nikola Tesla","Stephen Hawking","Jane Goodall","Ada Lovelace","Alan Turing"}},
 {en="planet",ko="행성",words={"Mercury","Venus","Earth","Mars","Jupiter"}},
 {en="star",ko="별",words={"Sirius","Polaris","Betelgeuse","Vega"}},
 {en="constellation",ko="별자리",words={"Orion","Cassiopeia","Ursa Major","Scorpius"}},
 {en="chemical element",ko="원소",words={"hydrogen","oxygen","carbon","gold","uranium"}},
 {en="gemstone",ko="보석",words={"diamond","emerald","ruby","sapphire","amethyst"}},
 {en="weather",ko="날씨",words={"rain","snow","thunderstorm","fog","hail"}},
 {en="natural disaster",ko="자연재해",words={"earthquake","tsunami","tornado","flood"}},
 {en="ocean",ko="대양",words={"Pacific Ocean","Atlantic Ocean","Indian Ocean"}},
 {en="river",ko="강",words={"Amazon River","Nile River","Han River","Danube","Nile","Amazon","Yangtze","Mississippi","Rhine","Seine","Thames","Ganges","Mekong","Congo","Colorado","Volga"}},
 {en="mountain",ko="산",words={"Mount Everest","Mount Fuji","Kilimanjaro","K2","Mont Blanc","Matterhorn","Mount Halla","Denali","Aconcagua","Mount Elbrus"}},
 {en="island",ko="섬",words={"Madagascar","Greenland","Jeju Island","Iceland","Bali","Sicily","Sardinia","Crete","Hawaii","Taiwan","Honshu","Sri Lanka"}},
 {en="desert",ko="사막",words={"Sahara","Gobi","Atacama","Kalahari"}},
 {en="continent",ko="대륙",words={"Africa","Europe","Asia","Oceania"}},
 {en="capital city",ko="수도",words={"Seoul","Tokyo","Paris","London","Ottawa","Washington D.C.","Canberra","Wellington","Berlin","Rome","Madrid","Lisbon","Vienna","Prague","Warsaw","Athens","Moscow","Beijing","Hanoi","Bangkok","Jakarta","New Delhi","Cairo","Nairobi","Brasilia","Lima","Bogota"}},
 {en="language",ko="언어",words={"English","Korean","Spanish","Arabic","French","Japanese","Mandarin Chinese","German","Portuguese","Russian","Hindi","Thai","Vietnamese","Italian","Dutch","Swedish","Turkish","Indonesian","Swahili"}},
 {en="shape",ko="도형",words={"triangle","square","circle","hexagon"}},
 {en="month",ko="달",words={"January","February","March","April","May"}},
 {en="day of the week",ko="요일",words={"Monday","Tuesday","Wednesday","Thursday","Friday"}},
 {en="season",ko="계절",words={"spring","summer","autumn","winter"}},
 {en="holiday",ko="휴일",words={"Christmas","Halloween","New Year's Day"}},
 {en="flower",ko="꽃",words={"rose","tulip","sunflower","orchid","daisy","lily","chrysanthemum","marigold","lavender","hibiscus","peony","iris","daffodil","lotus"}},
 {en="tree",ko="나무",words={"oak","pine","maple","birch","willow"}},
 {en="plant",ko="식물",words={"cactus","fern","bamboo","sunflower","rose","tulip","orchid","daisy","lily","chrysanthemum","marigold","lavender","hibiscus","peony","iris","daffodil","lotus","oak","pine","maple","birch","willow","basil","mint","rosemary","thyme","monstera","snake plant","pothos","aloe vera","jade plant","echeveria"}},
 {en="fish",ko="물고기",words={"salmon","trout","tuna","clownfish","shark","cod","carp","goldfish","guppy","anchovy","mackerel","sardine","halibut","catfish","swordfish","tilapia"}},
 {en="bird",ko="새",words={"penguin","flamingo","eagle","owl","parrot","sparrow","duck","goose","swan","peacock","ostrich","emu","hummingbird","seagull","crow","raven","woodpecker"}},
 {en="mammal",ko="포유류",words={"dolphin","elephant","giraffe","otter","human","dog","cat","horse","cow","whale","bat","kangaroo","lion","tiger","monkey","bear","seal"}},
 {en="reptile",ko="파충류",words={"gecko","iguana","snake","turtle","crocodile","alligator","tortoise","chameleon","cobra","python","viper","monitor lizard"}},
 {en="insect",ko="곤충",words={"butterfly","dragonfly","beetle","ant","bee","wasp","moth","mosquito","grasshopper","ladybug","fly","cockroach","termite","firefly"}},
 {en="marine animal",ko="바다 동물",words={"octopus","jellyfish","seahorse","dolphin","sea turtle","sea lion","sea otter","starfish","crab","shrimp","lobster","coral","seal","orca","stingray"}},
 {en="pet",ko="반려동물",words={"cat","dog","hamster","rabbit","guinea pig","parakeet","goldfish","betta","turtle","gecko","ferret"}},
 {en="dinosaur",ko="공룡",words={"Tyrannosaurus","Triceratops","Velociraptor"}},
 {en="vehicle",ko="탈것",words={"bicycle","train","bus","helicopter","car","truck","van","motorcycle","tram","subway","ship","boat","airplane","taxi","ferry","submarine","kayak","ambulance","fire truck","police car","rescue helicopter","excavator","bulldozer","crane","dump truck","monorail","hot air balloon"}},
 {en="aircraft",ko="항공기",words={"airplane","helicopter","glider","jet"}},
 {en="airline",ko="항공사",words={"Korean Air","Emirates","Lufthansa","Qatar Airways"}},
 {en="airport",ko="공항",words={"Incheon International Airport","Heathrow Airport","JFK Airport"}},
 {en="fruit juice",ko="과일 주스",words={"orange juice","apple juice","grape juice"}},
 {en="ice cream flavor",ko="아이스크림 맛",words={"vanilla","chocolate","strawberry","mint","mint chocolate chip","cookies and cream","coffee","pistachio","caramel","mango","matcha"}},
 {en="pizza topping",ko="피자 토핑",words={"mozzarella","pepperoni","mushroom","olive","onion","bell pepper","pineapple","bacon","sausage","ham","spinach","basil","anchovy"}},
 {en="cheese",ko="치즈",words={"mozzarella","cheddar","gouda","parmesan","brie","feta","blue cheese","ricotta","camembert","swiss cheese"}},
 {en="sauce",ko="소스",words={"ketchup","mayonnaise","mustard","pesto","soy sauce","hot sauce","barbecue sauce","teriyaki sauce","hollandaise"}},
 {en="soup",ko="수프",words={"tomato soup","chicken soup","miso soup","ramen","minestrone","clam chowder","onion soup","borscht"}},
 {en="Korean food",ko="한국 음식",words={"bibimbap","kimchi","bulgogi","tteokbokki","kimchi jjigae","samgyeopsal","gimbap","samgyetang","japchae","naengmyeon"}},
 {en="Japanese food",ko="일본 음식",words={"sushi","ramen","udon","tempura","soba","yakitori","okonomiyaki","tonkatsu","onigiri","takoyaki"}},
 {en="Italian food",ko="이탈리아 음식",words={"pizza","risotto","lasagna","carbonara","spaghetti","gnocchi","ravioli","focaccia","tiramisu","gelato"}},
 {en="Mexican food",ko="멕시코 음식",words={"taco","burrito","quesadilla","enchilada","nachos","guacamole","tamale","churros","pozole"}},
 {en="Chinese food",ko="중국 음식",words={"dumplings","fried rice","mapo tofu","Peking duck","hot pot","chow mein","wonton soup","kung pao chicken"}},
 {en="coffee drink",ko="커피",words={"espresso","latte","cappuccino","americano","mocha","flat white","macchiato","cold brew","affogato"}},
 {en="currency",ko="화폐",words={"dollar","won","euro","yen","rupee"}},
 {en="chess piece",ko="체스 기물",words={"knight","bishop","rook","queen","pawn"}},
 {en="Pokémon",ko="포켓몬",words={"Pikachu","Charizard","Bulbasaur","Eevee","Squirtle","Mewtwo","Snorlax","Lucario","Gengar","Dragonite","Jigglypuff","Greninja","Rayquaza","Garchomp"}},
 {en="Minecraft mob",ko="마인크래프트 몹",words={"Enderman","Creeper","Wither Skeleton","Zombie","skeleton","spider","villager","iron golem","warden","blaze","ghast","piglin","witch","slime","axolotl"}},
 {en="famous landmark",ko="유명한 명소",words={"Eiffel Tower","Great Wall","Statue of Liberty","Taj Mahal","Colosseum","Great Wall of China","Machu Picchu","Sydney Opera House","Big Ben","Petra","Pyramids of Giza"}},
 {en="artist",ko="예술가",words={"Leonardo da Vinci","Vincent van Gogh","Pablo Picasso"}},
 {en="film director",ko="영화 감독",words={"Christopher Nolan","Steven Spielberg","Hayao Miyazaki"}},
 {en="mobile game",ko="모바일 게임",words={"Clash Royale","Subway Surfers","Candy Crush"}},
 {en="streaming service",ko="스트리밍 서비스",words={"Netflix","Disney Plus","Spotify","Twitch"}},
 {en="web browser",ko="웹 브라우저",words={"Chrome","Firefox","Safari","Edge"}},
 {en="famous athlete",ko="유명한 선수",words={"Lionel Messi","Cristiano Ronaldo","Son Heung-min","Kylian Mbappe","Erling Haaland","LeBron James","Stephen Curry","Michael Jordan","Serena Williams","Roger Federer","Usain Bolt","Simone Biles","Shohei Ohtani","Kim Yuna","Michael Phelps","Novak Djokovic","Tiger Woods","Rafael Nadal","Naomi Osaka","Virat Kohli","Neymar","Mohamed Salah","Kevin De Bruyne","Lamine Yamal","Jude Bellingham","Luka Modric","Harry Kane","Robert Lewandowski","Vinicius Junior","Virgil van Dijk","Kim Min-jae","Sergio Ramos","Zlatan Ibrahimovic","Kobe Bryant","Kevin Durant","Luka Doncic","Giannis Antetokounmpo","Nikola Jokic","Kyrie Irving","Shaquille O'Neal","Tim Duncan","Aaron Judge","Ryu Hyun-jin","Ichiro Suzuki","Rory McIlroy","Park In-bee","Lydia Ko","Katie Ledecky","Park Tae-hwan","Caeleb Dressel","Lewis Hamilton","Max Verstappen","Michael Schumacher","Ayrton Senna","Muhammad Ali","Mike Tyson","Manny Pacquiao","Floyd Mayweather","Kim Yeon-koung","Zhu Ting","Karch Kiraly","Paola Egonu","An Se-young","Lee Chong Wei","Lin Dan","Viktor Axelsen"}},
 {en="football player",ko="축구 선수",words={"Lionel Messi","Cristiano Ronaldo","Son Heung-min","Kylian Mbappe","Erling Haaland","Neymar","Mohamed Salah","Kevin De Bruyne","Lamine Yamal","Jude Bellingham","Luka Modric","Harry Kane","Robert Lewandowski","Vinicius Junior","Virgil van Dijk","Kim Min-jae","Sergio Ramos","Zlatan Ibrahimovic"}},
 {en="basketball player",ko="농구 선수",words={"LeBron James","Stephen Curry","Michael Jordan","Kobe Bryant","Kevin Durant","Luka Doncic","Giannis Antetokounmpo","Nikola Jokic","Kyrie Irving","Shaquille O'Neal","Tim Duncan"}},
 {en="tennis player",ko="테니스 선수",words={"Serena Williams","Roger Federer","Rafael Nadal","Novak Djokovic","Naomi Osaka"}},
 {en="chess player",ko="체스 선수",words={"Magnus Carlsen","Garry Kasparov","Hikaru Nakamura"}},
 {en="Roblox game",ko="로블록스 게임",words={"Adopt Me","Brookhaven","Blox Fruits","DOORS"}},
 {en="face part",ko="얼굴 부위",words={"eyebrow","forehead","cheek","nose","chin","eyelid"}},
 {en="ball sport",ko="구기 종목",words={"football","basketball","volleyball","tennis","baseball","cricket"}},
 {en="Olympic sport",ko="올림픽 종목",words={"archery","fencing","swimming","gymnastics","rowing"}},
 {en="winter sport",ko="동계 스포츠",words={"skiing","ice hockey","curling","snowboarding"}},
 {en="summer sport",ko="하계 스포츠",words={"triathlon","surfing","swimming","athletics"}},
 {en="breakfast food",ko="아침 음식",words={"pancakes","waffles","omelette","cereal","toast"}},
 {en="store",ko="가게",words={"bakery","pharmacy","bookstore","supermarket","florist"}},
 {en="place in a city",ko="도시의 장소",words={"museum","library","hospital","theater","park"}},
 {en="thing in school",ko="학교 물건",words={"backpack","whiteboard","notebook","pencil","desk"}},
 {en="thing in a classroom",ko="교실 물건",words={"blackboard","desk","chair","projector","clock"}},
 {en="thing in a kitchen",ko="주방 물건",words={"spatula","frying pan","refrigerator","oven","spoon"}},
 {en="thing in a bathroom",ko="욕실 물건",words={"toothbrush","shampoo","towel","soap","mirror"}},
 {en="thing in a bedroom",ko="침실 물건",words={"pillow","blanket","wardrobe","bed","lamp"}},
 {en="computer brand",ko="컴퓨터 브랜드",words={"Lenovo","Apple","Dell","HP","Asus"}},
 {en="technology",ko="기술",words={"artificial intelligence","virtual reality","robotics","blockchain"}},
 {en="computer part",ko="컴퓨터 부품",words={"processor","graphics card","motherboard","memory"}},
 {en="fairy tale",ko="동화",words={"Cinderella","Snow White","Pinocchio","Rapunzel"}},
 {en="villain",ko="악당",words={"Joker","Thanos","Darth Vader","Voldemort"}},
 {en="inventor",ko="발명가",words={"Nikola Tesla","Thomas Edison","Alexander Graham Bell"}},
 {en="moon",ko="위성",words={"Europa","Titan","Ganymede","Io"}},
 {en="metal",ko="금속",words={"copper","silver","gold","iron","aluminium"}},
 {en="mineral",ko="광물",words={"quartz","feldspar","mica","calcite"}},
 {en="sea",ko="바다",words={"Mediterranean Sea","Red Sea","Black Sea"}},
 {en="alphabet letter",ko="알파벳 글자",words={"A","B","C","D","E"}},
 {en="number",ko="숫자",words={"seven","twelve","twenty","one","three"}},
 {en="unit of measurement",ko="측정 단위",words={"meter","kilogram","second","liter"}},
 {en="amphibian",ko="양서류",words={"frog","salamander","axolotl","toad"}},
 {en="farm animal",ko="농장 동물",words={"cow","pig","chicken","goat"}},
 {en="dog breed",ko="개 품종",words={"Beagle","Poodle","Husky","Corgi"}},
 {en="cat breed",ko="고양이 품종",words={"Siamese","Persian","Maine Coon","Ragdoll"}},
 {en="mythical creature",ko="신화 속 생물",words={"dragon","unicorn","phoenix","griffin"}},
 {en="watercraft",ko="배",words={"canoe","ferry","yacht","submarine"}},
 {en="train",ko="기차",words={"bullet train","subway","tram","freight train"}},
 {en="sporting equipment",ko="운동 용품",words={"tennis racket","football","helmet","skates"}},
 {en="musical note",ko="계이름",words={"do","re","mi","fa","sol"}},
 {en="noodle dish",ko="면 요리",words={"ramen","udon","spaghetti","pho"}},
 {en="tea",ko="차",words={"green tea","black tea","oolong tea","chamomile tea"}},
 {en="weather phenomenon",ko="기상 현상",words={"rainbow","lightning","hail","fog"}},
 {en="cloud type",ko="구름 종류",words={"cumulus","cirrus","stratus","nimbus"}},
 {en="type of precipitation",ko="강수 종류",words={"rain","snow","hail","sleet"}},
 {en="natural landmark",ko="자연 명소",words={"waterfall","canyon","mountain","cave"}},
 {en="world wonder",ko="세계 불가사의",words={"Great Wall of China","Machu Picchu","Petra","Colosseum"}},
 {en="national park",ko="국립공원",words={"Yellowstone","Yosemite","Banff","Grand Canyon"}},
 {en="waterfall",ko="폭포",words={"Niagara Falls","Victoria Falls","Iguazu Falls"}},
 {en="lake",ko="호수",words={"Lake Baikal","Lake Victoria","Lake Superior"}},
 {en="volcano",ko="화산",words={"Mount Fuji","Mount Etna","Vesuvius","Mauna Loa"}},
 {en="mountain range",ko="산맥",words={"Himalayas","Andes","Alps","Rocky Mountains"}},
 {en="European country",ko="유럽 국가",words={"France","Germany","Spain","Norway","Italy","Portugal","Sweden","Finland","Denmark","Poland","Greece","Austria","Ireland","Croatia"}},
 {en="Asian country",ko="아시아 국가",words={"South Korea","Japan","India","Thailand","China","Vietnam","Malaysia","Singapore","Indonesia","Philippines","Nepal","Mongolia"}},
 {en="African country",ko="아프리카 국가",words={"Kenya","Egypt","Nigeria","Morocco","South Africa","Ghana","Ethiopia","Tanzania","Uganda","Tunisia"}},
 {en="South American country",ko="남미 국가",words={"Brazil","Argentina","Chile","Peru","Colombia","Ecuador","Uruguay","Paraguay","Bolivia","Venezuela"}},
 {en="North American country",ko="북미 국가",words={"Canada","United States","Mexico","Cuba","Guatemala","Jamaica","Haiti","Costa Rica","Panama"}},
 {en="island country",ko="섬나라",words={"Japan","Iceland","Madagascar","New Zealand","Philippines","Indonesia","Fiji","Sri Lanka","Maldives","Cuba","Jamaica"}},
 {en="country in Oceania",ko="오세아니아 국가",words={"Australia","New Zealand","Fiji","Samoa","Papua New Guinea","Tonga","Vanuatu"}},
 {en="official language",ko="공용어",words={"English","Spanish","French","Arabic"}},
 {en="writing system",ko="문자 체계",words={"Hangul","Latin alphabet","Cyrillic","Arabic script"}},
 {en="famous painting",ko="유명한 그림",words={"Mona Lisa","The Starry Night","The Scream"}},
 {en="famous sculpture",ko="유명한 조각",words={"David","The Thinker","Venus de Milo"}},
 {en="art style",ko="미술 양식",words={"Impressionism","Cubism","Surrealism","Baroque"}},
 {en="literary genre",ko="문학 장르",words={"fantasy","mystery","romance","science fiction"}},
 {en="poet",ko="시인",words={"William Shakespeare","Emily Dickinson","Maya Angelou"}},
 {en="novel",ko="소설",words={"Pride and Prejudice","1984","The Hobbit"}},
 {en="comic book hero",ko="만화 영웅",words={"Batman","Spider-Man","Wonder Woman"}},
 {en="movie studio",ko="영화 스튜디오",words={"Disney","Pixar","Warner Bros","DreamWorks"}},
 {en="video game company",ko="게임 회사",words={"Nintendo","Valve","Ubisoft","Sega"}},
 {en="game genre",ko="게임 장르",words={"platformer","strategy","puzzle","role-playing game"}},
 {en="puzzle game",ko="퍼즐 게임",words={"Tetris","Sudoku","Portal","Minesweeper"}},
 {en="retro game",ko="고전 게임",words={"Pac-Man","Tetris","Space Invaders","Pong"}},
 {en="game controller button",ko="게임 버튼",words={"A button","B button","D-pad","trigger"}},
 {en="search engine",ko="검색 엔진",words={"Google","Bing","DuckDuckGo","Yahoo"}},
 {en="messaging app",ko="메신저 앱",words={"WhatsApp","Telegram","Discord","KakaoTalk"}},
 {en="operating system",ko="운영체제",words={"Android","Windows","Linux","iOS"}},
 {en="file type",ko="파일 형식",words={"PDF","JPEG","PNG","MP3"}},
 {en="computer accessory",ko="컴퓨터 주변기기",words={"mouse","keyboard","webcam","printer"}},
 {en="smart home device",ko="스마트홈 기기",words={"smart speaker","smart bulb","robot vacuum"}},
 {en="camera accessory",ko="카메라 액세서리",words={"tripod","lens","flash","camera strap"}},
 {en="musical instrument brand",ko="악기 브랜드",words={"Yamaha","Fender","Gibson","Roland"}},
 {en="orchestra instrument",ko="오케스트라 악기",words={"violin","flute","cello","oboe"}},
 {en="percussion instrument",ko="타악기",words={"drum","xylophone","tambourine","triangle"}},
 {en="string instrument",ko="현악기",words={"violin","guitar","cello","harp"}},
 {en="wind instrument",ko="관악기",words={"flute","clarinet","trumpet","saxophone"}},
 {en="keyboard instrument",ko="건반 악기",words={"piano","organ","harpsichord","synthesizer"}},
 {en="dance style",ko="춤 종류",words={"ballet","salsa","hip hop","tango"}},
 {en="exercise",ko="운동",words={"push-up","squat","plank","lunges"}},
 {en="gym equipment",ko="헬스장 기구",words={"treadmill","barbell","exercise bike","rowing machine"}},
 {en="water sport",ko="수상 스포츠",words={"surfing","sailing","kayaking","rowing"}},
 {en="combat sport",ko="격투 스포츠",words={"boxing","judo","wrestling","taekwondo"}},
 {en="racket sport",ko="라켓 스포츠",words={"tennis","badminton","squash","table tennis"}},
 {en="team sport",ko="팀 스포츠",words={"football","basketball","volleyball","baseball"}},
 {en="individual sport",ko="개인 스포츠",words={"golf","swimming","archery","tennis"}},
 {en="Olympic medal",ko="올림픽 메달",words={"gold","silver","bronze"}},
 {en="type of bread",ko="빵 종류",words={"baguette","sourdough","ciabatta","croissant"}},
 {en="type of pasta",ko="파스타 종류",words={"spaghetti","penne","fettuccine","rigatoni"}},
 {en="type of rice",ko="쌀 종류",words={"basmati","jasmine","arborio","brown rice"}},
 {en="type of nut",ko="견과류",words={"almond","walnut","cashew","pistachio"}},
 {en="type of mushroom",ko="버섯 종류",words={"shiitake","portobello","enoki","morel"}},
 {en="type of seafood",ko="해산물",words={"shrimp","crab","lobster","octopus"}},
 {en="type of meat",ko="고기 종류",words={"beef","chicken","pork","lamb"}},
 {en="type of candy",ko="사탕 종류",words={"lollipop","gummy bear","caramel","toffee"}},
 {en="type of cake",ko="케이크 종류",words={"cheesecake","carrot cake","chocolate cake"}},
 {en="breakfast drink",ko="아침 음료",words={"coffee","orange juice","milk","tea"}},
 {en="soft drink",ko="탄산음료",words={"cola","lemonade","ginger ale","root beer"}},
 {en="hot drink",ko="뜨거운 음료",words={"coffee","tea","hot chocolate","herbal tea"}},
 {en="cold drink",ko="차가운 음료",words={"iced tea","smoothie","lemonade","milkshake"}},
 {en="cooking oil",ko="식용유",words={"olive oil","sunflower oil","sesame oil"}},
 {en="herb",ko="허브",words={"basil","parsley","rosemary","thyme"}},
 {en="spice",ko="향신료",words={"cinnamon","paprika","turmeric","cumin"}},
 {en="condiment",ko="양념",words={"mustard","ketchup","mayonnaise","hot sauce"}},
 {en="salad ingredient",ko="샐러드 재료",words={"lettuce","tomato","cucumber","carrot"}},
 {en="sandwich filling",ko="샌드위치 재료",words={"ham","cheese","turkey","lettuce"}},
 {en="baking ingredient",ko="베이킹 재료",words={"flour","butter","sugar","eggs"}},
 {en="breakfast cereal",ko="시리얼",words={"cornflakes","granola","oatmeal","Cheerios"}},
 {en="school club",ko="학교 동아리",words={"chess club","debate club","drama club"}},
 {en="school event",ko="학교 행사",words={"graduation","sports day","field trip"}},
 {en="office supply",ko="사무용품",words={"stapler","paper clip","folder","highlighter"}},
 {en="kitchen appliance",ko="주방 가전",words={"blender","microwave","toaster","rice cooker"}},
 {en="bathroom appliance",ko="욕실 가전",words={"hair dryer","electric toothbrush","shaver"}},
 {en="bedroom decoration",ko="침실 장식",words={"poster","painting","lamp","mirror"}},
 {en="living room furniture",ko="거실 가구",words={"sofa","coffee table","armchair","bookshelf"}},
 {en="outdoor furniture",ko="야외 가구",words={"bench","picnic table","garden chair"}},
 {en="travel document",ko="여행 서류",words={"passport","visa","boarding pass","ticket"}},
 {en="camping equipment",ko="캠핑 장비",words={"tent","flashlight","sleeping bag","camp stove"}},
 {en="first aid item",ko="구급용품",words={"bandage","gauze","antiseptic","plaster"}},
 {en="cleaning product",ko="청소 용품",words={"detergent","bleach","dish soap","disinfectant"}},
 {en="pet supply",ko="반려동물 용품",words={"leash","pet bowl","litter box","toy"}},
 {en="garden tool",ko="정원 도구",words={"shovel","rake","hoe","watering can"}},
 {en="construction tool",ko="건설 도구",words={"hammer","drill","level","saw"}},
 {en="mechanic tool",ko="정비 도구",words={"wrench","socket","jack","screwdriver"}},
 {en="science equipment",ko="과학 기구",words={"microscope","beaker","test tube","telescope"}},
 {en="medical instrument",ko="의료 기구",words={"stethoscope","thermometer","syringe"}},
 {en="fast animal",ko="빠른 동물",words={"cheetah","horse","greyhound","ostrich","falcon"}},
 {en="slow animal",ko="느린 동물",words={"sloth","snail","tortoise","koala"}},
 {en="large animal",ko="큰 동물",words={"elephant","giraffe","whale","hippopotamus"}},
 {en="small animal",ko="작은 동물",words={"mouse","hamster","shrew","gecko"}},
 {en="animal with stripes",ko="줄무늬 동물",words={"zebra","tiger","skunk","okapi"}},
 {en="animal with spots",ko="점박이 동물",words={"leopard","cheetah","dalmatian","giraffe"}},
 {en="animal that can fly",ko="날 수 있는 동물",words={"eagle","bat","butterfly","parrot"}},
 {en="animal that lives in water",ko="물에 사는 동물",words={"dolphin","shark","octopus","seal"}},
 {en="animal that lives in a desert",ko="사막 동물",words={"camel","fennec fox","scorpion"}},
 {en="animal that lives in a jungle",ko="정글 동물",words={"jaguar","gorilla","monkey","toucan"}},
 {en="animal that lives in the Arctic",ko="북극 동물",words={"polar bear","Arctic fox","walrus"}},
 {en="nocturnal animal",ko="야행성 동물",words={"owl","bat","hedgehog","racoon"}},
 {en="dangerous animal",ko="위험한 동물",words={"crocodile","lion","shark","hippopotamus"}},
 {en="flying insect",ko="날아다니는 곤충",words={"bee","butterfly","dragonfly","mosquito"}},
 {en="yellow fruit",ko="노란 과일",words={"banana","lemon","pineapple","mango"}},
 {en="red fruit",ko="빨간 과일",words={"strawberry","cherry","apple","raspberry"}},
 {en="citrus fruit",ko="감귤류 과일",words={"lemon","lime","orange","grapefruit"}},
 {en="berry",ko="베리",words={"blueberry","strawberry","blackberry","raspberry"}},
 {en="root vegetable",ko="뿌리 채소",words={"carrot","radish","beetroot","turnip"}},
 {en="green vegetable",ko="녹색 채소",words={"broccoli","spinach","kale","lettuce"}},
 {en="soccer club",ko="축구 클럽",words={"Real Madrid","Barcelona","Manchester City","Bayern Munich"}},
 {en="baseball team",ko="야구 팀",words={"New York Yankees","Los Angeles Dodgers","Boston Red Sox","KIA Tigers"}},
 {en="NBA team",ko="NBA 팀",words={"Los Angeles Lakers","Boston Celtics","Golden State Warriors","Chicago Bulls"}},
 {en="football stadium",ko="축구 경기장",words={"Wembley Stadium","Camp Nou","Santiago Bernabeu","Old Trafford"}},
 {en="football position",ko="축구 포지션",words={"goalkeeper","striker","defender","midfielder"}},
 {en="basketball position",ko="농구 포지션",words={"point guard","shooting guard","center","power forward"}},
 {en="Olympic athlete",ko="올림픽 선수",words={"Usain Bolt","Simone Biles","Michael Phelps","Kim Yuna"}},
 {en="golfer",ko="골프 선수",words={"Tiger Woods","Rory McIlroy","Park In-bee","Lydia Ko"}},
 {en="swimmer",ko="수영 선수",words={"Michael Phelps","Katie Ledecky","Park Tae-hwan","Caeleb Dressel"}},
 {en="racing driver",ko="레이싱 선수",words={"Lewis Hamilton","Max Verstappen","Michael Schumacher","Ayrton Senna"}},
 {en="boxer",ko="복싱 선수",words={"Muhammad Ali","Mike Tyson","Manny Pacquiao","Floyd Mayweather"}},
 {en="baseball player",ko="야구 선수",words={"Shohei Ohtani","Aaron Judge","Ryu Hyun-jin","Ichiro Suzuki"}},
 {en="volleyball player",ko="배구 선수",words={"Kim Yeon-koung","Zhu Ting","Karch Kiraly","Paola Egonu"}},
 {en="badminton player",ko="배드민턴 선수",words={"An Se-young","Lee Chong Wei","Lin Dan","Viktor Axelsen"}},
 {en="K-pop group",ko="케이팝 그룹",words={"BTS","BLACKPINK","TWICE","SEVENTEEN","NewJeans"}},
 {en="K-pop singer",ko="케이팝 가수",words={"IU","Taeyeon","Jungkook","G-Dragon"}},
 {en="pop singer",ko="팝 가수",words={"Taylor Swift","Ariana Grande","Ed Sheeran","Bruno Mars"}},
 {en="rapper",ko="래퍼",words={"Eminem","Drake","Kendrick Lamar","Jay-Z"}},
 {en="film franchise",ko="영화 시리즈",words={"Star Wars","Harry Potter","The Avengers","Jurassic Park"}},
 {en="Disney character",ko="디즈니 캐릭터",words={"Mickey Mouse","Donald Duck","Elsa","Simba"}},
 {en="Marvel character",ko="마블 캐릭터",words={"Iron Man","Spider-Man","Thor","Black Panther"}},
 {en="DC character",ko="DC 캐릭터",words={"Batman","Superman","Wonder Woman","The Flash"}},
 {en="anime character",ko="애니메이션 캐릭터",words={"Naruto","Luffy","Goku","Sailor Moon"}},
 {en="Nintendo character",ko="닌텐도 캐릭터",words={"Mario","Luigi","Kirby","Link"}},
 {en="video game protagonist",ko="게임 주인공",words={"Mario","Lara Croft","Sonic","Link"}},
 {en="superhero movie",ko="슈퍼히어로 영화",words={"The Avengers","Black Panther","The Dark Knight","Spider-Man"}},
 {en="horror movie",ko="공포 영화",words={"The Conjuring","Scream","The Ring","Get Out"}},
 {en="comedy movie",ko="코미디 영화",words={"Home Alone","The Mask","Mean Girls","The Hangover"}},
 {en="science fiction movie",ko="SF 영화",words={"Interstellar","The Matrix","Avatar","Dune"}},
 {en="animated series",ko="애니메이션 시리즈",words={"The Simpsons","SpongeBob SquarePants","Adventure Time","Avatar: The Last Airbender"}},
 {en="fairy tale character",ko="동화 등장인물",words={"Cinderella","Snow White","Pinocchio","Rapunzel"}},
 {en="Greek god",ko="그리스 신",words={"Zeus","Athena","Poseidon","Apollo"}},
 {en="Egyptian god",ko="이집트 신",words={"Ra","Anubis","Isis","Osiris"}},
 {en="art museum",ko="미술관",words={"Louvre Museum","MoMA","Prado Museum","Uffizi Gallery"}},
 {en="historical monument",ko="역사 유적",words={"Colosseum","Taj Mahal","Great Wall of China","Machu Picchu"}},
 {en="space agency",ko="우주 기관",words={"NASA","ESA","JAXA","ISRO"}},
 {en="spacecraft",ko="우주선",words={"Apollo 11","Voyager 1","Space Shuttle","Orion"}},
 {en="planetary moon",ko="행성의 위성",words={"Europa","Titan","Ganymede","Phobos"}},
 {en="dwarf planet",ko="왜행성",words={"Pluto","Ceres","Eris","Haumea"}},
 {en="galaxy",ko="은하",words={"Milky Way","Andromeda Galaxy","Triangulum Galaxy"}},
 {en="scientific discovery",ko="과학적 발견",words={"gravity","penicillin","radioactivity","DNA structure"}},
 {en="invention",ko="발명품",words={"telephone","light bulb","airplane","printing press"}},
 {en="renewable energy",ko="재생 에너지",words={"solar power","wind power","hydropower","geothermal energy"}},
 {en="natural resource",ko="천연 자원",words={"water","coal","natural gas","timber"}},
 {en="precious metal",ko="귀금속",words={"gold","silver","platinum","palladium"}},
 {en="noble gas",ko="비활성 기체",words={"helium","neon","argon","xenon"}},
 {en="vitamin",ko="비타민",words={"vitamin A","vitamin B12","vitamin C","vitamin D"}},
 {en="human organ",ko="인체 장기",words={"heart","liver","lung","kidney"}},
 {en="bone",ko="뼈",words={"skull","femur","rib","spine"}},
 {en="sense",ko="감각",words={"sight","hearing","smell","taste","touch"}},
 {en="emotion",ko="감정",words={"joy","sadness","anger","fear","surprise"}},
 {en="zoo animal",ko="동물원 동물",words={"lion","giraffe","elephant","penguin"}},
 {en="rainforest animal",ko="열대우림 동물",words={"jaguar","sloth","toucan","gorilla"}},
 {en="savanna animal",ko="사바나 동물",words={"lion","zebra","giraffe","elephant"}},
 {en="deep sea animal",ko="심해 동물",words={"anglerfish","giant squid","goblin shark","vampire squid"}},
 {en="endangered animal",ko="멸종 위기 동물",words={"tiger","orangutan","sea turtle","giant panda"}},
 {en="pollinator",ko="꽃가루 매개 동물",words={"bee","butterfly","hummingbird","bat"}},
 {en="bird of prey",ko="맹금류",words={"eagle","hawk","falcon","owl"}},
 {en="flightless bird",ko="날지 못하는 새",words={"penguin","ostrich","emu","kiwi"}},
 {en="shark species",ko="상어 종류",words={"great white shark","hammerhead shark","whale shark","tiger shark"}},
 {en="whale species",ko="고래 종류",words={"blue whale","humpback whale","sperm whale","orca"}},
 {en="monkey species",ko="원숭이 종류",words={"capuchin","macaque","howler monkey","baboon"}},
 {en="bear species",ko="곰 종류",words={"polar bear","brown bear","black bear","giant panda"}},
 {en="big cat",ko="대형 고양잇과 동물",words={"lion","tiger","leopard","jaguar"}},
 {en="farm crop",ko="농작물",words={"wheat","rice","corn","potato"}},
 {en="grain",ko="곡물",words={"rice","wheat","oats","barley"}},
 {en="tropical fruit",ko="열대 과일",words={"mango","papaya","pineapple","dragon fruit"}},
 {en="stone fruit",ko="핵과일",words={"peach","plum","cherry","apricot"}},
 {en="melon",ko="멜론",words={"watermelon","cantaloupe","honeydew melon"}},
 {en="leafy vegetable",ko="잎채소",words={"spinach","lettuce","kale","cabbage"}},
 {en="legume",ko="콩과 작물",words={"lentil","chickpea","soybean","pea"}},
 {en="seafood dish",ko="해산물 요리",words={"sushi","fish and chips","paella","ceviche"}},
 {en="rice dish",ko="쌀 요리",words={"bibimbap","risotto","paella","fried rice"}},
 {en="egg dish",ko="달걀 요리",words={"omelette","scrambled eggs","egg benedict","frittata"}},
 {en="potato dish",ko="감자 요리",words={"mashed potatoes","french fries","hash browns","potato salad"}},
 {en="chocolate dessert",ko="초콜릿 디저트",words={"brownie","chocolate cake","chocolate mousse","chocolate ice cream"}},
 {en="Korean dessert",ko="한국 디저트",words={"bingsu","hotteok","yakgwa","songpyeon"}},
 {en="Japanese dessert",ko="일본 디저트",words={"mochi","dorayaki","taiyaki","daifuku"}},
 {en="French dessert",ko="프랑스 디저트",words={"macaron","crepe","eclair","madeleine"}},
 {en="Italian dessert",ko="이탈리아 디저트",words={"tiramisu","gelato","cannoli","panna cotta"}},
 {en="Indian food",ko="인도 음식",words={"biryani","samosa","naan","butter chicken"}},
 {en="Thai food",ko="태국 음식",words={"pad thai","tom yum","green curry","mango sticky rice"}},
 {en="Vietnamese food",ko="베트남 음식",words={"pho","banh mi","spring rolls","bun cha"}},
 {en="Spanish food",ko="스페인 음식",words={"paella","gazpacho","churros","tortilla espanola"}},
 {en="Greek food",ko="그리스 음식",words={"gyros","moussaka","souvlaki","Greek salad"}},
 {en="Turkish food",ko="튀르키예 음식",words={"kebab","baklava","pide","menemen"}},
 {en="American food",ko="미국 음식",words={"hamburger","hot dog","mac and cheese","barbecue ribs"}},
 {en="Brazilian food",ko="브라질 음식",words={"feijoada","pao de queijo","brigadeiro","churrasco"}},
 {en="Middle Eastern food",ko="중동 음식",words={"hummus","falafel","shawarma","tabbouleh"}},
 {en="African food",ko="아프리카 음식",words={"jollof rice","injera","couscous","fufu"}},
 {en="European capital",ko="유럽 수도",words={"Paris","London","Berlin","Rome","Madrid"}},
 {en="Asian capital",ko="아시아 수도",words={"Seoul","Tokyo","Beijing","Bangkok","Hanoi"}},
 {en="African capital",ko="아프리카 수도",words={"Cairo","Nairobi","Accra","Rabat","Pretoria"}},
 {en="South American capital",ko="남미 수도",words={"Brasilia","Buenos Aires","Lima","Bogota","Santiago"}},
 {en="European city",ko="유럽 도시",words={"Paris","Rome","Barcelona","Amsterdam","Prague"}},
 {en="Asian city",ko="아시아 도시",words={"Seoul","Tokyo","Shanghai","Bangkok","Singapore"}},
 {en="African city",ko="아프리카 도시",words={"Cairo","Lagos","Nairobi","Cape Town","Casablanca"}},
 {en="North American city",ko="북미 도시",words={"New York","Toronto","Los Angeles","Vancouver","Mexico City"}},
 {en="South American city",ko="남미 도시",words={"Sao Paulo","Buenos Aires","Lima","Bogota","Rio de Janeiro"}},
 {en="European river",ko="유럽 강",words={"Danube","Rhine","Seine","Thames","Volga"}},
 {en="Asian river",ko="아시아 강",words={"Yangtze","Ganges","Mekong","Indus","Han River"}},
 {en="African river",ko="아프리카 강",words={"Nile","Congo","Niger","Zambezi"}},
 {en="North American river",ko="북미 강",words={"Mississippi","Colorado","Rio Grande","Yukon"}},
 {en="South American river",ko="남미 강",words={"Amazon","Orinoco","Parana","Magdalena"}},
 {en="European mountain",ko="유럽 산",words={"Mont Blanc","Matterhorn","Ben Nevis","Mount Elbrus"}},
 {en="Asian mountain",ko="아시아 산",words={"Mount Everest","Mount Fuji","K2","Mount Halla"}},
 {en="African mountain",ko="아프리카 산",words={"Kilimanjaro","Mount Kenya","Mount Toubkal"}},
 {en="volcanic island",ko="화산섬",words={"Iceland","Jeju Island","Santorini","Hawaii"}},
 {en="tropical island",ko="열대섬",words={"Bali","Phuket","Maldives","Fiji"}},
 {en="national flag color",ko="국기 색",words={"red","blue","white","green","yellow"}},
 {en="European language",ko="유럽 언어",words={"English","French","German","Italian","Spanish"}},
 {en="Asian language",ko="아시아 언어",words={"Korean","Japanese","Chinese","Hindi","Thai"}},
 {en="computer company",ko="컴퓨터 회사",words={"Apple","Dell","Lenovo","HP","Asus"}},
 {en="phone app",ko="휴대전화 앱",words={"YouTube","Instagram","WhatsApp","Spotify"}},
 {en="photo editing app",ko="사진 편집 앱",words={"Photoshop","Lightroom","Snapseed","Canva"}},
 {en="video editing app",ko="영상 편집 앱",words={"CapCut","Premiere Pro","DaVinci Resolve","iMovie"}},
 {en="music streaming app",ko="음악 스트리밍 앱",words={"Spotify","Apple Music","YouTube Music","Melon"}},
 {en="online shopping site",ko="온라인 쇼핑 사이트",words={"Amazon","eBay","Coupang","AliExpress"}},
 {en="gaming platform",ko="게임 플랫폼",words={"Steam","Roblox","PlayStation Network","Xbox"}},
 {en="coding tool",ko="코딩 도구",words={"Visual Studio Code","Git","Python","IntelliJ IDEA"}},
 {en="database",ko="데이터베이스",words={"SQLite","PostgreSQL","MySQL","MongoDB"}},
 {en="internet protocol",ko="인터넷 프로토콜",words={"HTTP","HTTPS","TCP","DNS"}},
 {en="web technology",ko="웹 기술",words={"HTML","CSS","JavaScript","WebAssembly"}},
 {en="computer storage",ko="컴퓨터 저장 장치",words={"SSD","hard drive","USB flash drive","memory card"}},
 {en="robot",ko="로봇",words={"Roomba","ASIMO","Spot","Pepper"}},
 {en="electric car",ko="전기 자동차",words={"Tesla Model 3","Hyundai Ioniq 5","Kia EV6","Nissan Leaf"}},
 {en="car model",ko="자동차 모델",words={"Toyota Corolla","Honda Civic","Hyundai Sonata","Ford Mustang"}},
 {en="luxury car brand",ko="고급 자동차 브랜드",words={"Rolls-Royce","Bentley","Ferrari","Lamborghini"}},
 {en="motorcycle brand",ko="오토바이 브랜드",words={"Honda","Yamaha","Ducati","Harley-Davidson"}},
 {en="airplane model",ko="비행기 모델",words={"Boeing 747","Airbus A380","Boeing 787","Airbus A350"}},
 {en="public transport",ko="대중교통",words={"bus","subway","train","tram","ferry"}},
 {en="water vehicle",ko="수상 교통수단",words={"boat","ship","ferry","submarine","kayak"}},
 {en="emergency vehicle",ko="긴급 차량",words={"ambulance","fire truck","police car","rescue helicopter"}},
 {en="construction vehicle",ko="건설 차량",words={"excavator","bulldozer","crane","dump truck"}},
 {en="winter clothing",ko="겨울옷",words={"coat","scarf","gloves","sweater","beanie"}},
 {en="summer clothing",ko="여름옷",words={"shorts","T-shirt","sandals","sunglasses"}},
 {en="formal clothing",ko="정장 옷",words={"suit","dress shirt","blazer","tie"}},
 {en="sports clothing",ko="운동복",words={"jersey","sneakers","tracksuit","shorts"}},
 {en="fashion accessory",ko="패션 액세서리",words={"watch","belt","scarf","sunglasses"}},
 {en="jewelry",ko="장신구",words={"ring","necklace","bracelet","earrings"}},
 {en="handbag brand",ko="가방 브랜드",words={"Louis Vuitton","Gucci","Chanel","Prada"}},
 {en="cosmetics brand",ko="화장품 브랜드",words={"L'Oreal","Maybelline","MAC","Innisfree"}},
 {en="skincare product",ko="피부 관리 제품",words={"cleanser","moisturizer","sunscreen","serum"}},
 {en="makeup product",ko="화장품",words={"lipstick","mascara","foundation","blush"}},
 {en="baby item",ko="아기 용품",words={"stroller","diaper","pacifier","baby bottle"}},
 {en="birthday item",ko="생일 물건",words={"cake","balloon","candle","gift"}},
 {en="wedding item",ko="결혼식 물건",words={"ring","bouquet","wedding cake","veil"}},
 {en="beach item",ko="해변 물건",words={"sunscreen","towel","umbrella","swimsuit"}},
 {en="hospital worker",ko="병원 직업",words={"doctor","nurse","pharmacist","surgeon"}},
 {en="school worker",ko="학교 직업",words={"teacher","principal","librarian","counselor"}},
 {en="restaurant worker",ko="식당 직업",words={"chef","waiter","host","dishwasher"}},
 {en="airport worker",ko="공항 직업",words={"pilot","flight attendant","air traffic controller","security officer"}},
 {en="emergency worker",ko="응급 구조 직업",words={"paramedic","firefighter","doctor","rescue worker"}},
 {en="artistic profession",ko="예술 직업",words={"painter","sculptor","illustrator","photographer"}},
 {en="music profession",ko="음악 직업",words={"singer","composer","conductor","producer"}},
 {en="technology profession",ko="기술 직업",words={"programmer","engineer","data scientist","designer"}},
 {en="legal profession",ko="법률 직업",words={"lawyer","judge","prosecutor","paralegal"}},
 {en="sports profession",ko="스포츠 직업",words={"athlete","coach","referee","trainer"}},
 {en="YouTuber",ko="유튜버",words={"MrBeast","PewDiePie","Markiplier","Jacksepticeye","Mark Rober","DanTDM","Dream","Unspeakable","Ryan Trahan","Zach King","Logan Paul","Ludwig"}},
 {en="streamer",ko="스트리머",words={"Ninja","Pokimane","IShowSpeed","Kai Cenat"}},
 {en="podcast",ko="팟캐스트",words={"The Daily","Serial","The Joe Rogan Experience"}},
 {en="news website",ko="뉴스 사이트",words={"BBC News","CNN","Reuters","The Guardian"}},
 {en="newspaper",ko="신문",words={"The New York Times","The Guardian","The Washington Post"}},
 {en="magazine",ko="잡지",words={"Time","National Geographic","Vogue","Forbes"}},
 {en="comic strip",ko="만화 연재물",words={"Peanuts","Garfield","Calvin and Hobbes"}},
 {en="manga",ko="일본 만화",words={"One Piece","Naruto","Dragon Ball","Death Note"}},
 {en="webtoon",ko="웹툰",words={"Solo Leveling","Tower of God","True Beauty"}},
 {en="children's book",ko="어린이 책",words={"The Very Hungry Caterpillar","The Gruffalo","Goodnight Moon"}},
 {en="fantasy novel",ko="판타지 소설",words={"The Hobbit","Harry Potter","The Lord of the Rings"}},
 {en="mystery novel",ko="추리 소설",words={"Murder on the Orient Express","The Hound of the Baskervilles"}},
 {en="science fiction novel",ko="SF 소설",words={"Dune","The Martian","Foundation"}},
 {en="classic novel",ko="고전 소설",words={"Pride and Prejudice","Moby-Dick","Jane Eyre"}},
 {en="playwright",ko="극작가",words={"William Shakespeare","Arthur Miller","Anton Chekhov"}},
 {en="painter",ko="화가",words={"Vincent van Gogh","Pablo Picasso","Claude Monet"}},
 {en="sculptor",ko="조각가",words={"Michelangelo","Auguste Rodin","Donatello"}},
 {en="photographer",ko="사진가",words={"Ansel Adams","Dorothea Lange","Steve McCurry"}},
 {en="composer",ko="작곡가",words={"Beethoven","Mozart","Bach","Chopin"}},
 {en="classical music piece",ko="클래식 곡",words={"Fur Elise","Moonlight Sonata","The Four Seasons"}},
 {en="opera",ko="오페라",words={"Carmen","The Magic Flute","La Traviata"}},
 {en="ballet",ko="발레",words={"Swan Lake","The Nutcracker","Giselle"}},
 {en="musical",ko="뮤지컬",words={"Hamilton","Wicked","The Lion King"}},
 {en="jazz musician",ko="재즈 음악가",words={"Miles Davis","Louis Armstrong","Ella Fitzgerald"}},
 {en="rock band",ko="록 밴드",words={"Queen","The Beatles","Coldplay","Nirvana"}},
 {en="hip hop artist",ko="힙합 아티스트",words={"Kendrick Lamar","Eminem","Drake"}},
 {en="country singer",ko="컨트리 가수",words={"Dolly Parton","Johnny Cash","Taylor Swift"}},
 {en="DJ",ko="디제이",words={"David Guetta","Calvin Harris","Martin Garrix"}},
 {en="movie soundtrack",ko="영화 사운드트랙",words={"Star Wars","Titanic","The Lion King"}},
 {en="film award",ko="영화상",words={"Academy Award","Golden Globe","BAFTA"}},
 {en="music award",ko="음악상",words={"Grammy Award","Billboard Music Award","MTV Video Music Award"}},
 {en="literary award",ko="문학상",words={"Nobel Prize in Literature","Booker Prize","Pulitzer Prize"}},
 {en="television network",ko="방송사",words={"BBC","NBC","KBS","ABC"}},
 {en="reality show",ko="리얼리티 프로그램",words={"Survivor","The Voice","MasterChef"}},
 {en="cooking show",ko="요리 프로그램",words={"MasterChef","Hell's Kitchen","The Great British Bake Off"}},
 {en="animated film studio",ko="애니메이션 제작사",words={"Pixar","DreamWorks Animation","Studio Ghibli"}},
 {en="animation character",ko="애니메이션 인물",words={"SpongeBob","Scooby-Doo","Tom","Jerry"}},
 {en="fictional detective",ko="가상의 탐정",words={"Sherlock Holmes","Hercule Poirot","Nancy Drew"}},
 {en="fictional wizard",ko="가상의 마법사",words={"Harry Potter","Gandalf","Dumbledore"}},
 {en="fictional villain",ko="가상의 악당",words={"Darth Vader","Voldemort","Joker"}},
 {en="fairy tale villain",ko="동화 속 악당",words={"Evil Queen","Big Bad Wolf","Captain Hook"}},
 {en="Greek hero",ko="그리스 신화 영웅",words={"Heracles","Perseus","Achilles"}},
 {en="Norse god",ko="북유럽 신",words={"Thor","Odin","Loki","Freyja"}},
 {en="mythical monster",ko="신화 속 괴물",words={"Medusa","Minotaur","Kraken"}},
 {en="legendary animal",ko="전설 속 동물",words={"unicorn","phoenix","dragon"}},
 {en="video game villain",ko="게임 속 악당",words={"Bowser","Dr. Eggman","Ganondorf"}},
 {en="video game weapon",ko="게임 속 무기",words={"Master Sword","Buster Sword","Energy Sword"}},
 {en="arcade game",ko="오락실 게임",words={"Pac-Man","Space Invaders","Street Fighter"}},
 {en="racing game",ko="레이싱 게임",words={"Mario Kart","Forza Horizon","Gran Turismo"}},
 {en="fighting game",ko="격투 게임",words={"Tekken","Street Fighter","Mortal Kombat"}},
 {en="simulation game",ko="시뮬레이션 게임",words={"The Sims","Cities: Skylines","Microsoft Flight Simulator"}},
 {en="strategy game",ko="전략 게임",words={"StarCraft","Civilization","Age of Empires"}},
 {en="role-playing game",ko="롤플레잉 게임",words={"Final Fantasy","Skyrim","Baldur's Gate 3"}},
 {en="platform game",ko="플랫폼 게임",words={"Super Mario Bros.","Sonic the Hedgehog","Celeste"}},
 {en="horror game",ko="공포 게임",words={"Resident Evil","Five Nights at Freddy's","Silent Hill"}},
 {en="sports video game",ko="스포츠 게임",words={"EA Sports FC","NBA 2K","Wii Sports"}},
 {en="rhythm game",ko="리듬 게임",words={"Just Dance","Beat Saber","Osu!"}},
 {en="mobile puzzle game",ko="모바일 퍼즐 게임",words={"Candy Crush Saga","Monument Valley","2048"}},
 {en="video game mascot",ko="게임 마스코트",words={"Mario","Sonic","Kirby","Pikachu"}},
 {en="handheld game console",ko="휴대용 게임기",words={"Nintendo Switch","Game Boy","PlayStation Portable"}},
 {en="retro game console",ko="고전 게임기",words={"NES","Super Nintendo","Sega Genesis"}},
 {en="virtual reality headset",ko="가상현실 기기",words={"Meta Quest","PlayStation VR","HTC Vive"}},
 {en="smartwatch",ko="스마트워치",words={"Apple Watch","Galaxy Watch","Fitbit Versa"}},
 {en="tablet computer",ko="태블릿 컴퓨터",words={"iPad","Galaxy Tab","Surface Pro"}},
 {en="laptop brand",ko="노트북 브랜드",words={"Lenovo","Dell","HP","Asus"}},
 {en="printer brand",ko="프린터 브랜드",words={"HP","Canon","Epson","Brother"}},
 {en="chip company",ko="반도체 회사",words={"Intel","AMD","Nvidia","Qualcomm"}},
 {en="cloud service",ko="클라우드 서비스",words={"Google Drive","Dropbox","OneDrive","iCloud"}},
 {en="email service",ko="이메일 서비스",words={"Gmail","Outlook","Yahoo Mail"}},
 {en="map app",ko="지도 앱",words={"Google Maps","Apple Maps","Naver Map"}},
 {en="payment app",ko="결제 앱",words={"PayPal","Apple Pay","Google Pay","Kakao Pay"}},
 {en="food delivery app",ko="음식 배달 앱",words={"Uber Eats","DoorDash","Baemin"}},
 {en="ride-hailing app",ko="차량 호출 앱",words={"Uber","Lyft","Kakao T"}},
 {en="online marketplace",ko="온라인 장터",words={"eBay","Etsy","Amazon","Coupang"}},
 {en="educational website",ko="교육 사이트",words={"Khan Academy","Duolingo","Coursera"}},
 {en="video sharing site",ko="영상 사이트",words={"YouTube","Vimeo","TikTok"}},
 {en="chat app",ko="채팅 앱",words={"KakaoTalk","WhatsApp","Telegram","Discord"}},
 {en="productivity app",ko="생산성 앱",words={"Notion","Evernote","Trello","Todoist"}},
 {en="spreadsheet program",ko="스프레드시트 프로그램",words={"Microsoft Excel","Google Sheets","LibreOffice Calc"}},
 {en="presentation program",ko="프레젠테이션 프로그램",words={"PowerPoint","Google Slides","Keynote"}},
 {en="word processor",ko="문서 작성 프로그램",words={"Microsoft Word","Google Docs","Pages"}},
 {en="web browser company",ko="브라우저 회사",words={"Google","Mozilla","Apple","Microsoft"}},
 {en="computer operating system",ko="컴퓨터 운영체제",words={"Windows","macOS","Linux"}},
 {en="mobile operating system",ko="모바일 운영체제",words={"Android","iOS"}},
 {en="open source software",ko="오픈소스 소프트웨어",words={"Firefox","Blender","GIMP","VLC"}},
 {en="file compression format",ko="압축 파일 형식",words={"ZIP","RAR","7z","TAR"}},
 {en="image file format",ko="이미지 파일 형식",words={"PNG","JPEG","GIF","WebP"}},
 {en="audio file format",ko="오디오 파일 형식",words={"MP3","WAV","FLAC","AAC"}},
 {en="video file format",ko="동영상 파일 형식",words={"MP4","AVI","MOV","MKV"}},
 {en="programming framework",ko="프로그래밍 프레임워크",words={"React","Django","Angular","Vue"}},
 {en="search engine company",ko="검색 엔진 회사",words={"Google","Microsoft","Naver"}},
 {en="artificial intelligence tool",ko="인공지능 도구",words={"ChatGPT","Claude","Gemini","Copilot"}},
 {en="computer input device",ko="컴퓨터 입력 장치",words={"keyboard","mouse","microphone","scanner"}},
 {en="computer output device",ko="컴퓨터 출력 장치",words={"monitor","printer","speaker","projector"}},
 {en="network device",ko="네트워크 장치",words={"router","modem","switch","access point"}},
 {en="camera type",ko="카메라 종류",words={"DSLR","mirrorless camera","instant camera","action camera"}},
 {en="photography equipment",ko="사진 촬영 장비",words={"tripod","flash","camera lens","reflector"}},
 {en="kitchen utensil",ko="주방 도구",words={"spatula","whisk","ladle","tongs"}},
 {en="cooking appliance",ko="조리 가전",words={"oven","microwave","air fryer","rice cooker"}},
 {en="baking tool",ko="제빵 도구",words={"rolling pin","measuring cup","mixing bowl","oven mitt"}},
 {en="bathroom fixture",ko="욕실 설비",words={"sink","toilet","bathtub","shower"}},
 {en="cleaning tool",ko="청소 도구",words={"broom","mop","vacuum cleaner","duster"}},
 {en="laundry item",ko="세탁 용품",words={"detergent","fabric softener","laundry basket","hanger"}},
 {en="sewing tool",ko="바느질 도구",words={"needle","thread","thimble","scissors"}},
 {en="stationery brand",ko="문구 브랜드",words={"Pilot","Bic","Sharpie","Faber-Castell"}},
 {en="art supply",ko="미술 재료",words={"paintbrush","watercolor","canvas","crayon"}},
 {en="craft material",ko="공예 재료",words={"glue","paper","felt","clay"}},
 {en="musical equipment",ko="음악 장비",words={"microphone","amplifier","mixing console","headphones"}},
 {en="recording equipment",ko="녹음 장비",words={"microphone","audio interface","pop filter"}},
 {en="laboratory equipment",ko="실험실 장비",words={"microscope","beaker","test tube","pipette"}},
 {en="astronomy equipment",ko="천문 관측 장비",words={"telescope","star chart","binoculars"}},
 {en="medical specialist",ko="의료 전문직",words={"cardiologist","dentist","dermatologist","pediatrician"}},
 {en="healthcare facility",ko="의료 시설",words={"hospital","clinic","pharmacy","urgent care"}},
 {en="first aid supply",ko="구급 용품",words={"bandage","gauze","antiseptic","ice pack"}},
 {en="exercise equipment",ko="운동 기구",words={"dumbbell","treadmill","exercise bike","resistance band"}},
 {en="gymnastics apparatus",ko="체조 기구",words={"balance beam","uneven bars","pommel horse"}},
 {en="athletics event",ko="육상 종목",words={"100 metres","marathon","long jump","high jump"}},
 {en="swimming event",ko="수영 종목",words={"freestyle","backstroke","butterfly","breaststroke"}},
 {en="track cycling event",ko="트랙 사이클 종목",words={"sprint","keirin","team pursuit"}},
 {en="water sports equipment",ko="수상 스포츠 장비",words={"surfboard","kayak","paddleboard","life jacket"}},
 {en="winter sports equipment",ko="겨울 스포츠 장비",words={"skis","snowboard","skates","sled"}},
 {en="ball game equipment",ko="구기 종목 장비",words={"football","basketball","volleyball","baseball"}},
 {en="racket sports equipment",ko="라켓 스포츠 장비",words={"tennis racket","badminton racket","table tennis paddle"}},
 {en="martial art",ko="무술",words={"judo","taekwondo","karate","jiu-jitsu"}},
 {en="martial arts equipment",ko="무술 장비",words={"boxing gloves","mouthguard","headgear","gi"}},
 {en="Olympic host city",ko="올림픽 개최 도시",words={"Paris","Tokyo","London","Beijing"}},
 {en="World Cup country",ko="월드컵 개최 국가",words={"Qatar","Brazil","South Africa","Germany"}},
 {en="football league",ko="축구 리그",words={"Premier League","La Liga","Bundesliga","Serie A"}},
 {en="baseball league",ko="야구 리그",words={"MLB","KBO","NPB"}},
 {en="basketball league",ko="농구 리그",words={"NBA","WNBA","EuroLeague"}},
 {en="sports brand",ko="스포츠 브랜드",words={"Nike","Adidas","Puma","Under Armour"}},
 {en="sports trophy",ko="스포츠 트로피",words={"FIFA World Cup Trophy","Stanley Cup","Lombardi Trophy"}},
 {en="famous coach",ko="유명 감독",words={"Pep Guardiola","Jose Mourinho","Carlo Ancelotti"}},
 {en="football goalkeeper",ko="축구 골키퍼",words={"Manuel Neuer","Thibaut Courtois","Alisson Becker"}},
 {en="football defender",ko="축구 수비수",words={"Virgil van Dijk","Sergio Ramos","Kim Min-jae"}},
 {en="football midfielder",ko="축구 미드필더",words={"Kevin De Bruyne","Luka Modric","Jude Bellingham"}},
 {en="football striker",ko="축구 공격수",words={"Erling Haaland","Kylian Mbappe","Harry Kane"}},
 {en="NBA player",ko="NBA 선수",words={"LeBron James","Stephen Curry","Luka Doncic"}},
 {en="WNBA player",ko="WNBA 선수",words={"Caitlin Clark","A'ja Wilson","Breanna Stewart"}},
 {en="baseball pitcher",ko="야구 투수",words={"Shohei Ohtani","Clayton Kershaw","Ryu Hyun-jin"}},
 {en="baseball hitter",ko="야구 타자",words={"Aaron Judge","Mike Trout","Ichiro Suzuki"}},
 {en="tennis champion",ko="테니스 챔피언",words={"Novak Djokovic","Serena Williams","Rafael Nadal"}},
 {en="Olympic champion",ko="올림픽 우승 선수",words={"Usain Bolt","Michael Phelps","Simone Biles"}},
 {en="ice skating athlete",ko="빙상 선수",words={"Kim Yuna","Nathan Chen","Yuzuru Hanyu"}},
 {en="Formula One driver",ko="포뮬러 원 선수",words={"Lewis Hamilton","Max Verstappen","Fernando Alonso"}},
 {en="American football player",ko="미식축구 선수",words={"Tom Brady","Patrick Mahomes","Travis Kelce"}},
 {en="cricket player",ko="크리켓 선수",words={"Virat Kohli","Sachin Tendulkar","Ben Stokes"}},
 {en="rugby player",ko="럭비 선수",words={"Jonah Lomu","Dan Carter","Antoine Dupont"}},
 {en="mountaineer",ko="산악인",words={"Edmund Hillary","Tenzing Norgay","Reinhold Messner"}},
 {en="explorer",ko="탐험가",words={"Marco Polo","Roald Amundsen","Ibn Battuta"}},
 {en="astronaut",ko="우주비행사",words={"Neil Armstrong","Yuri Gagarin","Mae Jemison"}},
 {en="physicist",ko="물리학자",words={"Albert Einstein","Isaac Newton","Marie Curie"}},
 {en="chemist",ko="화학자",words={"Marie Curie","Dmitri Mendeleev","Linus Pauling"}},
 {en="biologist",ko="생물학자",words={"Charles Darwin","Jane Goodall","Gregor Mendel"}},
 {en="mathematician",ko="수학자",words={"Ada Lovelace","Alan Turing","Euclid"}},
 {en="inventor name",ko="발명가 이름",words={"Thomas Edison","Nikola Tesla","Alexander Graham Bell"}},
 {en="famous entrepreneur",ko="유명 기업가",words={"Steve Jobs","Bill Gates","Elon Musk"}},
 {en="world leader",ko="세계 지도자",words={"Nelson Mandela","Mahatma Gandhi","Winston Churchill"}},
 {en="ancient civilization",ko="고대 문명",words={"Ancient Egypt","Maya","Roman Empire","Indus Valley"}},
 {en="ancient city",ko="고대 도시",words={"Pompeii","Athens","Rome","Babylon"}},
 {en="ancient monument",ko="고대 유적",words={"Pyramids of Giza","Parthenon","Colosseum"}},
 {en="medieval castle",ko="중세 성",words={"Windsor Castle","Edinburgh Castle","Himeji Castle"}},
 {en="famous bridge",ko="유명한 다리",words={"Golden Gate Bridge","Tower Bridge","Brooklyn Bridge"}},
 {en="famous tower",ko="유명한 탑",words={"Eiffel Tower","Tokyo Tower","CN Tower"}},
 {en="famous palace",ko="유명한 궁전",words={"Buckingham Palace","Gyeongbokgung Palace","Versailles"}},
 {en="famous temple",ko="유명한 사원",words={"Angkor Wat","Kinkaku-ji","Borobudur"}},
 {en="religious building",ko="종교 건축물",words={"Notre-Dame Cathedral","Blue Mosque","St. Peter's Basilica"}},
 {en="UNESCO site",ko="유네스코 유산",words={"Machu Picchu","Taj Mahal","Petra","Great Wall of China"}},
 {en="world heritage city",ko="세계유산 도시",words={"Kyoto","Venice","Dubrovnik"}},
 {en="amusement park",ko="놀이공원",words={"Disneyland","Universal Studios","Everland"}},
 {en="zoo",ko="동물원",words={"San Diego Zoo","Singapore Zoo","London Zoo"}},
 {en="aquarium",ko="수족관",words={"Monterey Bay Aquarium","Georgia Aquarium","Osaka Aquarium Kaiyukan"}},
 {en="botanical garden",ko="식물원",words={"Kew Gardens","Singapore Botanic Gardens","Brooklyn Botanic Garden"}},
 {en="museum",ko="박물관",words={"Louvre Museum","British Museum","National Museum of Korea"}},
 {en="library",ko="도서관",words={"New York Public Library","Library of Congress","British Library"}},
 {en="university",ko="대학교",words={"Harvard University","Oxford University","Seoul National University"}},
 {en="school subject in science",ko="과학 과목",words={"biology","chemistry","physics","earth science"}},
 {en="school subject in arts",ko="예술 과목",words={"music","art","drama"}},
 {en="school subject in humanities",ko="인문 과목",words={"history","literature","philosophy"}},
 {en="mathematics topic",ko="수학 분야",words={"algebra","geometry","calculus","statistics"}},
 {en="science topic",ko="과학 분야",words={"astronomy","biology","physics","chemistry"}},
 {en="history era",ko="역사 시대",words={"Ancient history","Middle Ages","Renaissance"}},
 {en="foreign language",ko="외국어",words={"English","Spanish","French","Japanese"}},
 {en="language family",ko="어족",words={"Indo-European","Sino-Tibetan","Austronesian"}},
 {en="alphabet type",ko="문자 종류",words={"Latin alphabet","Greek alphabet","Cyrillic alphabet"}},
 {en="punctuation mark",ko="문장 부호",words={"comma","period","question mark","semicolon"}},
 {en="part of speech",ko="품사",words={"noun","verb","adjective","adverb"}},
 {en="book genre",ko="책 장르",words={"fantasy","mystery","science fiction","biography"}},
 {en="poetry form",ko="시 형식",words={"haiku","sonnet","limerick"}},
 {en="musical genre",ko="음악 장르",words={"rock","jazz","hip hop","classical"}},
 {en="visual art medium",ko="미술 매체",words={"oil paint","watercolor","charcoal","digital art"}},
 {en="photography genre",ko="사진 장르",words={"portrait","landscape","street photography","wildlife photography"}},
 {en="film genre",ko="영화 장르",words={"comedy","horror","science fiction","documentary"}},
 {en="TV genre",ko="TV 장르",words={"sitcom","drama","documentary","reality TV"}},
 {en="board game genre",ko="보드게임 장르",words={"strategy game","party game","word game","card game"}},
 {en="card suit",ko="카드 무늬",words={"hearts","diamonds","clubs","spades"}},
 {en="dice game",ko="주사위 게임",words={"Yahtzee","Ludo","Backgammon"}},
 {en="traditional game",ko="전통 놀이",words={"chess","go","marbles","hide and seek"}},
 {en="playground game",ko="놀이터 놀이",words={"tag","hopscotch","hide and seek","red light green light"}},
 {en="playground equipment",ko="놀이터 시설",words={"swing","slide","seesaw","monkey bars"}},
 {en="carnival game",ko="축제 게임",words={"ring toss","balloon darts","duck pond"}},
 {en="party game",ko="파티 게임",words={"charades","musical chairs","Pictionary"}},
 {en="winter activity",ko="겨울 활동",words={"skiing","sledding","ice skating","snowball fight"}},
 {en="summer activity",ko="여름 활동",words={"swimming","camping","surfing","hiking"}},
 {en="outdoor activity",ko="야외 활동",words={"hiking","cycling","fishing","picnicking"}},
 {en="indoor activity",ko="실내 활동",words={"reading","cooking","drawing","board games"}},
 {en="hobby",ko="취미",words={"reading","photography","gardening","gaming"}},
 {en="collection hobby",ko="수집 취미",words={"stamp collecting","coin collecting","card collecting"}},
 {en="creative hobby",ko="창작 취미",words={"painting","writing","knitting","pottery"}},
 {en="camping site item",ko="캠핑장 물건",words={"tent","campfire","sleeping bag","lantern"}},
 {en="hiking gear",ko="등산 장비",words={"backpack","hiking boots","map","water bottle"}},
 {en="fishing equipment",ko="낚시 도구",words={"fishing rod","hook","bait","fishing line"}},
 {en="travel destination",ko="여행지",words={"Paris","Bali","Tokyo","New York"}},
 {en="vacation activity",ko="휴가 활동",words={"sightseeing","swimming","hiking","shopping"}},
 {en="travel accommodation",ko="여행 숙소",words={"hotel","hostel","resort","guesthouse"}},
 {en="luggage item",ko="여행 가방 물품",words={"passport","clothes","charger","toothbrush"}},
 {en="airport facility",ko="공항 시설",words={"terminal","runway","gate","check-in counter"}},
 {en="train station facility",ko="기차역 시설",words={"platform","ticket office","waiting room"}},
 {en="road sign",ko="도로 표지판",words={"stop sign","speed limit sign","yield sign"}},
 {en="traffic signal color",ko="신호등 색",words={"red","yellow","green"}},
 {en="road vehicle",ko="도로 차량",words={"car","bus","truck","motorcycle"}},
 {en="rail vehicle",ko="철도 차량",words={"train","tram","subway","monorail"}},
 {en="sea transport",ko="해상 교통",words={"ship","ferry","boat","submarine"}},
 {en="air transport",ko="항공 교통",words={"airplane","helicopter","hot air balloon"}},
 {en="bicycle type",ko="자전거 종류",words={"road bike","mountain bike","BMX","folding bike"}},
 {en="boat type",ko="배 종류",words={"sailboat","ferry","yacht","canoe"}},
 {en="ship type",ko="선박 종류",words={"cargo ship","cruise ship","fishing vessel","destroyer"}},
 {en="cloud storage company",ko="클라우드 저장 회사",words={"Google","Microsoft","Dropbox","Apple"}},
 {en="energy source",ko="에너지원",words={"solar energy","wind energy","coal","natural gas"}},
 {en="fossil fuel",ko="화석 연료",words={"coal","oil","natural gas"}},
 {en="planet feature",ko="행성의 특징",words={"ring","crater","atmosphere","moon"}},
 {en="space object",ko="우주 천체",words={"star","planet","comet","asteroid"}},
 {en="solar system planet",ko="태양계 행성",words={"Mercury","Venus","Earth","Mars"}},
 {en="space telescope",ko="우주 망원경",words={"Hubble Space Telescope","James Webb Space Telescope","Kepler Space Telescope"}},
 {en="constellation in the zodiac",ko="황도 십이궁 별자리",words={"Aries","Taurus","Gemini","Leo"}},
 {en="meteorological instrument",ko="기상 관측 기구",words={"thermometer","barometer","anemometer","rain gauge"}},
 {en="weather warning",ko="기상 특보",words={"storm warning","flood warning","heat advisory"}},
 {en="climate zone",ko="기후대",words={"tropical","temperate","polar","arid"}},
 {en="forest type",ko="숲 종류",words={"rainforest","temperate forest","boreal forest"}},
 {en="biome",ko="생물 군계",words={"desert","savanna","tundra","rainforest"}},
 {en="ecosystem",ko="생태계",words={"forest","coral reef","wetland","desert"}},
 {en="marine habitat",ko="해양 서식지",words={"coral reef","kelp forest","deep sea"}},
 {en="freshwater habitat",ko="담수 서식지",words={"river","lake","pond","wetland"}},
 {en="mountain habitat",ko="산악 서식지",words={"alpine meadow","mountain forest","tundra"}},
 {en="flowering plant",ko="꽃 피는 식물",words={"rose","sunflower","tulip","orchid"}},
 {en="herb plant",ko="허브 식물",words={"basil","mint","rosemary","thyme"}},
 {en="fruit tree",ko="과일나무",words={"apple tree","orange tree","cherry tree","lemon tree"}},
 {en="conifer tree",ko="침엽수",words={"pine","fir","spruce","cedar"}},
 {en="deciduous tree",ko="낙엽수",words={"oak","maple","birch","elm"}},
 {en="houseplant",ko="실내 식물",words={"monstera","snake plant","pothos","aloe vera"}},
 {en="succulent plant",ko="다육식물",words={"aloe vera","jade plant","echeveria","cactus"}},
 {en="medicinal plant",ko="약용식물",words={"ginseng","ginger","aloe vera","lavender"}},
 {en="edible mushroom",ko="식용 버섯",words={"shiitake","button mushroom","oyster mushroom","enoki"}},
 {en="flower color",ko="꽃의 색",words={"red","pink","yellow","white"}},
 {en="butterfly species",ko="나비 종류",words={"monarch butterfly","swallowtail","blue morpho"}},
 {en="beetle species",ko="딱정벌레 종류",words={"ladybug","stag beetle","rhinoceros beetle"}},
 {en="ant species",ko="개미 종류",words={"fire ant","leafcutter ant","carpenter ant"}},
 {en="bee species",ko="벌 종류",words={"honey bee","bumblebee","carpenter bee"}},
 {en="spider species",ko="거미 종류",words={"tarantula","black widow","jumping spider"}},
 {en="frog species",ko="개구리 종류",words={"tree frog","bullfrog","poison dart frog"}},
 {en="snake species",ko="뱀 종류",words={"cobra","python","anaconda","viper"}},
 {en="lizard species",ko="도마뱀 종류",words={"gecko","iguana","chameleon","monitor lizard"}},
 {en="turtle species",ko="거북 종류",words={"sea turtle","box turtle","snapping turtle"}},
 {en="penguin species",ko="펭귄 종류",words={"emperor penguin","king penguin","adelie penguin"}},
 {en="parrot species",ko="앵무새 종류",words={"macaw","cockatoo","budgerigar"}},
 {en="horse breed",ko="말 품종",words={"Arabian horse","Thoroughbred","Clydesdale"}},
 {en="cattle breed",ko="소 품종",words={"Holstein","Angus","Hereford"}},
 {en="sheep breed",ko="양 품종",words={"Merino","Suffolk","Dorset"}},
 {en="chicken breed",ko="닭 품종",words={"Leghorn","Silkie","Rhode Island Red"}},
 {en="rabbit breed",ko="토끼 품종",words={"Holland Lop","Netherland Dwarf","Flemish Giant"}},
 {en="fish species",ko="물고기 종류",words={"salmon","trout","tuna","cod"}},
 {en="shellfish",ko="조개류",words={"clam","oyster","mussel","scallop"}},
 {en="crustacean",ko="갑각류",words={"crab","shrimp","lobster","crayfish"}},
 {en="cephalopod",ko="두족류",words={"octopus","squid","cuttlefish","nautilus"}},
 {en="coral",ko="산호",words={"brain coral","staghorn coral","soft coral"}},
 {en="seaweed",ko="해조류",words={"kelp","nori","wakame","sea lettuce"}},
 {en="pet bird",ko="애완 조류",words={"parakeet","canary","cockatiel"}},
 {en="pet fish",ko="애완 물고기",words={"goldfish","betta","guppy"}},
 {en="pet reptile",ko="애완 파충류",words={"gecko","bearded dragon","turtle"}},
 {en="pet mammal",ko="애완 포유류",words={"hamster","guinea pig","rabbit"}},
 {en="animal sound",ko="동물 소리",words={"bark","meow","moo","roar"}},
 {en="animal home",ko="동물의 집",words={"nest","burrow","den","hive"}},
 {en="animal group",ko="동물 무리",words={"herd","flock","pack","school"}},
 {en="animal body covering",ko="동물의 몸을 덮는 것",words={"fur","feathers","scales","shell"}},
 {en="animal camouflage",ko="위장하는 동물",words={"chameleon","octopus","stick insect"}},
 {en="animal migration",ko="이동하는 동물",words={"monarch butterfly","salmon","swallow"}},
 {en="animal that hibernates",ko="겨울잠 자는 동물",words={"bear","hedgehog","bat"}},
 {en="animal that lays eggs",ko="알을 낳는 동물",words={"chicken","turtle","frog","platypus"}},
 {en="animal with a shell",ko="껍데기 있는 동물",words={"turtle","snail","crab","clam"}},
 {en="animal with horns",ko="뿔 있는 동물",words={"rhinoceros","goat","antelope"}},
 {en="animal with a long neck",ko="목 긴 동물",words={"giraffe","ostrich","swan"}},
 {en="animal with a long tail",ko="꼬리 긴 동물",words={"kangaroo","monkey","lemur"}},
 {en="animal with a trunk",ko="코가 긴 동물",words={"elephant","tapir"}},
 {en="animal with wings",ko="날개 있는 동물",words={"bird","bat","butterfly"}},
 {en="animal with fins",ko="지느러미 있는 동물",words={"fish","dolphin","shark"}},
 {en="animal with claws",ko="발톱 있는 동물",words={"bear","cat","eagle"}},
 {en="animal with a beak",ko="부리 있는 동물",words={"duck","parrot","penguin"}},
 {en="animal that hops",ko="뛰어다니는 동물",words={"kangaroo","rabbit","frog"}},
 {en="animal that climbs trees",ko="나무 타는 동물",words={"squirrel","koala","monkey"}},
 {en="animal that swims",ko="헤엄치는 동물",words={"dolphin","otter","seal"}},
 {en="animal that flies",ko="나는 동물",words={"eagle","bat","butterfly"}},
 {en="animal that burrows",ko="땅굴 파는 동물",words={"mole","rabbit","meerkat"}},
 {en="animal that changes color",ko="색 바꾸는 동물",words={"chameleon","octopus","cuttlefish"}},
 {en="animal that glows",ko="빛나는 동물",words={"firefly","anglerfish","jellyfish"}},
 {en="animal that lives in groups",ko="무리 지어 사는 동물",words={"wolf","elephant","dolphin"}},
 {en="animal that lives alone",ko="혼자 사는 동물",words={"tiger","polar bear","leopard"}},
 {en="animal that eats plants",ko="초식동물",words={"cow","giraffe","elephant"}},
 {en="animal that eats meat",ko="육식동물",words={"lion","wolf","shark"}},
 {en="animal that eats both",ko="잡식동물",words={"bear","pig","human"}},
 {en="animal that builds a nest",ko="둥지 짓는 동물",words={"bird","wasp","sea turtle"}},
 {en="animal that builds dams",ko="댐을 짓는 동물",words={"beaver"}},
 {en="animal that makes honey",ko="꿀 만드는 동물",words={"honey bee"}},
 {en="animal that makes silk",ko="실을 만드는 동물",words={"silkworm","spider"}},
 {en="animal that pollinates flowers",ko="꽃가루 옮기는 동물",words={"bee","butterfly","hummingbird"}},
}
local used={}
local function normalize(s)
 return (tostring(s or ''):lower():gsub('%s+',''):gsub('[%p]',''))
end
for _,entry in ipairs(topics) do
 entry.keyEN=normalize(entry.en)
 local split=entry.ko:find('|',1,true)
 if split then
  entry.keyKO=normalize(entry.ko:sub(1,split-1))
  entry.keyKO2=normalize(entry.ko:sub(split+1))
 else
  entry.keyKO=normalize(entry.ko)
 end
end
-- 같은 일반 주제를 게임에서 사용하는 여러 문장 형태로 인식한다.
local questionBank={}
local questionCount=0
for _,entry in ipairs(topics) do
 for _,prompt in ipairs({
  'Name a '..entry.en,'Name one '..entry.en,
  'Give me an example of '..entry.en,'Tell me a '..entry.en,
  'Say a '..entry.en,'List a '..entry.en,
  entry.ko..' 이름',' '..entry.ko..' 하나 말하기'
 }) do
  local key=normalize(prompt)
  if not questionBank[key] then questionBank[key]=entry;questionCount=questionCount+1 end
 end
end
local function screenHeight()
 local camera=workspace.CurrentCamera
 return camera and camera.ViewportSize.Y or 720
end
-- 영어 원문과 Roblox 자동 번역으로 표시되는 한국어를 모두 인식한다.
local function topicFor(q)
 local clean=normalize(q)
 if questionBank[clean] then return questionBank[clean] end
 local best,score=nil,0
 for _,entry in ipairs(topics) do
  if clean:find(entry.keyEN,1,true) and #entry.keyEN>score then
   best,score=entry,#entry.keyEN
  end
  if entry.keyKO~='' and clean:find(entry.keyKO,1,true)
     and (not entry.keyKO2 or clean:find(entry.keyKO2,1,true)) then
   local koreanScore=#entry.keyKO+(entry.keyKO2 and #entry.keyKO2 or 0)
   if koreanScore>score then best,score=entry,koreanScore end
  end
 end
 return best
end
local function question()
 local best,bestScore=nil,-1
 for _,obj in ipairs(gui:GetDescendants()) do
  if (obj:IsA('TextLabel') or obj:IsA('TextButton')) and obj.Visible then
   local text=obj.Text
   if type(text)=='string' and #text<180 and #text>4 then
    local lower=text:lower()
    local phrase=lower:find('name ',1,true) or lower:find('say ',1,true)
       or lower:find('tell me ',1,true) or lower:find('give me ',1,true)
       or lower:find('list ',1,true)
       or text:find('말하기',1,true) or text:find('이름',1,true)
       or text:find('말해',1,true) or text:find('말하',1,true)
       or text:find('적어',1,true) or text:find('종류',1,true)
    if phrase then
     local entry=topicFor(text)
     local score=(entry and 10 or 0)+(phrase and 4 or 0)
     if obj.AbsolutePosition.Y<screenHeight()*0.6 then score=score+2 end
     if score>bestScore then best,bestScore=text,score end
    end
   end
  end
 end
 return best
end
local function inputBox()
 local best,score=nil,-1
 for _,obj in ipairs(gui:GetDescendants()) do
  if obj:IsA('TextBox') and obj.Visible and obj.AbsoluteSize.X>60 then
   local s=obj.AbsoluteSize.X
   if obj.TextEditable then s=s+200 end
   if obj.AbsolutePosition.Y>screenHeight()*0.2 then s=s+60 end
   if s>score then best,score=obj,s end
  end
 end
 return best
end
local root=Instance.new('ScreenGui')
root.Name='NoCopyHintUI'
root.ResetOnSpawn=false
root.DisplayOrder=85
root.Parent=gui
local panel=Instance.new('Frame')
panel.AnchorPoint=Vector2.new(1,0)
panel.Position=UDim2.new(1,-12,0,95)
panel.Size=UDim2.fromOffset(300,165)
panel.BackgroundColor3=Color3.fromRGB(22,24,34)
panel.BackgroundTransparency=0.12
panel.Parent=root
Instance.new('UICorner',panel).CornerRadius=UDim.new(0,12)
local title=Instance.new('TextLabel')
title.Size=UDim2.new(1,-12,0,34)
title.Position=UDim2.fromOffset(6,2)
title.BackgroundTransparency=1
title.Text='힌트 · 문제 탐색 중'
title.TextColor3=Color3.fromRGB(255,224,82)
title.TextScaled=true
title.Font=Enum.Font.GothamBold
title.Parent=panel
local body=Instance.new('TextLabel')
body.Size=UDim2.new(1,-16,1,-43)
body.Position=UDim2.fromOffset(8,39)
body.BackgroundTransparency=1
body.Text='문제가 나타나면 후보 5개를 표시합니다.'
body.TextWrapped=true
body.TextXAlignment=Enum.TextXAlignment.Left
body.TextYAlignment=Enum.TextYAlignment.Top
body.TextSize=17
body.TextColor3=Color3.fromRGB(245,245,255)
body.Font=Enum.Font.Gotham
body.Parent=panel
local panelScale=Instance.new('UIScale')
panelScale.Scale=scale
panelScale.Parent=panel

local ok,Rayfield=pcall(function() return loadstring(game:HttpGet('https://sirius.menu/gen2'))() end)
if not ok or not Rayfield then root:Destroy(); warn('Rayfield Gen2 로드 실패'); return end
local window=Rayfield:CreateWindow({name='모방 금지!',subtitle='영어 주제 · 자동 입력 · 힌트',sidebarLayout=true})
local tab=window:CreateTab({name='입력',icon=93364949241311})
local function notify(msg)
 pcall(function() window:Notify({title='모방 금지!',content=msg,duration=3}) end)
end
-- 다른 플레이어의 답은 알 수 없으므로, 내부 목록에서 자주 등장하는
-- 이름과 짧고 흔한 답을 뒤로 보낸다. 실제 이름의 공백은 그대로 유지한다.
local frequency={}
for _,entry in ipairs(topics) do
 for _,word in ipairs(entry.words) do
  local key=normalize(word)
  frequency[key]=(frequency[key] or 0)+1
 end
end
local veryCommon={apple=true,banana=true,orange=true,red=true,blue=true,
 cat=true,dog=true,lion=true,pizza=true,burger=true,car=true,
 football=true,basketball=true,paris=true,london=true,tokyo=true}
local function rareScore(word)
 local key=normalize(word)
 local penalty=veryCommon[key] and 30 or 0
 return (frequency[key] or 1)*10+penalty-math.min(#word,30)*0.15
end
local function validAnswer(topic,word)
 if type(word)~='string' or word:match('^%s*$') then return false end
 -- 주제를 답 앞에 붙인 가공 표현은 답으로 내지 않는다.
 local adjective=topic.en:match('^(%a+) ') or ''
 if (adjective=='Japanese' or adjective=='Korean' or adjective=='Italian'
     or adjective=='Chinese' or adjective=='Mexican' or adjective=='American')
     and word:sub(1,#adjective+1):lower()==(adjective..' '):lower() then
  return false
 end
 return true
end
local function suggestions(q)
 local topic=topicFor(q)
 if not topic then return nil,nil end
 local answers={}
 for _,word in ipairs(topic.words) do
  if validAnswer(topic,word) and not used[topic.en..':'..normalize(word)] then
   answers[#answers+1]=word
  end
 end
 table.sort(answers,function(a,b)
  local sa,sb=rareScore(a),rareScore(b)
  if sa~=sb then return sa<sb end
  return a<b
 end)
 return topic,answers
end
local function refresh()
 local q=question()
 if not q then title.Text='힌트 · 문제 탐색 중';body.Text='화면의 주제를 기다리는 중';return end
 local topic,answers=suggestions(q)
 if not topic then title.Text='힌트 · 미등록 주제';body.Text=q..'\n이 주제는 아직 답안 목록에 없습니다.';return end
 title.Text='힌트 · '..topic.en
 body.Text=(#answers>0 and table.concat(answers,'\n',1,math.min(5,#answers)) or '사용 가능한 후보 없음')
end
local function sleep(seconds)
 local untilTime=os.clock()+seconds
 while active and os.clock()<untilTime do task.wait(math.min(0.05,untilTime-os.clock())) end
 return active
end
local function submit(q)
 local topic,answers=suggestions(q)
 if not topic or #answers==0 then return end
 local box=inputBox()
 if not box then notify('입력창을 찾지 못했습니다');return end
 working=true
 if not sleep(before) or not auto or question()~=q or not box.Parent then working=false;return end
 local answer=answers[1]
 box.Text=''
 -- PC 마우스 입력과 가상 클릭을 사용하지 않는다.
 for pos in utf8.codes(answer) do
  if not active or not auto or not box.Parent or question()~=q then working=false;return end
  local nextPos=utf8.offset(answer,2,pos) or (#answer+1)
  box.Text=answer:sub(1,nextPos-1)
  if not sleep(typing) then working=false;return end
 end
 if not sleep(after) then working=false;return end
 pcall(function() box:CaptureFocus();box:ReleaseFocus(true) end)
 used[topic.en..':'..normalize(answer)]=true
 lastQuestion=q
 lastSubmit=os.clock()
 working=false
 refresh()
end
tab:CreateToggle({name='자동 입력',currentValue=false,callback=function(v) auto=v end})
tab:CreateToggle({name='힌트 표시',currentValue=true,callback=function(v) showHints=v;panel.Visible=v end})
tab:CreateSlider({name='타자 간격 (초)',range={0,1},increment=0.01,value=0.08,callback=function(v) typing=v end})
tab:CreateSlider({name='입력 전 지연 (초)',range={0,5},increment=0.1,value=0.5,callback=function(v) before=v end})
tab:CreateSlider({name='입력 후 지연 (초)',range={0,5},increment=0.1,value=0.4,callback=function(v) after=v end})
tab:CreateSlider({name='힌트 UI 크기 (%)',range={40,150},increment=5,value=80,callback=function(v) scale=v/100;panelScale.Scale=scale end})
tab:CreateButton({name='주제·입력창 확인',callback=function()
 local q=question()
 notify('주제: '..tostring(q or '없음')..' / 입력창: '..(inputBox() and '찾음' or '없음'))
end})
local thread=task.spawn(function()
 while active do
  refresh()
  local q=question()
  if auto and q and not working and topicFor(q) and (q~=lastQuestion or os.clock()-lastSubmit>20) then
   submit(q)
  end
  task.wait(0.25)
 end
end)
local function stop()
 if not active then return end
 active=false
 auto=false
 root:Destroy()
 pcall(function() window:Destroy() end)
end
env.NoCopyAnswers={stop=stop}
