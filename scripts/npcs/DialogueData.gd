class_name DialogueData
extends RefCounted
## Authentic Pakistani trilingual NPC dialogues (Roman Urdu, Urdu script, English)
## tailored for Karachi, Islamabad, Muqu (male), Cuto (female), traffic reactions,
## shopkeepers, rickshaw drivers, and street conversations.

const GREETINGS_MUQU := [
	{
		"roman_urdu": "Assalam-o-Alaikum bhai! Kya haal hain?",
		"urdu": "السلام علیکم بھائی! کیا حال ہیں؟",
		"english": "Assalam-o-Alaikum brother! How are you?",
	},
	{
		"roman_urdu": "Bhai, kidhar jana hai? Aaj mausam zabardast hai!",
		"urdu": "بھائی، کدھر جانا ہے؟ آج موسم زبردست ہے!",
		"english": "Brother, where are you headed? Great weather today!",
	},
	{
		"roman_urdu": "Chalo bhai, jaldi karo! Chai thandi ho rahi hai.",
		"urdu": "چلو بھائی، جلدی کرو! چائے ٹھنڈی ہو رہی ہے۔",
		"english": "Come on brother, hurry up! The chai is getting cold.",
	},
	{
		"roman_urdu": "Yaar, petrol khatam hone wala hai — qareeb koi PSO pump hai?",
		"urdu": "یار، پٹرول ختم ہونے والا ہے — قریب کوئی پی ایس او پمپ ہے؟",
		"english": "Buddy, fuel is almost out — is there a PSO station nearby?",
	},
]

const GREETINGS_CUTO := [
	{
		"roman_urdu": "Assalam-o-Alaikum baji! Khairiyat se hain?",
		"urdu": "السلام علیکم باجی! خیریت سے ہیں؟",
		"english": "Assalam-o-Alaikum sister! Hope you're doing well?",
	},
	{
		"roman_urdu": "Baji, aapko kahin jana hai? Rickshaw ya taxi bulwa doon?",
		"urdu": "باجی، آپ کو کہیں جانا ہے؟ رکشہ یا ٹیکسی بلوا دوں؟",
		"english": "Sister, do you need to go somewhere? Need a rickshaw or cab?",
	},
	{
		"roman_urdu": "Salam madam! Aaj market mein bohot achi cheezein aayi hain.",
		"urdu": "سلام میڈم! آج مارکیٹ میں بہت اچھی چیزیں آئی ہیں۔",
		"english": "Greetings madam! Great new items arrived in the market today.",
	},
	{
		"roman_urdu": "Assalam-o-Alaikum! Dhoop tez hai, thandi lassi ya chai piyengi?",
		"urdu": "السلام علیکم! دھوپ تیز ہے، ٹھنڈی لسی یا چائے پیئیں گی؟",
		"english": "Assalam-o-Alaikum! It's sunny out, would you like cold lassi or chai?",
	},
]

const KARACHI_AMBIENT := [
	{
		"roman_urdu": "Karachi ka traffic dekha hai? Shahrah-e-Faisal pe phir rush hai!",
		"urdu": "کراچی کا ٹریفک دیکھا ہے؟ شاہراہِ فیصل پر پھر رش ہے!",
		"english": "Have you seen Karachi traffic? Rush hour on Shahrah-e-Faisal again!",
	},
	{
		"roman_urdu": "Bhai, Burns Road ki biryani aur bun kabab ka koi muqabla nahi!",
		"urdu": "بھائی، برنس روڈ کی بریانی اور بن کباب کا کوئی مقابلہ نہیں!",
		"english": "Nothing beats Burns Road biryani and bun kabab!",
	},
	{
		"roman_urdu": "Shaam ko Sea View pe thandi hawa chal rahi hogi, chalna hai?",
		"urdu": "شام کو سی ویو پر ٹھنڈی ہوا چل رہی ہوگی، چلنا ہے؟",
		"english": "Cool sea breeze at Sea View this evening — wanna go?",
	},
	{
		"roman_urdu": "Saddar se Clifton jaane mein rickshaw wala double kiraya maang raha hai!",
		"urdu": "صدر سے کلفٹن جانے میں رکشہ والا ڈبل کرایہ مانگ رہا ہے!",
		"english": "The rickshaw driver is asking double fare from Saddar to Clifton!",
	},
	{
		"roman_urdu": "Bahadurabad Char Minar pe Quetta chai peene ka apna hi maza hai.",
		"urdu": "بہادرآباد چار مینار پر کوئٹہ چائے پینے کا اپنا ہی مزہ ہے۔",
		"english": "Sipping Quetta chai at Bahadurabad Char Minar is unbeatable.",
	},
	{
		"roman_urdu": "Port Grand ki roshniyan raat ko bohot khoobsurat lagti hain!",
		"urdu": "پورٹ گرینڈ کی روشنیاں رات کو بہت خوبصورت لگتی ہیں!",
		"english": "Port Grand lights look magical at night!",
	},
	{
		"roman_urdu": "Mazar-e-Quaid ke bagh mein sukoon milta hai.",
		"urdu": "مزارِ قائد کے باغ میں سکون ملتا ہے۔",
		"english": "The gardens around Mazar-e-Quaid are so peaceful.",
	},
]

