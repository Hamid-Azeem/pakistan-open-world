class_name MissionManager
extends Node3D
## Manages active mission objectives, multi-step checkpoints, countdown timers,
## glowing 3D world beacon pillars, and real-time OSM A* GPS route guidance.

signal mission_updated(info: Dictionary)
signal mission_completed(mission: Dictionary)

var city_manager: CityManager
var active_mission: Dictionary = {}
var current_step_idx: int = 0
var time_remaining: float = 0.0
var has_timer: bool = false

var current_target_pos: Vector3 = Vector3.ZERO
var has_target_pos: bool = false
var custom_waypoint: Vector3 = Vector3.ZERO
var has_custom_waypoint: bool = false
var gps_route: PackedVector2Array = PackedVector2Array()

var _beacon_root: Node3D
var _beacon_ring: MeshInstance3D
var _gps_refresh_timer: float = 0.0


func _ready() -> void:
	_build_beacon_visual()


func _build_beacon_visual() -> void:
	_beacon_root = Node3D.new()
	_beacon_root.visible = false
	add_child(_beacon_root)

	# Tall semi-transparent golden light pillar visible across the city skyline!
	var pillar := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 1.1
	pm.bottom_radius = 2.4
	pm.height = 55.0
	pm.radial_segments = 14
	pillar.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.84, 0.22, 0.34)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.82, 0.18)
	mat.emission_energy_multiplier = 2.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pillar.material_override = mat
	pillar.position = Vector3(0, 27.5, 0)
	_beacon_root.add_child(pillar)

	_beacon_ring = MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 4.2
	rm.bottom_radius = 4.2
	rm.height = 0.45
	rm.radial_segments = 18
	_beacon_ring.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.18, 0.96, 0.46, 0.72)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.emission_enabled = true
	rmat.emission = Color(0.18, 0.96, 0.46)
	rmat.emission_energy_multiplier = 2.4
	_beacon_ring.material_override = rmat
	_beacon_ring.position = Vector3(0, 0.45, 0)
	_beacon_root.add_child(_beacon_ring)


func setup_for_city(p_city_manager: CityManager) -> void:
	city_manager = p_city_manager
	active_mission.clear()
	has_target_pos = false
	has_custom_waypoint = false
	gps_route.clear()
	_beacon_root.visible = false

	# Auto-activate first uncompleted story mission for this city so players always have guidance!
	var list := MissionData.get_missions_for_city(city_manager.city_id)
	for m in list:
		if not GameState.completed_missions.has(str(m["id"])):
			start_mission(m, false)
			return
	mission_updated.emit(get_hud_info(Vector3.ZERO))


func start_mission(mission: Dictionary, announce: bool = true) -> void:
	if mission.is_empty():
		return
	active_mission = mission.duplicate(true)
	current_step_idx = 0
	time_remaining = float(active_mission.get("time_limit", 0.0))
	has_timer = (time_remaining > 0.0)
	GameState.active_mission_id = str(active_mission.get("id", ""))
	_resolve_current_step_target()
	_gps_refresh_timer = 0.0
	if announce:
		AudioManager.play_sfx("mission_start")
		var intro := str(active_mission.get("cuto_intro" if GameState.current_character == "cuto" else "muqu_intro", active_mission.get("desc", "")))
		GameState.show_toast("Mission: " + str(active_mission.get("title", "")), intro, Color(0.98, 0.82, 0.28))
	mission_updated.emit(get_hud_info(Vector3.ZERO))


func set_custom_waypoint(world_pos: Vector3) -> void:
	custom_waypoint = world_pos
	has_custom_waypoint = true
	_gps_refresh_timer = 0.0
	GameState.show_toast("GPS Waypoint Set", "Follow the gold route on your minimap!", Color(0.28, 0.82, 0.96))


func clear_custom_waypoint() -> void:
	has_custom_waypoint = false


func _resolve_current_step_target() -> void:
	has_target_pos = false
	_beacon_root.visible = false
	if active_mission.is_empty() or city_manager == null:
		return
	var steps: Array = active_mission.get("steps", [])
	if current_step_idx >= steps.size():
		return
	var st: Dictionary = steps[current_step_idx]
	var stype := str(st.get("type", ""))
	if stype == "goto_lm" or stype == "park_lm":
		var tid := str(st.get("target", ""))
		for lm in city_manager.manifest.get("landmarks", []):
			if str(lm["id"]) == tid:
				var x := float(lm["x"])
				var z := float(lm["z"])
				current_target_pos = Vector3(x, city_manager.get_terrain_height(x, z), z)
				has_target_pos = true
				break
	elif stype == "goto_dist":
		var did := str(st.get("target", ""))
		for d in city_manager.manifest.get("districts", []):
			if str(d["id"]) == did:
				var x := float(d["x"])
				var z := float(d["z"])
				current_target_pos = Vector3(x, city_manager.get_terrain_height(x, z), z)
				has_target_pos = true
				break
	elif stype == "goto_pos":
		var x := float(st.get("x", 0.0))
		var z := float(st.get("z", 0.0))
		current_target_pos = Vector3(x, city_manager.get_terrain_height(x, z), z)
		has_target_pos = true

	if has_target_pos:
		_beacon_root.global_position = current_target_pos
		_beacon_root.visible = true


