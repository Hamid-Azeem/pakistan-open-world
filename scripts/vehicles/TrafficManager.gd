class_name TrafficManager
extends Node3D
## Manages dynamic AI Pakistani road traffic, parked street vehicles,
## showroom spawns, and nearest-vehicle discovery for GTA-style enter/exit.

signal any_horn_honked(pos: Vector3, horn_type: String)

var city_manager: CityManager
var vehicles: Array[VehicleController] = []
var _spawn_timer: float = 0.0
var _is_night: bool = false
var _road_wetness: float = 0.0


func setup_for_city(p_city_manager: CityManager, spawn_pos: Vector3) -> void:
	clear_all()
	city_manager = p_city_manager

	var starter_fleet := [
		["toyota_corolla", Vector3(10.0, 0.0, 6.0), 0.2],
		["suzuki_mehran", Vector3(-12.0, 0.0, 8.0), -0.4],
		["rickshaw", Vector3(14.0, 0.0, -8.0), 1.2],
		["honda_cd70", Vector3(-9.0, 0.0, -6.0), 0.8],
		["bedford_truck" if city_manager.city_id == "karachi" else "toyota_fortuner", Vector3(24.0, 0.0, 14.0), 0.0],
		["rescue_ambulance", Vector3(-22.0, 0.0, -14.0), 0.5],
	]
	for item in starter_fleet:
		var pos := spawn_pos + (item[1] as Vector3)
		pos.y = city_manager.get_terrain_height(pos.x, pos.z) + 0.12
		spawn_vehicle(str(item[0]), pos, float(item[2]), false)

	var initial_count := 18 if city_manager.city_id == "karachi" else 14
	for _i in range(initial_count):
		_try_spawn_ai_vehicle(spawn_pos, 35.0, 210.0)


func clear_all() -> void:
	for v in vehicles:
		if is_instance_valid(v):
			v.queue_free()
	vehicles.clear()


func spawn_vehicle(veh_id: String, pos: Vector3, yaw: float = 0.0, is_ai: bool = false) -> VehicleController:
	var v := VehicleController.new()
	add_child(v)
	v.setup(veh_id, city_manager, -1, is_ai)
	v.global_position = pos
	v.rotation.y = yaw
	v.sync_night_lights(_is_night)
	v.road_wetness = _road_wetness
	v.horn_honked.connect(_on_vehicle_horn)
	vehicles.append(v)
	return v


func _on_vehicle_horn(pos: Vector3, htype: String) -> void:
	any_horn_honked.emit(pos, htype)


func set_night_state(is_night: bool) -> void:
	_is_night = is_night
	for v in vehicles:
		if is_instance_valid(v):
			v.sync_night_lights(is_night)


func set_road_wetness(wet: float) -> void:
	_road_wetness = wet
	for v in vehicles:
		if is_instance_valid(v):
			v.road_wetness = wet


func update_traffic(delta: float, player_pos: Vector3) -> void:
	if city_manager == null or city_manager.graph_nodes.is_empty():
		return

	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return
	_spawn_timer = 1.4

	# Recycle far-away AI vehicles to maintain mobile FPS & keep traffic dense around player
	var ai_count := 0
	var max_dist := 270.0
	for i in range(vehicles.size() - 1, -1, -1):
		var v := vehicles[i]
		if not is_instance_valid(v):
			vehicles.remove_at(i)
			continue
		if v.is_player_controlled:
			continue
		if v.is_ai_traffic:
			if v.global_position.distance_to(player_pos) > max_dist:
				v.queue_free()
				vehicles.remove_at(i)
			else:
				ai_count += 1

	var target_ai := 18 if city_manager.city_id == "karachi" else 13
	if GameState.settings.get("graphics_quality", "medium") == "low":
		target_ai = 9

	if ai_count < target_ai:
		_try_spawn_ai_vehicle(player_pos, 75.0, 220.0)


func _try_spawn_ai_vehicle(center: Vector3, min_r: float, max_r: float) -> void:
	var nodes: Array = city_manager.graph_nodes
	if nodes.size() < 4:
		return

	var pool: Array = VehicleCatalog.KARACHI_TRAFFIC_POOL if city_manager.city_id == "karachi" else VehicleCatalog.ISLAMABAD_TRAFFIC_POOL
	var min_r2 := min_r * min_r
	var max_r2 := max_r * max_r
	var local_candidates: Array[int] = []
	var start_idx := randi() % nodes.size()
	var step := maxi(1, int(nodes.size() / 420))
	for k in range(mini(nodes.size(), 420)):
		var nid := (start_idx + k * step) % nodes.size()
		var np: Array = nodes[nid]
		var dx := float(np[0]) - center.x
		var dz := float(np[1]) - center.z
		var d2 := dx * dx + dz * dz
		if d2 >= min_r2 and d2 <= max_r2:
			local_candidates.append(nid)
			if local_candidates.size() >= 24:
				break

	if local_candidates.is_empty():
		return

	for _attempt in range(mini(12, local_candidates.size())):
		var nid: int = local_candidates[randi() % local_candidates.size()]
		var np: Array = nodes[nid]
		var pos := Vector3(float(np[0]), 0.0, float(np[1]))
		var adj: Array = city_manager.graph_adj.get(nid, [])
		if adj.is_empty():
			continue
		var crowded := false
		for ev in vehicles:
			if is_instance_valid(ev) and ev.global_position.distance_to(pos) < 16.0:
				crowded = true
				break
		if crowded:
			continue

		var next_id: int = int(adj[randi() % adj.size()][0])
		var nxt_p: Array = nodes[next_id]
		var dir := Vector2(float(nxt_p[0]) - pos.x, float(nxt_p[1]) - pos.z)
		var yaw := atan2(-dir.x, -dir.y)
		pos.y = city_manager.get_terrain_height(pos.x, pos.z) + 0.12
		var vid: String = pool[randi() % pool.size()]
		var v := spawn_vehicle(vid, pos, yaw, true)
		v.ai_prev_node = nid
		v.ai_target_node = next_id
		return


func find_nearest_enterable_vehicle(player_pos: Vector3, max_dist: float = 5.6) -> VehicleController:
	var best: VehicleController = null
	var best_d := max_dist
	for v in vehicles:
		if not is_instance_valid(v) or v.is_player_controlled:
			continue
		var d := player_pos.distance_to(v.global_position)
		if d < best_d:
			best_d = d
			best = v
	return best
