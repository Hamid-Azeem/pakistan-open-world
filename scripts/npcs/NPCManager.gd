class_name NPCManager
extends Node3D
## Dynamically streams lively Pakistani pedestrians around the player,
## relays horn & vehicle proximity reactions, and finds nearest NPC to talk to.

var city_manager: CityManager
var npcs: Array[NPCController] = []
var _rng := RandomNumberGenerator.new()
var _tick_timer: float = 0.0


func setup_for_city(p_city_manager: CityManager, spawn_pos: Vector3) -> void:
	clear_all()
	city_manager = p_city_manager
	_rng.seed = 2026 if city_manager.city_id == "karachi" else 7304

	# Spawn 4 friendly Pakistani locals nearby on start so the city feels immediately alive!
	for i in range(4):
		var ang := i * TAU / 4.0 + 0.4
		var p := spawn_pos + Vector3(cos(ang) * randf_range(7.0, 14.0), 0.0, sin(ang) * randf_range(7.0, 14.0))
		p.y = city_manager.get_terrain_height(p.x, p.z)
		var nid := city_manager.find_nearest_road_node(p)
		_spawn_npc(p, nid)

	var init_count := 16 if city_manager.city_id == "karachi" else 12
	for _i in range(init_count):
		_try_spawn_npc(spawn_pos, 18.0, 110.0)


func clear_all() -> void:
	for n in npcs:
		if is_instance_valid(n):
			n.queue_free()
	npcs.clear()


func _spawn_npc(pos: Vector3, node_id: int) -> NPCController:
	var n := NPCController.new()
	add_child(n)
	n.setup(city_manager, _rng, pos, node_id)
	npcs.append(n)
	return n


func notify_horn(horn_pos: Vector3, _horn_type: String) -> void:
	for n in npcs:
		if is_instance_valid(n) and n.global_position.distance_to(horn_pos) < 18.0:
			n.react_to_horn(horn_pos)


func check_vehicle_near_npcs(veh_pos: Vector3, veh_speed: float) -> void:
	if absf(veh_speed) < 3.5:
		return
	for n in npcs:
		if not is_instance_valid(n):
			continue
		var d := n.global_position.distance_to(veh_pos)
		if d < 3.0:
			n.react_to_collision(veh_pos)
			AudioManager.play_sfx("interact", 0.15)
		elif d < 7.0 and absf(veh_speed) > 9.0:
			n.react_to_horn(veh_pos)


func update_npcs(delta: float, player_pos: Vector3) -> void:
	if city_manager == null or city_manager.graph_nodes.is_empty():
		return
	_tick_timer -= delta
	if _tick_timer > 0.0:
		return
	_tick_timer = 1.6

	for i in range(npcs.size() - 1, -1, -1):
		var n := npcs[i]
		if not is_instance_valid(n):
			npcs.remove_at(i)
			continue
		if n.global_position.distance_to(player_pos) > 145.0:
			n.queue_free()
			npcs.remove_at(i)

	var target := 20 if city_manager.city_id == "karachi" else 14
	if GameState.settings.get("graphics_quality", "medium") == "low":
		target = 10
	if npcs.size() < target:
		_try_spawn_npc(player_pos, 28.0, 105.0)


func _try_spawn_npc(center: Vector3, min_r: float, max_r: float) -> void:
	var nodes: Array = city_manager.graph_nodes
	if nodes.is_empty():
		return
	var min_r2 := min_r * min_r
	var max_r2 := max_r * max_r
	var start_idx := _rng.randi() % nodes.size()
	var step := maxi(1, int(nodes.size() / 480))
	for k in range(mini(nodes.size(), 480)):
		var nid := (start_idx + k * step) % nodes.size()
		var np: Array = nodes[nid]
		var px := float(np[0]) + _rng.randf_range(-6.0, 6.0)
		var pz := float(np[1]) + _rng.randf_range(-6.0, 6.0)
		var dx := px - center.x
		var dz := pz - center.z
		var d2 := dx * dx + dz * dz
		if d2 >= min_r2 and d2 <= max_r2:
			var pos := Vector3(px, city_manager.get_terrain_height(px, pz), pz)
			_spawn_npc(pos, nid)
			return


func find_nearest_npc(player_pos: Vector3, max_dist: float = 5.5) -> NPCController:
	var best: NPCController = null
	var best_d := max_dist
	for n in npcs:
		if not is_instance_valid(n):
			continue
		var d := player_pos.distance_to(n.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best
