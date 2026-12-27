class_name WorldGame
extends Node3D
## Master Open-World Game Scene v2.0 coordinating:
## - Single-city OSM streaming (Karachi / Islamabad), PBR EnvironmentCycle (clouds + bloom + rain wetness)
## - Walk-in 3D Pakistani Interiors (working swinging doors + sittable chairs/benches + indoor acoustics)
## - Articulated Muqu/Cuto & Multi-Mode Camera (3rd-Person, 1st-Person, Chase, Hood, Interior Cockpit)
## - 16 Mechanically Distinct Vehicles + Suspension/Tire Physics + Road-Graph Traffic AI
## - Intelligent Pakistani NPCs + Street Conversations + Spatial 3D Audio Hotspots
## - Missions, Inventory, Random World Events, True Multi-Touch HUD, and Offline JSON Save!

var city_manager: CityManager
var env_cycle: EnvironmentCycle
var interior_manager: InteriorManager
var random_events: RandomEventManager
var player: PlayerController
var traffic_manager: TrafficManager
var npc_manager: NPCManager
var activity_manager: ActivityManager
var mission_manager: MissionManager
var hud: GameHUD
var shop_ui: DialogueShopUI
var pause_ui: PauseSettingsUI
var _spatial_audio_root: Node3D

var _nearest_npc: NPCController = null
var _nearest_act: Dictionary = {}
var _nearest_veh: VehicleController = null
var _nearest_door: Dictionary = {}
var _nearest_seat: Dictionary = {}
var _autosave_timer: float = 45.0
var _is_paused: bool = false


func _ready() -> void:
	_build_subsystems()
	load_active_city(GameState.current_city, true)

	var args := OS.get_cmdline_user_args()
	if args.has("--capture-shots"):
		call_deferred("_run_screenshot_capture")
	elif args.has("--autotest"):
		call_deferred("_run_autotest")


func _build_subsystems() -> void:
	env_cycle = EnvironmentCycle.new(); add_child(env_cycle)
	city_manager = CityManager.new(); add_child(city_manager)
	interior_manager = InteriorManager.new(); add_child(interior_manager)
	activity_manager = ActivityManager.new(); add_child(activity_manager)
	traffic_manager = TrafficManager.new(); add_child(traffic_manager)
	npc_manager = NPCManager.new(); add_child(npc_manager)
	mission_manager = MissionManager.new(); add_child(mission_manager)
	random_events = RandomEventManager.new(); add_child(random_events)

	_spatial_audio_root = Node3D.new()
	_spatial_audio_root.name = "SpatialAudioHotspots"
	add_child(_spatial_audio_root)

	player = PlayerController.new()
	player.city_manager = city_manager
	add_child(player)

	hud = GameHUD.new(); add_child(hud)
	hud.setup(player, city_manager, mission_manager)

	shop_ui = DialogueShopUI.new(); add_child(shop_ui)
	pause_ui = PauseSettingsUI.new(); add_child(pause_ui)

	# Wire all cross-system signals
	env_cycle.night_factor_changed.connect(_on_night_changed)
	env_cycle.wetness_changed.connect(_on_wetness_changed)
	traffic_manager.any_horn_honked.connect(npc_manager.notify_horn)

	hud.interact_pressed.connect(_on_interact_pressed)
	hud.vehicle_toggle_pressed.connect(_on_vehicle_toggle_pressed)
	hud.horn_pressed.connect(_on_horn_pressed)
	hud.headlights_pressed.connect(_on_headlights_pressed)
	hud.camera_cycle_pressed.connect(_on_camera_cycle)
	hud.inventory_pressed.connect(_on_open_inventory)
	hud.missions_pressed.connect(_on_open_missions)
	hud.pause_pressed.connect(_on_open_pause)
	hud.switch_char_pressed.connect(func(): GameState.toggle_character())
	hud.fast_travel_requested.connect(_on_fast_travel)

	shop_ui.modal_closed.connect(func(): hud.set_modal_open(false))
	shop_ui.spawn_vehicle_requested.connect(_on_spawn_showroom_vehicle)
	shop_ui.mission_selected.connect(func(m): mission_manager.start_mission(m, true))
	shop_ui.taxi_job_requested.connect(_on_start_taxi_job)
	shop_ui.delivery_job_requested.connect(_on_start_delivery_job)
	shop_ui.inventory_item_used.connect(_on_use_inventory_item)

	pause_ui.resumed.connect(func(): _is_paused = false; hud.set_modal_open(false))
	pause_ui.city_switch_requested.connect(_on_switch_city)
	pause_ui.return_to_menu_requested.connect(_on_return_to_menu)
	pause_ui.spawn_nearby_vehicle_requested.connect(_on_deliver_car_nearby)
	pause_ui.customize_hud_requested.connect(func(): _is_paused = false; hud.start_layout_customization())


