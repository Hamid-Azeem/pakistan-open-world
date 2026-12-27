class_name WorldGame
extends Node3D
## Master Open-World Game Scene coordinating single-city loading, chunk streaming,
## EnvironmentCycle, PlayerController (Muqu/Cuto), 14 Pakistani Vehicles & Traffic AI,
## Pakistani NPCs, Activities, Missions, HUD, Modals, and Offline Save System.

var city_manager: CityManager
var env_cycle: EnvironmentCycle
var player: PlayerController
var traffic_manager: TrafficManager
var npc_manager: NPCManager
var activity_manager: ActivityManager
var mission_manager: MissionManager
var hud: GameHUD
var shop_ui: DialogueShopUI
var pause_ui: PauseSettingsUI

var _nearest_npc: NPCController = null
var _nearest_act: Dictionary = {}
var _nearest_veh: VehicleController = null
var _autosave_timer: float = 45.0
var _is_paused: bool = false


func _ready() -> void:
	_build_subsystems()
	load_active_city(GameState.current_city, true)

	# Run automated verification or screenshot capture if launched with CLI flags
	var args := OS.get_cmdline_user_args()
	if args.has("--capture-shots"):
		call_deferred("_run_screenshot_capture")
	elif args.has("--autotest"):
		call_deferred("_run_autotest")


func _build_subsystems() -> void:
	env_cycle = EnvironmentCycle.new()
	add_child(env_cycle)

	city_manager = CityManager.new()
	add_child(city_manager)

	activity_manager = ActivityManager.new()
	add_child(activity_manager)

	traffic_manager = TrafficManager.new()
	add_child(traffic_manager)

	npc_manager = NPCManager.new()
	add_child(npc_manager)

	mission_manager = MissionManager.new()
	add_child(mission_manager)

	player = PlayerController.new()
	player.city_manager = city_manager
	add_child(player)

	hud = GameHUD.new()
	add_child(hud)
	hud.setup(player, city_manager, mission_manager)

	shop_ui = DialogueShopUI.new()
	add_child(shop_ui)

	pause_ui = PauseSettingsUI.new()
	add_child(pause_ui)

	# Wire signals cleanly across all subsystems
	env_cycle.night_factor_changed.connect(_on_night_changed)
	traffic_manager.any_horn_honked.connect(npc_manager.notify_horn)

	hud.interact_pressed.connect(_on_interact_pressed)
	hud.vehicle_toggle_pressed.connect(_on_vehicle_toggle_pressed)
	hud.horn_pressed.connect(_on_horn_pressed)
	hud.headlights_pressed.connect(_on_headlights_pressed)
	hud.missions_pressed.connect(_on_open_missions)
	hud.pause_pressed.connect(_on_open_pause)
	hud.switch_char_pressed.connect(func(): GameState.toggle_character())
	hud.fast_travel_requested.connect(_on_fast_travel)

	shop_ui.modal_closed.connect(func(): hud.set_modal_open(false))
	shop_ui.spawn_vehicle_requested.connect(_on_spawn_showroom_vehicle)
	shop_ui.mission_selected.connect(func(m): mission_manager.start_mission(m, true))
	shop_ui.taxi_job_requested.connect(_on_start_taxi_job)
	shop_ui.delivery_job_requested.connect(_on_start_delivery_job)

	pause_ui.resumed.connect(func(): _is_paused = false; hud.set_modal_open(false))
	pause_ui.city_switch_requested.connect(_on_switch_city)
	pause_ui.return_to_menu_requested.connect(_on_return_to_menu)
	pause_ui.spawn_nearby_vehicle_requested.connect(_on_deliver_car_nearby)


