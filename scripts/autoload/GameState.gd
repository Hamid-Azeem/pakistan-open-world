extends Node
## Global game state, player economy (PKR), character/city selection,
## outfits, progression, settings, and 100% offline local JSON save system.

const SAVE_PATH := "user://pakistan_open_world_save.json"

signal money_changed(new_amount: int)
signal health_changed(health: float, stamina: float)
signal character_changed(char_id: String)
signal outfit_changed(char_id: String, outfit_id: String)
signal settings_changed()
signal toast_requested(title: String, subtitle: String, color: Color)
signal save_completed(ok: bool)

var current_city: String = "karachi"
var current_character: String = "muqu"
var money_pkr: int = 2500
var health: float = 100.0
var stamina: float = 100.0
var time_of_day: float = 10.5  # 0..24 hours (10:30 AM default sunny)
var weather_mode: String = "clear"  # clear | haze | rain | mist

var outfits_equipped: Dictionary = {
	"muqu": "street_casual",
	"cuto": "modern_kurti",
}

var outfits_unlocked: Dictionary = {
	"muqu": ["street_casual", "shalwar_kameez"],
	"cuto": ["modern_kurti", "classic_shalwar"],
}

var vehicles_unlocked: Array = [
	"suzuki_mehran", "suzuki_alto", "honda_cd70", "rickshaw", "qingqi", "toyota_corolla",
]

var city_positions: Dictionary = {}  # city_id -> {"x": f, "y": f, "z": f, "yaw": f}
var discovered_landmarks: Dictionary = {"karachi": [], "islamabad": []}
var collected_stars: Dictionary = {"karachi": [], "islamabad": []}
var completed_missions: Array = []
var active_mission_id: String = ""

var stats: Dictionary = {
	"missions_completed": 0,
	"taxi_rides": 0,
	"deliveries": 0,
	"meals_eaten": 0,
	"refuels": 0,
	"km_driven": 0.0,
}

var settings: Dictionary = {
	"language": "roman_urdu",       # roman_urdu | urdu | english
	"graphics_quality": "medium",   # low | medium | high
	"sfx_volume": 0.85,
	"ambient_volume": 0.65,
	"steering_mode": "buttons",     # buttons | joystick
	"camera_sensitivity": 1.0,
	"day_cycle_enabled": true,
}

# Used for automated playtest / screenshot capture verification harness
var auto_launch_city: String = ""
var auto_launch_char: String = ""


func _ready() -> void:
	if has_save_file():
		load_game()


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func add_money(amount: int, reason: String = "") -> void:
	money_pkr = max(0, money_pkr + amount)
	money_changed.emit(money_pkr)
	if amount > 0:
		AudioManager.play_sfx("cash")
		if reason != "":
			show_toast("+Rs. %d" % amount, reason, Color(0.24, 0.82, 0.45))


func spend_money(amount: int) -> bool:
	if money_pkr < amount:
		show_toast("Insufficient PKR", "Need Rs. %d (Have Rs. %d)" % [amount, money_pkr], Color(0.92, 0.34, 0.30))
		return false
	money_pkr -= amount
	money_changed.emit(money_pkr)
	AudioManager.play_sfx("cash")
	return true


func modify_health(delta: float) -> void:
	health = clampf(health + delta, 5.0, 100.0)
	health_changed.emit(health, stamina)


func modify_stamina(delta: float) -> void:
	stamina = clampf(stamina + delta, 0.0, 100.0)
	health_changed.emit(health, stamina)


func set_character(char_id: String) -> void:
	if char_id != "muqu" and char_id != "cuto":
		return
	current_character = char_id
	character_changed.emit(current_character)


func toggle_character() -> void:
	set_character("cuto" if current_character == "muqu" else "muqu")
	show_toast(
		"Playing as %s" % ("Muqu" if current_character == "muqu" else "Cuto"),
		"Character switched smoothly!",
		Color(0.95, 0.80, 0.32)
	)


func get_equipped_outfit(char_id: String = "") -> String:
	var cid := current_character if char_id == "" else char_id
	return str(outfits_equipped.get(cid, "street_casual" if cid == "muqu" else "modern_kurti"))


func equip_outfit(char_id: String, outfit_id: String) -> void:
	if not is_outfit_unlocked(char_id, outfit_id):
		return
	outfits_equipped[char_id] = outfit_id
	outfit_changed.emit(char_id, outfit_id)
	save_game()


func is_outfit_unlocked(char_id: String, outfit_id: String) -> bool:
	var arr: Array = outfits_unlocked.get(char_id, [])
	return arr.has(outfit_id)


func unlock_outfit(char_id: String, outfit_id: String) -> void:
	if not outfits_unlocked.has(char_id):
		outfits_unlocked[char_id] = []
	var arr: Array = outfits_unlocked[char_id]
	if not arr.has(outfit_id):
		arr.append(outfit_id)
	equip_outfit(char_id, outfit_id)


func unlock_vehicle(veh_id: String) -> void:
	if not vehicles_unlocked.has(veh_id):
		vehicles_unlocked.append(veh_id)
	save_game()