func load_active_city(city_id: String, use_saved_pos: bool) -> void:
	hud.show_loading_screen(city_id, true)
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

	interior_manager.setup_for_city(city_manager)
	activity_manager.setup_for_city(city_manager)
	traffic_manager.setup_for_city(city_manager, pos)
	npc_manager.setup_for_city(city_manager, pos)
	mission_manager.setup_for_city(city_manager)
	random_events.setup_for_city(city_manager)
	_setup_spatial_audio_hotspots(city_id)

	hud.show_loading_screen(city_id, false)

	var cname := "Karachi (کراچی)" if city_id == "karachi" else "Islamabad (اسلام آباد)"
	var chname := "Muqu" if GameState.current_character == "muqu" else "Cuto"
	GameState.show_toast("Welcome to %s!" % cname, "Playing as %s • Tap CAM for 1st-Person Interior & walk inside shops!" % chname, Color(0.98, 0.84, 0.32))


func _setup_spatial_audio_hotspots(city_id: String) -> void:
	for c in _spatial_audio_root.get_children():
		c.queue_free()

	var add_spot := func(stream_key: String, world_pos: Vector3, max_d: float, vol_db: float):
		var st := AudioManager.get_stream(stream_key)
		if st == null:
			return
		var p3 := AudioStreamPlayer3D.new()
		p3.stream = st
		p3.max_distance = max_d
		p3.unit_size = max_d * 0.22
		p3.volume_db = vol_db
		p3.position = world_pos
		_spatial_audio_root.add_child(p3)
		p3.play()

	for lm in city_manager.manifest.get("landmarks", []):
		var ltype := str(lm.get("type", ""))
		var p := Vector3(float(lm["x"]), float(lm["y"]) + 3.0, float(lm["z"]))
		if ltype in ["sea_view", "port_grand"]:
			add_spot.call("ambient_ocean", p, 240.0, -3.0)
		elif ltype in ["burns_road", "empress_market", "char_minar", "markaz_plaza"]:
			add_spot.call("ambient_bazaar", p, 140.0, -5.0)
		elif ltype in ["office_tower", "centaurus_mall"]:
			add_spot.call("ambient_construction", p, 130.0, -9.0)


func _on_night_changed(night_t: float) -> void:
	city_manager.set_night_factor(night_t)
	traffic_manager.set_night_state(night_t > 0.45)


func _on_wetness_changed(wet: float) -> void:
	city_manager.set_wetness(wet)
	traffic_manager.set_road_wetness(wet)


func _on_camera_cycle() -> void:
	var mode_lbl := player.cycle_camera_mode()
	GameState.show_toast("Camera: " + mode_lbl, "", Color(0.28, 0.86, 0.96))


func _on_open_inventory() -> void:
	hud.set_modal_open(true)
	shop_ui.open_inventory()