func load_active_city(city_id: String, use_saved_pos: bool) -> void:
	if player.is_driving():
		player.exit_vehicle()

	GameState.current_city = city_id
	city_manager.load_city(city_id)
	env_cycle.apply_city_atmosphere(city_id)
	AudioManager.play_city_ambient(city_id)

	var spawn := city_manager.get_spawn_point()
	var pos := Vector3(float(spawn["x"]), float(spawn["y"]), float(spawn["z"]))
	var yaw := float(spawn.get("yaw", 0.0))

	if use_saved_pos and GameState.city_positions.has(city_id):
		var sp: Dictionary = GameState.city_positions[city_id]
		pos = Vector3(float(sp["x"]), float(sp["y"]), float(sp["z"]))
		yaw = float(sp.get("yaw", 0.0))

	pos.y = city_manager.get_terrain_height(pos.x, pos.z) + 0.35
	city_manager.prime_chunks_around(pos)
	player.teleport_to(pos, yaw)

	activity_manager.setup_for_city(city_manager)
	traffic_manager.setup_for_city(city_manager, pos)
	npc_manager.setup_for_city(city_manager, pos)
	mission_manager.setup_for_city(city_manager)

	var cname := "Karachi (کراچی)" if city_id == "karachi" else "Islamabad (اسلام آباد)"
	var chname := "Muqu" if GameState.current_character == "muqu" else "Cuto"
	GameState.show_toast("Welcome to %s!" % cname, "Playing as %s • Explore freely or follow the gold GPS!" % chname, Color(0.98, 0.84, 0.32))


func _on_night_changed(night_t: float) -> void:
	city_manager.set_night_factor(night_t)
	traffic_manager.set_night_state(night_t > 0.45)


func _on_interact_pressed() -> void:
	if player.is_driving():
		# Allow refueling directly from inside vehicle when at a petrol station!
		var near_act := activity_manager.find_nearest_activity(player.get_active_position(), 15.0)
		if not near_act.is_empty() and str(near_act.get("type", "")) == "petrol":
			hud.set_modal_open(true)
			shop_ui.open_petrol_station(near_act, player.current_vehicle)
		return

	if not _nearest_act.is_empty():
		AudioManager.play_sfx("interact")
		player.rig.trigger_interact_wave()
		var atype := str(_nearest_act.get("type", ""))
		if atype == "park":
			GameState.modify_health(25.0)
			GameState.modify_stamina(100.0)
			GameState.show_toast(str(_nearest_act.get("name", "Park")), "Fresh Pakistani breeze! Stamina & Health restored.", Color(0.28, 0.90, 0.48))
			return
		hud.set_modal_open(true)
		if atype == "restaurant" or atype == "market":
			shop_ui.open_restaurant(_nearest_act)
		elif atype == "petrol":
			var near_v := traffic_manager.find_nearest_enterable_vehicle(player.get_active_position(), 18.0)
			shop_ui.open_petrol_station(_nearest_act, near_v)
		elif atype == "mall":
			shop_ui.open_boutique(_nearest_act)
		elif atype == "showroom":
			shop_ui.open_showroom(_nearest_act)
		return

	if _nearest_npc != null and is_instance_valid(_nearest_npc):
		AudioManager.play_sfx("interact")
		player.rig.trigger_interact_wave()
		var info := _nearest_npc.greet_player(player.global_position)
		hud.set_modal_open(true)
		shop_ui.open_npc_dialogue(info)


func _on_vehicle_toggle_pressed() -> void:
	if player.is_driving():
		player.exit_vehicle()
		return
	if _nearest_veh != null and is_instance_valid(_nearest_veh):
		player.enter_vehicle(_nearest_veh)


func _on_horn_pressed() -> void:
	if player.is_driving():
		player.current_vehicle.honk_horn()


func _on_headlights_pressed() -> void:
	if player.is_driving():
		player.current_vehicle.toggle_headlights()


func _on_open_missions() -> void:
	hud.set_modal_open(true)
	var act_id := str(mission_manager.active_mission.get("id", ""))
	shop_ui.open_mission_board(city_manager.city_id, act_id)


func _on_open_pause() -> void:
	_is_paused = true
	hud.set_modal_open(true)
	GameState.record_city_position(city_manager.city_id, player.get_active_position(), player.get_active_yaw())
	pause_ui.open_pause()


func _on_switch_city(target_city: String) -> void:
	GameState.record_city_position(city_manager.city_id, player.get_active_position(), player.get_active_yaw())
	GameState.save_game()
	load_active_city(target_city, true)


func _on_return_to_menu() -> void:
	GameState.record_city_position(city_manager.city_id, player.get_active_position(), player.get_active_yaw())
	GameState.save_game()
	AudioManager.stop_all_world_audio()
	get_tree().change_scene_to_file("res://scenes/main/MainMenu.tscn")


func _on_fast_travel(dest: Vector3) -> void:
	city_manager.prime_chunks_around(dest)
	player.teleport_to(dest, 0.0)
	GameState.show_toast("Arrived!", "Fast traveled across %s." % city_manager.city_id.capitalize(), Color(0.28, 0.88, 0.96))