func mark_landmark_discovered(city_id: String, lm_id: String, lm_name: String, reward: int) -> bool:
	if not discovered_landmarks.has(city_id):
		discovered_landmarks[city_id] = []
	var arr: Array = discovered_landmarks[city_id]
	if arr.has(lm_id):
		return false
	arr.append(lm_id)
	add_money(reward, "%s — %s" % [Localization.t("landmark_found"), lm_name])
	save_game()
	return true


func mark_star_collected(city_id: String, star_id: String, star_name: String, reward: int) -> bool:
	if not collected_stars.has(city_id):
		collected_stars[city_id] = []
	var arr: Array = collected_stars[city_id]
	if arr.has(star_id):
		return false
	arr.append(star_id)
	add_money(reward, "Found %s!" % star_name)
	save_game()
	return true


func is_star_collected(city_id: String, star_id: String) -> bool:
	return collected_stars.get(city_id, []).has(star_id)


func mark_mission_completed(mission_id: String, reward_pkr: int, title: String) -> void:
	if not completed_missions.has(mission_id):
		completed_missions.append(mission_id)
	stats["missions_completed"] = int(stats.get("missions_completed", 0)) + 1
	add_money(reward_pkr, "%s: %s" % [Localization.t("mission_done"), title])
	AudioManager.play_sfx("mission_complete")
	save_game()


func get_chunk_radius() -> int:
	var q := str(settings.get("graphics_quality", "medium"))
	if q == "low":
		return 1
	elif q == "high":
		return 3
	return 2


func apply_setting(key: String, value: Variant) -> void:
	settings[key] = value
	settings_changed.emit()
	AudioManager.apply_volumes()
	save_game()


func show_toast(title: String, subtitle: String = "", color: Color = Color(0.95, 0.78, 0.28)) -> void:
	toast_requested.emit(title, subtitle, color)


func record_city_position(city_id: String, pos: Vector3, yaw: float) -> void:
	city_positions[city_id] = {
		"x": snappedf(pos.x, 0.05),
		"y": snappedf(pos.y, 0.05),
		"z": snappedf(pos.z, 0.05),
		"yaw": snappedf(yaw, 0.01),
	}


func save_game() -> bool:
	var data := {
		"version": 1,
		"current_city": current_city,
		"current_character": current_character,
		"money_pkr": money_pkr,
		"health": health,
		"stamina": stamina,
		"time_of_day": time_of_day,
		"weather_mode": weather_mode,
		"outfits_equipped": outfits_equipped,
		"outfits_unlocked": outfits_unlocked,
		"vehicles_unlocked": vehicles_unlocked,
		"city_positions": city_positions,
		"discovered_landmarks": discovered_landmarks,
		"collected_stars": collected_stars,
		"completed_missions": completed_missions,
		"active_mission_id": active_mission_id,
		"stats": stats,
		"settings": settings,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		save_completed.emit(false)
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	save_completed.emit(true)
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return false
	var d: Dictionary = parsed
	current_city = str(d.get("current_city", "karachi"))
	current_character = str(d.get("current_character", "muqu"))
	money_pkr = int(d.get("money_pkr", 2500))
	health = float(d.get("health", 100.0))
	stamina = float(d.get("stamina", 100.0))
	time_of_day = float(d.get("time_of_day", 10.5))
	weather_mode = str(d.get("weather_mode", "clear"))
	if d.get("outfits_equipped") is Dictionary:
		outfits_equipped = d["outfits_equipped"]
	if d.get("outfits_unlocked") is Dictionary:
		outfits_unlocked = d["outfits_unlocked"]
	if d.get("vehicles_unlocked") is Array:
		vehicles_unlocked = d["vehicles_unlocked"]
	if d.get("city_positions") is Dictionary:
		city_positions = d["city_positions"]
	if d.get("discovered_landmarks") is Dictionary:
		discovered_landmarks = d["discovered_landmarks"]
	if d.get("collected_stars") is Dictionary:
		collected_stars = d["collected_stars"]
	if d.get("completed_missions") is Array:
		completed_missions = d["completed_missions"]
	active_mission_id = str(d.get("active_mission_id", ""))
	if d.get("stats") is Dictionary:
		for k in d["stats"]:
			stats[k] = d["stats"][k]
	if d.get("settings") is Dictionary:
		for k in d["settings"]:
			settings[k] = d["settings"][k]
	return true


func reset_new_game(city_id: String, char_id: String) -> void:
	current_city = city_id
	current_character = char_id
	money_pkr = 2500
	health = 100.0
	stamina = 100.0
	time_of_day = 10.5
	weather_mode = "clear"
	city_positions = {}
	discovered_landmarks = {"karachi": [], "islamabad": []}
	collected_stars = {"karachi": [], "islamabad": []}
	completed_missions = []
	active_mission_id = ""
	stats = {"missions_completed": 0, "taxi_rides": 0, "deliveries": 0, "meals_eaten": 0, "refuels": 0, "km_driven": 0.0}
	save_game()