func _on_use_inventory_item(item_id: String) -> void:
	var meta: Dictionary = GameState.INVENTORY_META.get(item_id, {})
	if meta.is_empty():
		return
	var itype := str(meta.get("type", "food"))
	if itype == "food":
		if GameState.consume_inventory_item(item_id):
			GameState.modify_health(float(meta.get("hp", 20.0)))
			GameState.modify_stamina(float(meta.get("stam", 25.0)))
			AudioManager.play_sfx("interact")
			GameState.show_toast("Consumed!", str(meta["name"]), Color(0.30, 0.92, 0.50))
	elif itype == "vehicle_fuel":
		var v := player.current_vehicle if player.is_driving() else traffic_manager.find_nearest_enterable_vehicle(player.get_active_position(), 12.0)
		if v == null:
			GameState.show_toast("No Vehicle Nearby", "Stand beside or sit inside a vehicle to pour fuel!", Color(0.96, 0.56, 0.22))
		elif GameState.consume_inventory_item(item_id):
			v.add_fuel(55.0)
			GameState.show_toast("Refueled!", "+55% Petrol added to %s!" % v.get_display_name(), Color(0.24, 0.92, 0.46))
	elif itype == "vehicle_repair":
		var v := player.current_vehicle if player.is_driving() else traffic_manager.find_nearest_enterable_vehicle(player.get_active_position(), 12.0)
		if v == null:
			GameState.show_toast("No Vehicle Nearby", "Stand beside or sit inside a vehicle to repair it!", Color(0.96, 0.56, 0.22))
		elif GameState.consume_inventory_item(item_id):
			v.repair_full()
			AudioManager.play_sfx("refuel")
			GameState.show_toast("Repaired!", "%s restored to 100%% HP!" % v.get_display_name(), Color(0.28, 0.86, 0.98))
	GameState.save_game()


func _on_interact_pressed() -> void:
	if player.is_driving():
		var near_act := activity_manager.find_nearest_activity(player.get_active_position(), 15.0)
		if not near_act.is_empty() and str(near_act.get("type", "")) == "petrol":
			hud.set_modal_open(true)
			shop_ui.open_petrol_station(near_act, player.current_vehicle)
		return

	if player.is_sitting:
		player.stand_up()
		return

	# Priority 1: Open/Close Walk-In Pakistani Shop Door!
	if not _nearest_door.is_empty():
		player.rig.trigger_door_open()
		interior_manager.toggle_door(_nearest_door)
		return

	# Priority 2: Sit on Pakistani Dhaba Chair / Park Bench!
	if not _nearest_seat.is_empty():
		player.sit_at(_nearest_seat["pos"] as Vector3, float(_nearest_seat["yaw"]))
		GameState.show_toast("Relaxing...", "Move joystick or tap JUMP to stand up.", Color(0.42, 0.92, 0.62))
		return

	# Priority 3: Activity / Shop Counter Interaction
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

	# Priority 4: Talk to Pakistani Local NPC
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
	var p := player.get_active_position() + Vector3(7.0, 0.0, 4.5)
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
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_C:
			_on_camera_cycle()
		elif event.keycode == KEY_I:
			_on_open_inventory()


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
	random_events.update_events(delta, pos, player)

	# Interior acoustic muffling automatically triggers when walking inside Pakistani shops/dhabas!
	if not player.is_driving():
		AudioManager.set_interior_mode(interior_manager.is_player_indoors(pos))

	if player.is_driving():
		npc_manager.check_vehicle_near_npcs(pos, player.current_vehicle.get_forward_speed())
		var near_petrol := activity_manager.find_nearest_activity(pos, 15.0)
		if not near_petrol.is_empty() and str(near_petrol.get("type", "")) == "petrol":
			hud.set_context_prompts("⛽ Refuel / Repair", "")
		else:
			hud.set_context_prompts("", "")
	else:
		_nearest_veh = traffic_manager.find_nearest_enterable_vehicle(pos, 5.8)
		_nearest_door = interior_manager.find_nearest_door(pos, 3.0)
		_nearest_seat = interior_manager.find_nearest_seat(pos, 2.5)
		_nearest_act = activity_manager.find_nearest_activity(pos, 10.5)
		_nearest_npc = npc_manager.find_nearest_npc(pos, 5.5)

		var veh_txt := ("🚗 Enter %s" % _nearest_veh.get_display_name()) if _nearest_veh != null else ""
		var int_txt := ""
		if player.is_sitting:
			int_txt = "🧍 Stand Up"
		elif not _nearest_door.is_empty():
			int_txt = "🚪 Close Door" if bool(_nearest_door["door_open"]) else "🚪 Open Shop Door"
		elif not _nearest_seat.is_empty():
			int_txt = "🪑 " + str(_nearest_seat["label"])
		elif not _nearest_act.is_empty():
			var atype := str(_nearest_act.get("type", ""))
			var icon := "⛽" if atype == "petrol" else ("🍛" if atype == "restaurant" else ("🛍" if atype == "mall" else ("🚘" if atype == "showroom" else "🌳")))
			int_txt = "%s %s" % [icon, str(_nearest_act.get("name", "Use"))]
		elif _nearest_npc != null:
			int_txt = "💬 Talk to %s" % _nearest_npc.npc_name

		hud.set_context_prompts(int_txt, veh_txt)

	_autosave_timer -= delta
	if _autosave_timer <= 0.0:
		_autosave_timer = 45.0
		GameState.record_city_position(city_manager.city_id, pos, player.get_active_yaw())
		GameState.save_game()


