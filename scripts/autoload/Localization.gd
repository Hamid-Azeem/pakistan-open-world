extends Node
## Trilingual localization (Roman Urdu, Urdu script, English) + unified mobile UI Theme.

var ui_theme: Theme = null

const STRINGS := {
	"app_title": {
		"roman_urdu": "PAKISTAN OPEN WORLD",
		"urdu": "پاکستان اوپن ورلڈ",
		"english": "PAKISTAN OPEN WORLD",
	},
	"app_subtitle": {
		"roman_urdu": "Karachi & Islamabad — Offline Open-World Adventure",
		"urdu": "کراچی اور اسلام آباد — آف لائن اوپن ورلڈ گیم",
		"english": "Karachi & Islamabad — Offline Open-World Adventure",
	},
	"select_city": {
		"roman_urdu": "Shehar Chunein (Select City)",
		"urdu": "شہر منتخب کریں",
		"english": "Select City",
	},
	"select_char": {
		"roman_urdu": "Kirdar Chunein (Select Character)",
		"urdu": "کردار منتخب کریں",
		"english": "Select Character",
	},
	"play_game": {
		"roman_urdu": "KHEL SHURU KAREIN (PLAY)",
		"urdu": "کھیل شروع کریں",
		"english": "START EXPLORING",
	},
	"continue_game": {
		"roman_urdu": "JARI RAKHEIN (CONTINUE)",
		"urdu": "کھیل جاری رکھیں",
		"english": "CONTINUE SAVED GAME",
	},
	"enter_vehicle": {
		"roman_urdu": "Gari Mein Baithein",
		"urdu": "گاڑی میں بیٹھیں",
		"english": "Enter Vehicle",
	},
	"exit_vehicle": {
		"roman_urdu": "Bahar Niklein",
		"urdu": "باہر نکلیں",
		"english": "Exit Vehicle",
	},
	"interact": {
		"roman_urdu": "Baat / Istemaal",
		"urdu": "بات چیت / استعمال",
		"english": "Interact",
	},
	"horn": {
		"roman_urdu": "HORN",
		"urdu": "ہارن",
		"english": "HORN",
	},
	"jump": {
		"roman_urdu": "JUMP",
		"urdu": "چھلانگ",
		"english": "JUMP",
	},
	"sprint": {
		"roman_urdu": "RUN",
		"urdu": "دوڑ",
		"english": "RUN",
	},
	"missions": {
		"roman_urdu": "Missions",
		"urdu": "مشنز",
		"english": "Missions",
	},
	"saved_toast": {
		"roman_urdu": "Game Offline Save Ho Gayi!",
		"urdu": "گیم آف لائن محفوظ ہو گئی!",
		"english": "Progress Saved Offline!",
	},
	"fuel_low": {
		"roman_urdu": "Yaar, petrol khatam hone wala hai! Petrol pump jao.",
		"urdu": "یار، پٹرول ختم ہونے والا ہے! پٹرول پمپ جاؤ۔",
		"english": "Fuel running low! Visit a nearby petrol station.",
	},
	"landmark_found": {
		"roman_urdu": "Mashhoor Maqam Daryaft Hua!",
		"urdu": "مشہور مقام دریافت ہوا!",
		"english": "Landmark Discovered!",
	},
	"mission_done": {
		"roman_urdu": "Mission Mukammal! Shabash!",
		"urdu": "مشن مکمل! شاباش!",
		"english": "Mission Completed!",
	},
	"pause": {
		"roman_urdu": "PAUSE",
		"urdu": "توقف",
		"english": "PAUSE",
	},
	"resume": {
		"roman_urdu": "Jari Rakhein (Resume)",
		"urdu": "جاری رکھیں",
		"english": "Resume",
	},
	"save_now": {
		"roman_urdu": "Save Progress (Offline)",
		"urdu": "ترقی محفوظ کریں",
		"english": "Save Progress (Offline)",
	},
	"switch_char": {
		"roman_urdu": "Muqu <-> Cuto Badlein",
		"urdu": "کردار تبدیل کریں",
		"english": "Switch Muqu / Cuto",
	},
	"switch_city": {
		"roman_urdu": "Shehar Badlein (Travel)",
		"urdu": "شہر تبدیل کریں",
		"english": "Travel to Other City",
	},
	"settings": {
		"roman_urdu": "Settings",
		"urdu": "سیٹنگز",
		"english": "Settings",
	},
	"main_menu": {
		"roman_urdu": "Main Menu",
		"urdu": "مین مینو",
		"english": "Main Menu",
	},
}