func _on_spawn_showroom_vehicle(veh_id: String) -> void:
	var p := player.get_active_position() + Vector3(6.5, 0.0, 4.0)
	p.y = city_manager.get_terrain_height(p.x, p.z) + 0.15
	var v := traffic_manager.spawn_vehicle(veh_id, p, player.get_active_yaw(), false)
	GameState.show_toast("Vehicle Ready!", "%s parked right beside you!" % v.get_display_name(), Color(0.26, 0.92, 0.56))


func _on_deliver_car_nearby() -> void:
	var vid: String = str(GameState.vehicles_unlocked[GameState.vehicles_unlocked.size() - 1]) if not GameState.vehicles_unlocked.is_empty() else "toyota_corolla"
	_on_spawn_showroom_vehicle(vid)


func _on_start_taxi_job() -> void:
	var job := MissionData.generate_taxi_job(city_manager.manifest, player.get_active_position())
	if not job.is_empty():
		mission_manager.start_mission(job, true)


func _on_start_delivery_job() -> void:
	var job := MissionData.generate_delivery_job(city_manager.manifest, player.get_active_position())
	if not job.is_empty():
		mission_manager.start_mission(job, true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game"):
		if pause_ui.visible:
			pause_ui.close_pause()
		elif shop_ui.visible:
			shop_ui.close_modal()
		else:
			_on_open_pause()
	elif _is_paused or shop_ui.visible:
		return
	elif event.is_action_pressed("interact"):
		_on_interact_pressed()
	elif event.is_action_pressed("vehicle_toggle"):
		_on_vehicle_toggle_pressed()
	elif event.is_action_pressed("horn"):
		_on_horn_pressed()
	elif event.is_action_pressed("toggle_map"):
		hud.toggle_full_map()
	elif event.is_action_pressed("switch_character"):
		GameState.toggle_character()


func _process(delta: float) -> void:
	if _is_paused:
		return

	var pos := player.get_active_position()
	env_cycle.follow_position(pos)
	city_manager.update_streaming(delta, pos)
	traffic_manager.update_traffic(delta, pos)
	npc_manager.update_npcs(delta, pos)
	activity_manager.check_collectibles(pos)
	mission_manager.update_mission(delta, pos, player)

	if player.is_driving():
		npc_manager.check_vehicle_near_npcs(pos, player.current_vehicle.get_forward_speed())
		var near_petrol := activity_manager.find_nearest_activity(pos, 15.0)
		if not near_petrol.is_empty() and str(near_petrol.get("type", "")) == "petrol":
			hud.btn_interact.visible = true
			hud.btn_interact.text = "⛽ Refuel / Repair (E)"
		else:
			hud.btn_interact.visible = false
	else:
		_nearest_veh = traffic_manager.find_nearest_enterable_vehicle(pos, 5.8)
		_nearest_act = activity_manager.find_nearest_activity(pos, 10.5)
		_nearest_npc = npc_manager.find_nearest_npc(pos, 5.5)

		var veh_txt := ""
		if _nearest_veh != null:
			veh_txt = "🚗 Enter %s" % _nearest_veh.get_display_name()

		var int_txt := ""
		if not _nearest_act.is_empty():
			var atype := str(_nearest_act.get("type", ""))
			var icon := "⛽" if atype == "petrol" else ("🍛" if atype == "restaurant" else ("🛍" if atype == "mall" else ("🚘" if atype == "showroom" else "🌳")))
			int_txt = "%s %s" % [icon, str(_nearest_act.get("name", "Use"))]
		elif _nearest_npc != null:
			int_txt = "💬 Talk to %s" % _nearest_npc.npc_name

		hud.set_context_prompts(int_txt, veh_txt)

	# Periodic silent offline auto-save every 45 seconds
	_autosave_timer -= delta
	if _autosave_timer <= 0.0:
		_autosave_timer = 45.0
		GameState.record_city_position(city_manager.city_id, pos, player.get_active_yaw())
		GameState.save_game()


# ============================================================================
# Automated Gameplay Verification & Real 3D Screenshot Capture Suite
# ============================================================================
func _wait_frames(count: int) -> void:
	for _i in range(count):
		await get_tree().process_frame


func _save_shot(filename: String) -> void:
	await _wait_frames(5)
	var img := get_viewport().get_texture().get_image()
	if img != null:
		DirAccess.make_dir_recursive_absolute("res://docs/screenshots")
		img.save_png("res://docs/screenshots/" + filename)
		print("[SCREENSHOT SAVED] docs/screenshots/" + filename)


func _run_autotest() -> void:
	print("=== AUTOTEST START ===")
	await _wait_frames(6)
	assert(city_manager.city_id == "karachi", "Expected Karachi loaded")
	assert(city_manager.get_loaded_chunk_count() > 0, "Expected Karachi chunks streamed")
	assert(traffic_manager.vehicles.size() >= 5, "Expected Pakistani vehicles spawned")
	assert(npc_manager.npcs.size() >= 4, "Expected Pakistani NPCs spawned")
	print("[PASS] Karachi loaded: chunks=%d vehicles=%d npcs=%d" % [city_manager.get_loaded_chunk_count(), traffic_manager.vehicles.size(), npc_manager.npcs.size()])

	# Test Character Switch Muqu <-> Cuto
	GameState.toggle_character()
	await _wait_frames(3)
	assert(GameState.current_character == "cuto", "Expected Cuto after toggle")
	GameState.toggle_character()
	print("[PASS] Character switching Muqu <-> Cuto OK")

	# Test Vehicle Enter, Drive (via real touch GAS pedal!), Horn, Exit
	var v := traffic_manager.vehicles[0]
	player.enter_vehicle(v)
	hud._hold_gas = true
	v.honk_horn()
	await _wait_frames(18)
	hud._hold_gas = false
	assert(player.is_driving() and v.get_forward_speed() > 1.0, "Expected vehicle accelerating")
	player.exit_vehicle()
	assert(not player.is_driving(), "Expected clean vehicle exit")
	print("[PASS] Vehicle enter/drive/horn/exit OK (reached %.1f m/s)" % v.get_forward_speed())

	# Test A* GPS route finder over real OSM Karachi road graph
	var gps := city_manager.find_gps_route(player.global_position, Vector3(151.5, 5.5, -567.7))
	assert(gps.size() >= 3, "Expected multi-node OSM A* GPS route to Mazar-e-Quaid")
	print("[PASS] OSM A* GPS route to Mazar-e-Quaid: %d waypoints" % gps.size())

	# Test City Switch to Islamabad (single-city memory guarantee!)
	load_active_city("islamabad", false)
	await _wait_frames(6)
	assert(city_manager.city_id == "islamabad", "Expected Islamabad loaded")
	assert(city_manager.get_loaded_chunk_count() > 0, "Expected Islamabad chunks streamed")
	assert(traffic_manager.vehicles.size() >= 10, "Expected Islamabad traffic vehicles spawned")
	assert(npc_manager.npcs.size() >= 10, "Expected Islamabad NPCs spawned")
	print("[PASS] Islamabad loaded cleanly: chunks=%d vehicles=%d npcs=%d" % [city_manager.get_loaded_chunk_count(), traffic_manager.vehicles.size(), npc_manager.npcs.size()])

	# Test Offline Save & Reload
	GameState.add_money(500, "Autotest Bonus")
	var saved_ok := GameState.save_game()
	assert(saved_ok and GameState.has_save_file(), "Expected offline save JSON created")
	var loaded_ok := GameState.load_game()
	assert(loaded_ok, "Expected offline save JSON loaded")
	print("[PASS] Offline save/load verified: %s" % GameState.SAVE_PATH)
	print("=== ALL AUTOTESTS PASSED ===")
	get_tree().quit(0)


func _run_screenshot_capture() -> void:
	print("=== CAPTURING REAL 3D GAMEPLAY SCREENSHOTS ===")
	GameState.weather_mode = "clear"
	GameState.time_of_day = 10.5

	# Shot 2: Karachi — Muqu at Clifton / Teen Talwar with Pakistani Bus, Auto-Rickshaw, Civic & real OSM roads
	GameState.set_character("muqu")
	load_active_city("karachi", false)
	var teen_p := Vector3(-18.0, city_manager.get_terrain_height(-18.0, 654.0) + 0.3, 654.0)
	city_manager.prime_chunks_around(teen_p)
	player.teleport_to(teen_p, 0.25)
	player.cam_yaw = 0.25
	player.cam_pitch = -0.14
	var v_bus := traffic_manager.spawn_vehicle("pakistani_bus", teen_p + Vector3(-9.5, 0, -14.0), 0.3, false)
	var v_rick := traffic_manager.spawn_vehicle("rickshaw", teen_p + Vector3(6.5, 0, -9.0), -0.5, false)
	var v_civic := traffic_manager.spawn_vehicle("honda_civic", teen_p + Vector3(11.0, 0, -16.0), 0.1, false)
	hud.toast_panel.visible = false
	await _save_shot("02_karachi_clifton_muqu.png")
	v_bus.queue_free(); v_rick.queue_free(); v_civic.queue_free()

	# Shot 3: Karachi — Driving Toyota Corolla along avenue toward Mazar-e-Quaid at Golden Sunset!
	GameState.time_of_day = 17.6
	var mazar_p := Vector3(166.0, city_manager.get_terrain_height(166.0, -478.0) + 0.3, -478.0)
	city_manager.prime_chunks_around(mazar_p)
	player.teleport_to(mazar_p, 0.16)
	var v_cor := traffic_manager.spawn_vehicle("toyota_corolla", mazar_p, 0.16, false)
	player.enter_vehicle(v_cor)
	v_cor.forward_speed = 16.5
	player.cam_yaw = 0.16
	player.cam_pitch = -0.06
	await _save_shot("03_karachi_mazar_e_quaid_driving.png")
	player.exit_vehicle()

	# Shot 4: Karachi — Pakistani NPC Dialogue & Urdu/Roman Urdu UI!
	GameState.time_of_day = 11.2
	var npc_demo := {
		"name": "Chacha Rashid",
		"role": "rickshaw_driver",
		"raw": {
			"roman_urdu": "Assalam-o-Alaikum bhai! Karachi ka traffic dekha hai? Burns Road ki biryani khane chalna hai?",
			"urdu": "السلام علیکم بھائی! کراچی کا ٹریفک دیکھا ہے؟ برنس روڈ کی بریانی کھانے چلنا ہے؟",
			"english": "Assalam-o-Alaikum brother! Have you seen Karachi traffic? Let's head for Burns Road biryani!",
		},
	}
	hud.toast_panel.visible = false
	hud.set_modal_open(true)
	shop_ui.open_npc_dialogue(npc_demo)
	await _save_shot("04_pakistani_npc_dialogue.png")
	shop_ui.close_modal()

	# Shot 5: Islamabad — Cuto admiring iconic Faisal Mosque & 4 soaring minarets beneath Margalla Hills!
	GameState.set_character("cuto")
	GameState.time_of_day = 10.2
	load_active_city("islamabad", false)
	var fm_p := Vector3(-133.4, city_manager.get_terrain_height(-133.4, -718.0) + 0.3, -718.0)
	city_manager.prime_chunks_around(fm_p)
	player.teleport_to(fm_p, 0.0)
	player.cam_yaw = 0.0
	player.cam_pitch = 0.04
	var v_fort := traffic_manager.spawn_vehicle("toyota_fortuner", fm_p + Vector3(8.5, 0, -10.0), -0.35, false)
	var v_cd70 := traffic_manager.spawn_vehicle("honda_cd70", fm_p + Vector3(-6.0, 0, -8.0), 0.45, false)
	hud.toast_panel.visible = false
	await _save_shot("05_islamabad_faisal_mosque_cuto.png")
	v_fort.queue_free(); v_cd70.queue_free()

	# Shot 6: Islamabad — Driving Honda Civic along Blue Area / Jinnah Ave past 3-tower Centaurus Mall!
	var cent_p := Vector3(232.0, city_manager.get_terrain_height(232.0, 12.0) + 0.3, 12.0)
	city_manager.prime_chunks_around(cent_p)
	player.teleport_to(cent_p, 0.12)
	var v_civ2 := traffic_manager.spawn_vehicle("honda_civic", cent_p, 0.12, false)
	player.enter_vehicle(v_civ2)
	v_civ2.forward_speed = 19.5
	player.cam_yaw = 0.12
	player.cam_pitch = 0.04
	hud.toast_panel.visible = false
	await _save_shot("06_islamabad_centaurus_blue_area.png")
	player.exit_vehicle()

	# Shot 7: Interactive Full OSM City Map of Islamabad with A* GPS Route!
	hud.toggle_full_map()
	await _save_shot("07_islamabad_osm_full_map.png")
	hud.toggle_full_map()

	print("=== ALL 7 GAMEPLAY SCREENSHOTS CAPTURED ===")
	get_tree().quit(0)
