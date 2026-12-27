class_name CityManager
extends Node3D
## Loads STRICTLY ONE Pakistani city (Karachi OR Islamabad) into memory at a time.
## Streams 250m x 250m OSM spatial chunks smoothly around the player, constructs
## iconic hero landmarks, renders the Arabian Sea (Karachi) or Margalla Hills
## skyline (Islamabad), and runs A* GPS pathfinding over the real OSM road graph.

signal city_loaded(city_id: String, manifest: Dictionary)
signal district_changed(district_name: String, urdu_name: String)

var city_id: String = ""
var manifest: Dictionary = {}
var chunk_size: float = 250.0
var bounds: Dictionary = {"min_x": -1800.0, "max_x": 1800.0, "min_z": -1800.0, "max_z": 1800.0}

var chunk_builder: ChunkBuilder
var _chunks_root: Node3D
var _landmarks_root: Node3D
var _backdrop_root: Node3D
var _loaded_chunks: Dictionary = {}  # "cx_cz" -> Node3D
var _available_chunks: Dictionary = {}  # "cx_cz" -> true
var _chunk_queue: Array[String] = []
var _last_player_chunk := Vector2i(99999, 99999)
var _last_district_id: String = ""

# Road graph adjacency for A* GPS navigation & Traffic AI
var graph_nodes: Array = []
var graph_adj: Dictionary = {}  # node_idx -> Array of [neighbor_idx, dist, road_class]
var _signal_timer: float = 0.0
var ns_green_phase: bool = true


func _ready() -> void:
	_chunks_root = Node3D.new()
	_chunks_root.name = "Chunks"
	add_child(_chunks_root)

	_landmarks_root = Node3D.new()
	_landmarks_root.name = "Landmarks"
	add_child(_landmarks_root)

	_backdrop_root = Node3D.new()
	_backdrop_root.name = "Backdrop"
	add_child(_backdrop_root)


func unload_city() -> void:
	_chunk_queue.clear()
	for key in _loaded_chunks.keys():
		var n: Node = _loaded_chunks[key]
		if is_instance_valid(n):
			n.queue_free()
	_loaded_chunks.clear()
	_available_chunks.clear()
	for c in _landmarks_root.get_children():
		c.queue_free()
	for c in _backdrop_root.get_children():
		c.queue_free()
	graph_nodes.clear()
	graph_adj.clear()
	manifest.clear()
	_last_player_chunk = Vector2i(99999, 99999)
	_last_district_id = ""