func _ready() -> void:
	ui_theme = _build_theme()


func get_lang() -> String:
	if has_node("/root/GameState"):
		return str(get_node("/root/GameState").settings.get("language", "roman_urdu"))
	return "roman_urdu"


func t(key: String) -> String:
	if not STRINGS.has(key):
		return key
	var entry: Dictionary = STRINGS[key]
	var lang := get_lang()
	if entry.has(lang):
		return str(entry[lang])
	return str(entry.get("roman_urdu", key))


func pick_text(entry: Dictionary) -> String:
	var lang := get_lang()
	if entry.has(lang) and str(entry[lang]) != "":
		return str(entry[lang])
	if entry.has("roman_urdu"):
		return str(entry["roman_urdu"])
	return str(entry.get("english", ""))


func _build_theme() -> Theme:
	var theme := Theme.new()
	var font_main := FontFile.new()
	if ResourceLoader.exists("res://assets/fonts/DejaVuSans.ttf"):
		font_main = load("res://assets/fonts/DejaVuSans.ttf")
	if font_main != null and ResourceLoader.exists("res://assets/fonts/NotoSansArabic.ttf"):
		var urdu_font: Font = load("res://assets/fonts/NotoSansArabic.ttf")
		if urdu_font != null and font_main is FontFile:
			(font_main as FontFile).fallbacks = [urdu_font]
	if font_main != null:
		theme.default_font = font_main
	theme.default_font_size = 16

	# Sleek Pakistani emerald & gold mobile panel style
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.055, 0.105, 0.088, 0.88)
	panel_sb.border_color = Color(0.86, 0.72, 0.30, 0.72)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(12)
	panel_sb.set_content_margin_all(12)
	theme.set_stylebox("panel", "PanelContainer", panel_sb)
	theme.set_stylebox("panel", "Panel", panel_sb)

	# Modern tactile button styles
	var btn_norm := StyleBoxFlat.new()
	btn_norm.bg_color = Color(0.08, 0.36, 0.23, 0.92)
	btn_norm.border_color = Color(0.92, 0.78, 0.34, 0.85)
	btn_norm.set_border_width_all(2)
	btn_norm.set_corner_radius_all(10)
	btn_norm.content_margin_left = 14
	btn_norm.content_margin_right = 14
	btn_norm.content_margin_top = 8
	btn_norm.content_margin_bottom = 8

	var btn_hover := btn_norm.duplicate()
	btn_hover.bg_color = Color(0.11, 0.48, 0.30, 0.96)

	var btn_press := btn_norm.duplicate()
	btn_press.bg_color = Color(0.05, 0.25, 0.16, 0.98)

	var btn_dis := btn_norm.duplicate()
	btn_dis.bg_color = Color(0.16, 0.18, 0.18, 0.65)
	btn_dis.border_color = Color(0.4, 0.4, 0.4, 0.5)

	theme.set_stylebox("normal", "Button", btn_norm)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_press)
	theme.set_stylebox("disabled", "Button", btn_dis)
	theme.set_color("font_color", "Button", Color(0.98, 0.97, 0.92))
	theme.set_color("font_hover_color", "Button", Color(1.0, 0.94, 0.68))
	theme.set_color("font_pressed_color", "Button", Color(1.0, 0.88, 0.48))
	theme.set_color("font_color", "Label", Color(0.96, 0.96, 0.94))

	return theme