const ISLAMABAD_AMBIENT := [
	{
		"roman_urdu": "Islamabad ka mausam dekho! Margalla par baadal chhaye hue hain.",
		"urdu": "اسلام آباد کا موسم دیکھو! مارگلہ پر بادل چھائے ہوئے ہیں۔",
		"english": "Look at Islamabad's weather! Clouds drifting over the Margalla Hills.",
	},
	{
		"roman_urdu": "Chalo Daman-e-Koh chalte hain — wahan se poora shehar nazar aata hai!",
		"urdu": "چلو دامنِ کوہ چلتے ہیں — وہاں سے پورا شہر نظر آتا ہے!",
		"english": "Let's head up to Daman-e-Koh — you can see the whole city from up there!",
	},
	{
		"roman_urdu": "F-7 Jinnah Super mein chai aur kitabein, behtareen shaam hai!",
		"urdu": "ایف 7 جناح سپر میں چائے اور کتابیں، بہترین شام ہے!",
		"english": "Chai and bookshops in F-7 Jinnah Super — what a great evening!",
	},
	{
		"roman_urdu": "Blue Area mein aaj traffic bilkul smooth chal raha hai.",
		"urdu": "بلیو ایریا میں آج ٹریفک بالکل ہموار چل رہا ہے۔",
		"english": "Traffic in Blue Area is running super smoothly today.",
	},
	{
		"roman_urdu": "Faisal Mosque ka manzar subah ke waqt bemisaal hota hai.",
		"urdu": "فیصل مسجد کا منظر صبح کے وقت بے مثال ہوتا ہے۔",
		"english": "The view of Faisal Mosque at sunrise is breathtaking.",
	},
	{
		"roman_urdu": "Centaurus Mall mein shopping ke baad G-9 Karachi Company se pulao khayenge!",
		"urdu": "سینٹورس مال میں شاپنگ کے بعد جی 9 کراچی کمپنی سے پلاؤ کھائیں گے!",
		"english": "After shopping at Centaurus Mall, let's grab pulao in G-9 Karachi Company!",
	},
	{
		"roman_urdu": "Pakistan Monument Shakarparian se sunset zaroor dekhna!",
		"urdu": "پاکستان مونیومنٹ شکرپڑیاں سے غروبِ آفتاب ضرور دیکھنا!",
		"english": "Don't miss the sunset from Pakistan Monument on Shakarparian Hill!",
	},
]

const HORN_REACTIONS := [
	{
		"roman_urdu": "Oye bhai, zara side pe! Aaram se chalao!",
		"urdu": "اوئے بھائی، ذرا سائیڈ پر! آرام سے چلاؤ!",
		"english": "Hey buddy, watch the side! Drive carefully!",
	},
	{
		"roman_urdu": "Arrey bhai dekh ke! Horn baja ke kaan phaar diye!",
		"urdu": "ارے بھائی دیکھ کے! ہارن بجا کے کان پھاڑ دیے!",
		"english": "Whoa watch out! That horn is loud!",
	},
	{
		"roman_urdu": "Chalo bhai, rasta de raha hoon, jaldi jao!",
		"urdu": "چلو بھائی، راستہ دے رہا ہوں، جلدی جاؤ!",
		"english": "Alright alright, stepping aside — go ahead!",
	},
]

const COLLISION_REACTIONS := [
	{
		"roman_urdu": "Oye! Dekh ke chalao bhai, lag gayi!",
		"urdu": "اوئے! دیکھ کے چلاؤ بھائی، لگ گئی!",
		"english": "Hey! Watch where you're going!",
	},
	{
		"roman_urdu": "Aaram se yaar! Shehar mein speed limit hoti hai!",
		"urdu": "آرام سے یار! شہر میں اسپیڈ لمٹ ہوتی ہے!",
		"english": "Take it easy! There's a speed limit in the city!",
	},
]

const NPC_NAMES_MALE := [
	"Bilal", "Tariq Uncle", "Kamran", "Faisal", "Usman", "Salman",
	"Chacha Rashid", "Zain", "Hamza", "Nadeem", "Waqas", "Saeed",
]

const NPC_NAMES_FEMALE := [
	"Ayesha", "Sana", "Fatima", "Zoya", "Hina", "Mariam",
	"Aunty Shamim", "Nadia", "Maham", "Rabia",
]


static func get_greeting(char_id: String, city_id: String) -> Dictionary:
	if randf() < 0.55:
		var pool := GREETINGS_CUTO if char_id == "cuto" else GREETINGS_MUQU
		return pool[randi() % pool.size()]
	var cpool := KARACHI_AMBIENT if city_id == "karachi" else ISLAMABAD_AMBIENT
	return cpool[randi() % cpool.size()]


static func get_ambient(city_id: String) -> Dictionary:
	var cpool := KARACHI_AMBIENT if city_id == "karachi" else ISLAMABAD_AMBIENT
	return cpool[randi() % cpool.size()]


static func get_horn_reaction() -> Dictionary:
	return HORN_REACTIONS[randi() % HORN_REACTIONS.size()]


static func get_collision_reaction() -> Dictionary:
	return COLLISION_REACTIONS[randi() % COLLISION_REACTIONS.size()]


static func get_random_name(is_female: bool) -> String:
	var arr := NPC_NAMES_FEMALE if is_female else NPC_NAMES_MALE
	return str(arr[randi() % arr.size()])