func load_city(p_city_id: String) -> bool:
	unload_city()
	city_id = p_city_id
	var mpath := "res://assets/maps/%s/manifest.json" % city_id
	if not FileAccess.file_exists(mpath):
		push_error("City manifest missing: " + mpath)
		return false

	var f := FileAccess.open(mpath, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		push_error("Failed parsing manifest: " + mpath)
		return false

	manifest = parsed
	chunk_size = float(manifest.get("chunk_size", 250.0))
	if manifest.get("bounds") is Dictionary:
		bounds = manifest["bounds"]

	for k in manifest.get("chunks_index", []):
		_available_chunks[str(k)] = true

	# Build road graph adjacency list
	graph_nodes = manifest.get("graph_nodes", [])
	for e in manifest.get("graph_edges", []):
		var u: int = int(e[0])
		var v: int = int(e[1])
		var rc: int = int(e[2])
		if u < 0 or v < 0 or u >= graph_nodes.size() or v >= graph_nodes.size():
			continue
		var p1: Array = graph_nodes[u]
		var p2: Array = graph_nodes[v]
		var d := Vector2(float(p1[0]), float(p1[1])).distance_to(Vector2(float(p2[0]), float(p2[1])))
		if not graph_adj.has(u):
			graph_adj[u] = []
		if not graph_adj.has(v):
			graph_adj[v] = []
		graph_adj[u].append([v, d, rc])
		graph_adj[v].append([u, d, rc])

	chunk_builder = ChunkBuilder.new()
	chunk_builder.init_materials(city_id, chunk_size, Callable(self, "get_terrain_height"))

	_build_city_backdrop()
	_build_landmarks()

	city_loaded.emit(city_id, manifest)
	return true


func get_spawn_point() -> Dictionary:
	return manifest.get("spawn_point", {"x": 0.0, "y": 1.0, "z": 0.0, "yaw": 0.0})


func get_terrain_height(x: float, z: float) -> float:
	# Exact match with tools/osm_pipeline.py get_terrain_height()
	if city_id == "karachi":
		var dx_m := x - 158.0
		var dz_m := z - (-568.0)
		var mazar_hill := 5.5 * exp(-(dx_m * dx_m + dz_m * dz_m) / (220.0 * 220.0))
		var coast_z := 1760.0 - 0.35 * x
		var coastal := 0.0
		if z > coast_z - 120.0:
			var t := clampf((z - (coast_z - 120.0)) / 240.0, 0.0, 1.0)
			coastal = -3.2 * (t * t)
		return mazar_hill + coastal
	elif city_id == "islamabad":
		var margalla := 0.0
		if z < -760.0:
			var t := (-760.0 - z) / 520.0
			margalla = 68.0 * pow(t, 1.45)
			var ridge := 14.0 * sin(x * 0.0022 + 0.6) * minf(1.0, t * 1.4)
			margalla += maxf(0.0, ridge)
		var slope := maxf(0.0, (-z + 400.0) * 0.0045)
		var dx_p := x - 745.0
		var dz_p := z - 396.0
		var monument_hill := 24.0 * exp(-(dx_p * dx_p + dz_p * dz_p) / (260.0 * 260.0))
		return slope + margalla + monument_hill
	return 0.0


func clamp_to_city_bounds(pos: Vector3) -> Vector3:
	var min_x := float(bounds.get("min_x", -2000.0))
	var max_x := float(bounds.get("max_x", 2000.0))
	var min_z := float(bounds.get("min_z", -2000.0))
	var max_z := float(bounds.get("max_z", 2000.0))
	var x := clampf(pos.x, min_x, max_x)
	var z := clampf(pos.z, min_z, max_z)
	if city_id == "karachi":
		# Prevent driving out into the deep Arabian Sea past Sea View shoreline
		var max_coast_z := (1760.0 - 0.35 * x) + 42.0
		z = minf(z, max_coast_z)
	return Vector3(x, pos.y, z)


func _build_city_backdrop() -> void:
	if city_id == "karachi":
		# Sparkling Arabian Sea ocean plane along Sea View & Port Grand!
		var ocean := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(9000.0, 4800.0)
		plane.subdivide_width = 24
		plane.subdivide_depth = 16
		ocean.mesh = plane
		ocean.position = Vector3(-400.0, -1.65, 2950.0)
		ocean.rotation.y = -0.33
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec3 deep_col : source_color = vec3(0.04, 0.28, 0.44);
uniform vec3 shallow_col : source_color = vec3(0.10, 0.54, 0.62);
void vertex() {
	float w = sin(VERTEX.x * 0.04 + TIME * 1.4) * 0.25 + cos(VERTEX.z * 0.05 + TIME * 1.1) * 0.22;
	VERTEX.y += w;
}
void fragment() {
	float shimmer = 0.5 + 0.5 * sin(UV.x * 90.0 + TIME * 1.6) * cos(UV.y * 70.0 - TIME * 1.2);
	ALBEDO = mix(deep_col, shallow_col, clamp(shimmer * 0.45 + 0.35, 0.0, 1.0));
	ROUGHNESS = 0.16;
	METALLIC = 0.12;
}
"""
		var smat := ShaderMaterial.new()
		smat.shader = sh
		ocean.material_override = smat
		_backdrop_root.add_child(ocean)
	else:
		# Dramatic Margalla Hills distant mountain range framing northern Islamabad!
		var hill_mat := StandardMaterial3D.new()
		hill_mat.albedo_color = Color(0.16, 0.36, 0.22)
		hill_mat.roughness = 0.94
		var peaks := [
			[-1800, -1650, 720, 220], [-1050, -1720, 680, 265], [-320, -1680, 740, 295],
			[450, -1750, 780, 320], [1220, -1680, 700, 275], [1980, -1640, 680, 235],
		]
		for pk in peaks:
			var mi := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = float(pk[2]) * 0.18
			cyl.bottom_radius = float(pk[2])
			cyl.height = float(pk[3])
			cyl.radial_segments = 10
			mi.mesh = cyl
			mi.material_override = hill_mat
			mi.position = Vector3(float(pk[0]), float(pk[3]) * 0.42, float(pk[1]))
			_backdrop_root.add_child(mi)


func _build_landmarks() -> void:
	for lm in manifest.get("landmarks", []):
		var node := LandmarkBuilder.build_landmark(lm)
		_landmarks_root.add_child(node)


func set_night_factor(night_t: float) -> void:
	if chunk_builder != null:
		chunk_builder.set_night_factor(night_t)


func set_wetness(wet: float) -> void:
	if chunk_builder != null:
		chunk_builder.set_wetness(wet)


func prime_chunks_around(pos: Vector3) -> void:
	## Synchronously builds immediate chunks around spawn so frame 1 is complete and rich!
	var center := Vector2i(int(floor(pos.x / chunk_size)), int(floor(pos.z / chunk_size)))
	_last_player_chunk = center
	var rad := GameState.get_chunk_radius()
	for dx in range(-rad, rad + 1):
		for dz in range(-rad, rad + 1):
			var key := "%d_%d" % [center.x + dx, center.y + dz]
			if _available_chunks.has(key) and not _loaded_chunks.has(key):
				_instantiate_chunk(key)
	_update_district_and_landmarks(pos)


func update_streaming(delta: float, player_pos: Vector3) -> void:
	# Traffic light global signal clock (cycles every 9 seconds)
	_signal_timer += delta
	if _signal_timer >= 9.0:
		_signal_timer = 0.0
		ns_green_phase = not ns_green_phase
		if chunk_builder != null:
			chunk_builder.update_traffic_light_phase(ns_green_phase)

	var center := Vector2i(int(floor(player_pos.x / chunk_size)), int(floor(player_pos.z / chunk_size)))
	var rad := GameState.get_chunk_radius()

	if center != _last_player_chunk:
		_last_player_chunk = center
		var desired := {}
		var to_queue: Array = []
		for dx in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				var key := "%d_%d" % [center.x + dx, center.y + dz]
				desired[key] = true
				if _available_chunks.has(key) and not _loaded_chunks.has(key):
					to_queue.append([dx * dx + dz * dz, key])
		# Load nearest chunks first
		to_queue.sort_custom(func(a, b): return a[0] < b[0])
		_chunk_queue.clear()
		for item in to_queue:
			_chunk_queue.append(item[1])

		# Unload distant chunks to keep mobile RAM low!
		for key in _loaded_chunks.keys():
			if not desired.has(key):
				var n: Node = _loaded_chunks[key]
				if is_instance_valid(n):
					n.queue_free()
				_loaded_chunks.erase(key)

	# Stream up to 2 queued chunks per frame to avoid stutters
	var built := 0
	while not _chunk_queue.is_empty() and built < 2:
		var key: String = _chunk_queue.pop_front()
		if not _loaded_chunks.has(key) and _available_chunks.has(key):
			_instantiate_chunk(key)
			built += 1

	_update_district_and_landmarks(player_pos)


func _instantiate_chunk(key: String) -> void:
	var cpath := "res://assets/maps/%s/chunks/c_%s.json" % [city_id, key]
	if not FileAccess.file_exists(cpath):
		return
	var f := FileAccess.open(cpath, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	var chunk_node := chunk_builder.build_chunk(parsed)
	_chunks_root.add_child(chunk_node)
	_loaded_chunks[key] = chunk_node


func _update_district_and_landmarks(pos: Vector3) -> void:
	var best_d: Dictionary = {}
	var best_d2 := 1e18
	for d in manifest.get("districts", []):
		var dx := pos.x - float(d["x"])
		var dz := pos.z - float(d["z"])
		var d2 := dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best_d = d
	if not best_d.is_empty() and str(best_d["id"]) != _last_district_id:
		_last_district_id = str(best_d["id"])
		district_changed.emit(str(best_d["name"]), str(best_d.get("urdu", "")))

	# Check landmark discovery radius
	for lm in manifest.get("landmarks", []):
		var dx := pos.x - float(lm["x"])
		var dz := pos.z - float(lm["z"])
		var rad := float(lm.get("radius", 65.0))
		if dx * dx + dz * dz <= rad * rad:
			GameState.mark_landmark_discovered(city_id, str(lm["id"]), str(lm["name"]), int(lm.get("reward_pkr", 350)))


func get_district_at(pos: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_d2 := 1e18
	for d in manifest.get("districts", []):
		var dx := pos.x - float(d["x"])
		var dz := pos.z - float(d["z"])
		var d2 := dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best = d
	return best


func find_nearest_road_node(pos: Vector3) -> int:
	var best_i := -1
	var best_d2 := 1e18
	for i in range(graph_nodes.size()):
		var n: Array = graph_nodes[i]
		var dx := pos.x - float(n[0])
		var dz := pos.z - float(n[1])
		var d2 := dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best_i = i
	return best_i


func find_gps_route(from_pos: Vector3, to_pos: Vector3) -> PackedVector2Array:
	## Bounded A* shortest path over the real OSM road graph for live minimap GPS!
	var out := PackedVector2Array()
	if graph_nodes.is_empty():
		return out
	var start_n := find_nearest_road_node(from_pos)
	var goal_n := find_nearest_road_node(to_pos)
	if start_n < 0 or goal_n < 0 or start_n == goal_n:
		out.append(Vector2(from_pos.x, from_pos.z))
		out.append(Vector2(to_pos.x, to_pos.z))
		return out

	var goal_p := Vector2(float(graph_nodes[goal_n][0]), float(graph_nodes[goal_n][1]))
	var open_list: Array = [[0.0, start_n]]
	var came_from := {}
	var g_score := {start_n: 0.0}
	var closed := {}
	var steps := 0

	while not open_list.is_empty() and steps < 900:
		steps += 1
		# Pop lowest f-score
		var best_idx := 0
		var best_f := float(open_list[0][0])
		for i in range(1, open_list.size()):
			if float(open_list[i][0]) < best_f:
				best_f = float(open_list[i][0])
				best_idx = i
		var cur: int = int(open_list[best_idx][1])
		open_list.remove_at(best_idx)
		if cur == goal_n:
			break
		if closed.has(cur):
			continue
		closed[cur] = true
		var cur_g := float(g_score[cur])
		for nb in graph_adj.get(cur, []):
			var nxt: int = int(nb[0])
			if closed.has(nxt):
				continue
			var tent_g := cur_g + float(nb[1])
			if tent_g < float(g_score.get(nxt, 1e18)):
				came_from[nxt] = cur
				g_score[nxt] = tent_g
				var np := Vector2(float(graph_nodes[nxt][0]), float(graph_nodes[nxt][1]))
				var f_val := tent_g + np.distance_to(goal_p)
				open_list.append([f_val, nxt])

	if not came_from.has(goal_n):
		out.append(Vector2(from_pos.x, from_pos.z))
		out.append(Vector2(to_pos.x, to_pos.z))
		return out

	var rev: Array[Vector2] = []
	var node := goal_n
	while node != start_n and came_from.has(node):
		var p: Array = graph_nodes[node]
		rev.append(Vector2(float(p[0]), float(p[1])))
		node = int(came_from[node])
	rev.append(Vector2(float(graph_nodes[start_n][0]), float(graph_nodes[start_n][1])))
	rev.reverse()
	for pt in rev:
		out.append(pt)
	return out


func get_loaded_chunk_count() -> int:
	return _loaded_chunks.size()