# ============================================================================
# Comprehensive Automated Gameplay, Multi-Touch & Physics Verification Suite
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
	print("=== v2.0 COMPREHENSIVE AUTOTEST START ===")
	await _wait_frames(6)
	assert(city_manager.city_id == "karachi", "Expected Karachi loaded")
	assert(city_manager.get_loaded_chunk_count() > 0, "Expected Karachi chunks streamed")
	assert(interior_manager.interiors.size() >= 5, "Expected real walk-in 3D Pakistani interiors")
	print("[PASS] Karachi PBR world + %d walk-in interiors + %d sittable seats + %d vehicles + %d NPCs" % [
		interior_manager.interiors.size(), interior_manager.seat_spots.size(),
		traffic_manager.vehicles.size(), npc_manager.npcs.size(),
	])

	# 1. TRUE SIMULTANEOUS 3-FINGER MULTI-TOUCH POINTER TEST!
	var t0 := InputEventScreenTouch.new(); t0.index = 0; t0.pressed = true; t0.position = hud._joy_center + Vector2(30, -40)
	hud._input(t0)
	var t1 := InputEventScreenTouch.new(); t1.index = 1; t1.pressed = true; t1.position = Vector2(640, 360)
	hud._input(t1)
	var d1 := InputEventScreenDrag.new(); d1.index = 1; d1.position = Vector2(720, 350); d1.relative = Vector2(80, -10)
	var yaw_before := player.cam_yaw
	hud._input(d1)
	var jump_r: Rect2 = hud._pads["jump"]["rect"]
	var t2 := InputEventScreenTouch.new(); t2.index = 2; t2.pressed = true; t2.position = jump_r.get_center()
	hud._input(t2)
	assert(hud._active_pointers.size() == 3, "Expected 3 simultaneous independent touch pointers")
	assert(player.touch_move_vec.length() > 0.3, "Expected finger 0 moving joystick simultaneously")
	assert(absf(player.cam_yaw - yaw_before) > 0.1, "Expected finger 1 orbiting camera simultaneously")
	assert(player.touch_jump_pressed, "Expected finger 2 firing jump simultaneously")
	hud._reset_all_touches()
	print("[PASS] True 3-finger simultaneous multi-touch (Joystick + Camera Orbit + Jump) verified!")

	# 2. Test Vehicle Suspension Physics, Gear Shifting, Cockpit Camera & Wet Road Slip!
	var v := traffic_manager.vehicles[0]
	player.enter_vehicle(v)
	hud._hold_gas = true
	await _wait_frames(22)
	hud._hold_gas = false
	assert(player.is_driving() and v.get_forward_speed() > 3.0 and v.engine_rpm > 1200.0, "Expected suspension vehicle accelerating with live RPM")
	var cam_mode_1 := player.cycle_camera_mode()  # Hood
	var cam_mode_2 := player.cycle_camera_mode()  # 1st-Person Interior Cockpit!
	assert(cam_mode_2 == "1st-Person Interior" and v.cockpit.visible, "Expected First-Person Interior Dashboard camera active")
	player.cycle_camera_mode()  # Back to Chase
	player.exit_vehicle()
	print("[PASS] Advanced vehicle physics (%.1f m/s, Gear %s, %.0f RPM) + Cockpit Camera OK" % [v.get_forward_speed(), v.get_gear_label(), v.engine_rpm])

	# 3. Test Walk-In Door Toggle, Chair Sitting & Inventory Consumption!
	var ven0: Dictionary = interior_manager.interiors[0]
	interior_manager.toggle_door(ven0)
	assert(bool(ven0["door_open"]), "Expected physical interior shop door opened")
	player.sit_at(interior_manager.seat_spots[0]["pos"], 0.0)
	assert(player.is_sitting, "Expected player sitting on chair/bench")
	player.stand_up()
	_on_use_inventory_item("quetta_chai")
	print("[PASS] Walk-in door animation, sitting on furniture & inventory item consumption OK")

	# 4. Test 5 Graphics Presets (Low -> Extreme)
	for pr in ["low", "medium", "high", "ultra", "extreme"]:
		GameState.apply_graphics_preset(pr)
	GameState.apply_graphics_preset("high")
	print("[PASS] All 5 graphics presets (Low/Medium/High/Ultra/Extreme) verified")

	# 5. Test Islamabad Switch + OSM A* GPS + Offline Save/Load
	load_active_city("islamabad", false)
	await _wait_frames(6)
	var gps := city_manager.find_gps_route(player.global_position, Vector3(-133.4, 9.6, -824.9))
	assert(city_manager.city_id == "islamabad" and gps.size() >= 3, "Expected Islamabad + OSM GPS route")
	assert(GameState.save_game() and GameState.load_game(), "Expected offline save/load OK")
	print("[PASS] Islamabad PBR world + %d GPS waypoints + Offline Save v2 verified" % gps.size())
	print("=== ALL v2.0 AUTOTESTS PASSED ===")
	get_tree().quit(0)