func update_mission(delta: float, player_pos: Vector3, player_controller: PlayerController) -> void:
	if _beacon_root.visible and _beacon_ring:
		_beacon_ring.rotation.y += delta * 2.4

	# Check custom waypoint arrival
	if has_custom_waypoint and Vector2(player_pos.x - custom_waypoint.x, player_pos.z - custom_waypoint.z).length() < 26.0:
		has_custom_waypoint = false
		GameState.show_toast("Arrived!", "You reached your GPS waypoint.", Color(0.24, 0.88, 0.48))

	# Refresh A* OSM GPS route periodically
	_gps_refresh_timer -= delta
	if _gps_refresh_timer <= 0.0 and city_manager != null:
		_gps_refresh_timer = 1.25
		var nav_goal: Vector3
		var has_goal := false
		if has_custom_waypoint:
			nav_goal = custom_waypoint
			has_goal = true
		elif has_target_pos:
			nav_goal = current_target_pos
			has_goal = true
		if has_goal:
			gps_route = city_manager.find_gps_route(player_pos, nav_goal)
		else:
			gps_route.clear()

	if active_mission.is_empty():
		return

	if has_timer:
		time_remaining -= delta
		if time_remaining <= 0.0:
			GameState.show_toast("Time Up!", "Mission failed — try again from the Mission Board!", Color(0.95, 0.30, 0.25))
			active_mission.clear()
			has_target_pos = false
			_beacon_root.visible = false
			mission_updated.emit(get_hud_info(player_pos))
			return

	var steps: Array = active_mission.get("steps", [])
	if current_step_idx >= steps.size():
		return

	var st: Dictionary = steps[current_step_idx]
	var stype := str(st.get("type", ""))
	var completed_step := false

	if stype == "discover_count":
		var needed := int(str(st.get("target", "4")))
		var found: int = GameState.discovered_landmarks.get(city_manager.city_id, []).size()
		if found >= needed:
			completed_step = true
	elif has_target_pos:
		var rad := float(st.get("radius", 32.0))
		var dist := Vector2(player_pos.x - current_target_pos.x, player_pos.z - current_target_pos.z).length()
		if stype == "park_lm":
			if dist <= rad and player_controller.is_driving() and absf(player_controller.current_vehicle.get_forward_speed()) < 1.2:
				completed_step = true
		else:
			if dist <= rad:
				completed_step = true

	if completed_step:
		current_step_idx += 1
		if current_step_idx >= steps.size():
			var finished := active_mission.duplicate(true)
			if bool(finished.get("is_taxi", false)):
				GameState.stats["taxi_rides"] = int(GameState.stats.get("taxi_rides", 0)) + 1
			if bool(finished.get("is_delivery", false)):
				GameState.stats["deliveries"] = int(GameState.stats.get("deliveries", 0)) + 1
			GameState.mark_mission_completed(str(finished["id"]), int(finished.get("reward_pkr", 500)), str(finished.get("title", "")))
			active_mission.clear()
			has_target_pos = false
			_beacon_root.visible = false
			mission_completed.emit(finished)
		else:
			AudioManager.play_sfx("interact")
			_resolve_current_step_target()
			var nxt_lbl := str(steps[current_step_idx].get("label", ""))
			GameState.show_toast("Objective Updated", nxt_lbl, Color(0.95, 0.80, 0.30))

	mission_updated.emit(get_hud_info(player_pos))


func get_hud_info(player_pos: Vector3) -> Dictionary:
	if active_mission.is_empty():
		return {"active": false, "title": "Free Roam", "objective": "Explore the city or open Missions!", "distance": -1, "timer": -1.0}
	var steps: Array = active_mission.get("steps", [])
	var obj := ""
	if current_step_idx < steps.size():
		var st: Dictionary = steps[current_step_idx]
		obj = str(st.get("label", ""))
		if str(st.get("type", "")) == "discover_count" and city_manager != null:
			var found: int = GameState.discovered_landmarks.get(city_manager.city_id, []).size()
			obj += " (%d/%s)" % [found, str(st.get("target", "4"))]
	var dist := -1
	if has_target_pos:
		dist = int(round(Vector2(player_pos.x - current_target_pos.x, player_pos.z - current_target_pos.z).length()))
	return {
		"active": true,
		"title": str(active_mission.get("title", "")),
		"category": str(active_mission.get("category", "Story")),
		"objective": obj,
		"distance": dist,
		"timer": time_remaining if has_timer else -1.0,
		"reward": int(active_mission.get("reward_pkr", 0)),
	}