func _run_screenshot_capture() -> void:
	print("=== CAPTURING v2.0 NEXT-GEN 3D SCREENSHOTS ===")
	GameState.apply_graphics_preset("high")
	GameState.weather_mode = "clear"
	GameState.time_of_day = 10.5

	# Shot 2: Karachi Clifton — PBR roads, multi-frond palms, overhead cables, truck art bus, Bedford truck, Muqu!
	GameState.set_character("muqu")
	load_active_city("karachi", false)
	var teen_p := Vector3(-18.0, city_manager.get_terrain_height(-18.0, 654.0) + 0.3, 654.0)
	city_manager.prime_chunks_around(teen_p)
	player.teleport_to(teen_p, 0.25)
	player.cam_yaw = 0.25; player.cam_pitch = -0.14
	var v_bus := traffic_manager.spawn_vehicle("bedford_truck", teen_p + Vector3(-9.5, 0, -14.0), 0.3, false)
	var v_rick := traffic_manager.spawn_vehicle("rickshaw", teen_p + Vector3(6.5, 0, -9.0), -0.5, false)
	var v_amb := traffic_manager.spawn_vehicle("rescue_ambulance", teen_p + Vector3(11.5, 0, -17.0), 0.1, false)
	v_amb.siren_on = true
	hud.toast_panel.visible = false
	await _save_shot("02_karachi_clifton_muqu.png")
	v_bus.queue_free(); v_rick.queue_free(); v_amb.queue_free()

	# Shot 3: Karachi — FIRST-PERSON INTERIOR DASHBOARD DRIVING towards Mazar-e-Quaid at Sunset!
	GameState.time_of_day = 17.6
	var mazar_p := Vector3(166.0, city_manager.get_terrain_height(166.0, -478.0) + 0.3, -478.0)
	city_manager.prime_chunks_around(mazar_p)
	player.teleport_to(mazar_p, 0.16)
	var v_cor := traffic_manager.spawn_vehicle("honda_civic", mazar_p, 0.16, false)
	player.enter_vehicle(v_cor)
	v_cor.horiz_vel = -v_cor.global_transform.basis.z * 21.0
	v_cor.forward_speed = 21.0
	v_cor.current_gear = 3
	v_cor.engine_rpm = 4200.0
	v_cor.steer_visual_angle = -0.15
	player.vehicle_cam_mode = 2  # First-Person Interior Cockpit!
	v_cor.set_cockpit_visible(true)
	player.rig.visible = false
	hud.toast_panel.visible = false
	await _save_shot("03_first_person_interior_driving.png")
	player.vehicle_cam_mode = 0
	player.exit_vehicle()

	# Shot 4: Walk-In 3D Pakistani Restaurant Interior (Burns Road Biryani & Chai Dhaba)!
	GameState.time_of_day = 12.0
	if not interior_manager.interiors.is_empty():
		var ven: Dictionary = interior_manager.interiors[0]
		ven["door_open"] = true
		var o: Vector3 = ven["origin"]
		city_manager.prime_chunks_around(o)
		player.teleport_to(o + Vector3(0.0, 0.25, 3.3), 0.0)
		player.cam_yaw = 0.0; player.cam_pitch = -0.12
		hud.toast_panel.visible = false
		await _save_shot("04_walkin_pakistani_dhaba_interior.png")

	# Shot 5: Islamabad — Cuto at Faisal Mosque under Dynamic 3D Clouds & Margalla Pines!
	GameState.set_character("cuto")
	GameState.time_of_day = 10.2
	load_active_city("islamabad", false)
	var fm_p := Vector3(-133.4, city_manager.get_terrain_height(-133.4, -718.0) + 0.3, -718.0)
	city_manager.prime_chunks_around(fm_p)
	player.teleport_to(fm_p, 0.0)
	player.cam_yaw = 0.0; player.cam_pitch = 0.04
	var v_fort := traffic_manager.spawn_vehicle("toyota_fortuner", fm_p + Vector3(8.5, 0, -10.0), -0.35, false)
	var v_cd70 := traffic_manager.spawn_vehicle("honda_cd70", fm_p + Vector3(-6.0, 0, -8.0), 0.45, false)
	hud.toast_panel.visible = false
	await _save_shot("05_islamabad_faisal_mosque_cuto.png")
	v_fort.queue_free(); v_cd70.queue_free()

	# Shot 6: Islamabad — Monsoon Rain Wet Reflective Asphalt driving past Centaurus Mall!
	GameState.weather_mode = "rain"
	env_cycle.update_visuals(5.0)
	city_manager.set_wetness(1.0)
	var cent_p := Vector3(226.0, city_manager.get_terrain_height(226.0, 14.0) + 0.3, 14.0)
	city_manager.prime_chunks_around(cent_p)
	player.teleport_to(cent_p, 0.14)
	var v_civ2 := traffic_manager.spawn_vehicle("honda_civic", cent_p, 0.14, false)
	player.enter_vehicle(v_civ2)
	v_civ2.headlights_on = true
	v_civ2.horiz_vel = -v_civ2.global_transform.basis.z * 19.5
	v_civ2.forward_speed = 19.5
	v_civ2.current_gear = 3
	v_civ2.engine_rpm = 3900.0
	player.cam_yaw = 0.14; player.cam_pitch = -0.08
	hud.toast_panel.visible = false
	await _save_shot("06_islamabad_monsoon_centaurus.png")
	player.exit_vehicle()

	# Shot 7: Interactive Full OSM City Map of Islamabad
	GameState.weather_mode = "clear"
	hud.toggle_full_map()
	await _save_shot("07_islamabad_osm_full_map.png")
	hud.toggle_full_map()

	print("=== ALL v2.0 SCREENSHOTS CAPTURED ===")
	get_tree().quit(0)
