class_name InteriorManager
extends Node3D
## Constructs REAL walk-in 3D Pakistani interiors (Dhabas/Restaurants, Fashion Boutiques,
## Auto Showrooms) with animated swinging doors, warm lighting, marble tiled floors,
## interior counters, indoor shopkeeper NPCs, and sittable chairs & benches!

var city_manager: CityManager
var _root: Node3D
var interiors: Array[Dictionary] = []   # {bounds_min, bounds_max, center, act, door_pivot, door_open, door_angle, shop_pos}
var seat_spots: Array[Dictionary] = []  # {pos, yaw, label}


func _ready() -> void:
	_root = Node3D.new()
	_root.name = "WalkInInteriors"
	add_child(_root)


func setup_for_city(p_city_manager: CityManager) -> void:
	city_manager = p_city_manager
	for c in _root.get_children():
		c.queue_free()
	interiors.clear()
	seat_spots.clear()

	# Convert up to 6 key curated Restaurants, Boutiques & Showrooms into REAL enterable 3D buildings!
	var built := 0
	for act in city_manager.manifest.get("activities", []):
		var atype := str(act.get("type", ""))
		if atype not in ["restaurant", "mall", "showroom"]:
			continue
		if built >= 7:
			break
		_build_enterable_venue(act, atype)
		built += 1

	# Also place sittable park benches at parks & landmarks!
	for act in city_manager.manifest.get("activities", []):
		if str(act.get("type", "")) == "park":
			_spawn_park_bench_cluster(act)


func _mat(col: Color, rough: float = 0.72, metal: float = 0.0, tex_path: String = "", norm_path: String = "", emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if tex_path != "" and ResourceLoader.exists(tex_path):
		m.albedo_texture = load(tex_path)
	if norm_path != "" and ResourceLoader.exists(norm_path):
		m.normal_enabled = true
		m.normal_texture = load(norm_path)
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_e
	return m


func _box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, body: StaticBody3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if body != null:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sz
		cs.shape = bs
		cs.position = pos
		body.add_child(cs)
	return mi


func _build_enterable_venue(act: Dictionary, atype: String) -> void:
	var wx := float(act["x"])
	var wz := float(act["z"])
	var wy := city_manager.get_terrain_height(wx, wz)
	var origin := Vector3(wx, wy, wz)

	var g := Node3D.new()
	g.position = origin
	_root.add_child(g)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	g.add_child(body)

	# Spacious 11m x 9m x 4.4m walk-in Pakistani venue!
	var w := 11.0
	var d := 9.0
	var h := 4.4
	var wall_t := 0.35

	var mat_floor := _mat(Color(1, 1, 1), 0.32, 0.05, "res://assets/textures/interior_tiles.png", "res://assets/textures/interior_tiles_normal.png")
	mat_floor.uv1_scale = Vector3(3.0, 3.0, 3.0)
	var wall_col := Color(0.94, 0.88, 0.76) if atype == "restaurant" else (Color(0.92, 0.90, 0.94) if atype == "mall" else Color(0.86, 0.90, 0.94))
	var mat_wall := _mat(wall_col, 0.78)
	var accent_col := Color(0.76, 0.22, 0.16) if atype == "restaurant" else (Color(0.56, 0.18, 0.48) if atype == "mall" else Color(0.10, 0.36, 0.56))
	var mat_accent := _mat(accent_col, 0.45, 0.12)
	var mat_wood := _mat(Color(0.44, 0.28, 0.16), 0.65)
	var mat_glass := _mat(Color(0.56, 0.78, 0.88, 0.38), 0.10, 0.2)
	mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mat_lamp := _mat(Color(1.0, 0.92, 0.70), 0.2, 0.0, "", "", 2.4)

	# Grounded stone foundation & polished interior floor
	_box(g, Vector3(w + 0.6, 2.2, d + 0.6), Vector3(0, -1.0, 0), _mat(Color(0.58, 0.56, 0.52), 0.9))
	_box(g, Vector3(w, 0.22, d), Vector3(0, 0.12, 0), mat_floor, body)
	# Ceiling + exterior fascia awning + glowing signboard
	_box(g, Vector3(w + 0.4, 0.35, d + 0.4), Vector3(0, h + 0.15, 0), mat_wall, body)
	_box(g, Vector3(w + 1.0, 0.75, 1.4), Vector3(0, h - 0.1, d * 0.5 + 0.5), mat_accent)

	# Back, Left, Right solid walls
	_box(g, Vector3(w, h, wall_t), Vector3(0, h * 0.5, -d * 0.5), mat_wall, body)
	_box(g, Vector3(wall_t, h, d), Vector3(-w * 0.5, h * 0.5, 0), mat_wall, body)
	_box(g, Vector3(wall_t, h, d), Vector3(w * 0.5, h * 0.5, 0), mat_wall, body)

	# Front glass storefront flanking a real 2.2m wide doorway!
	var side_w := (w - 2.3) * 0.5
	_box(g, Vector3(side_w, 1.0, wall_t), Vector3(-w * 0.5 + side_w * 0.5, 0.5, d * 0.5), mat_accent, body)
	_box(g, Vector3(side_w, 1.0, wall_t), Vector3(w * 0.5 - side_w * 0.5, 0.5, d * 0.5), mat_accent, body)
	_box(g, Vector3(side_w, h - 1.1, 0.14), Vector3(-w * 0.5 + side_w * 0.5, 1.0 + (h - 1.1) * 0.5, d * 0.5), mat_glass, body)
	_box(g, Vector3(side_w, h - 1.1, 0.14), Vector3(w * 0.5 - side_w * 0.5, 1.0 + (h - 1.1) * 0.5, d * 0.5), mat_glass, body)
	# Door header lintel
	_box(g, Vector3(2.4, h - 2.65, wall_t), Vector3(0, 2.65 + (h - 2.65) * 0.5, d * 0.5), mat_wall, body)

	# WORKING ANIMATED SWINGING FRONT DOOR!
	var door_piv := Node3D.new()
	door_piv.position = Vector3(-1.1, 0.22, d * 0.5)
	g.add_child(door_piv)
	_box(door_piv, Vector3(2.15, 2.42, 0.12), Vector3(1.08, 1.21, 0), mat_glass)
	_box(door_piv, Vector3(2.18, 0.16, 0.16), Vector3(1.08, 0.08, 0), mat_wood)
	_box(door_piv, Vector3(2.18, 0.16, 0.16), Vector3(1.08, 2.34, 0), mat_wood)
	_box(door_piv, Vector3(0.10, 0.42, 0.24), Vector3(1.88, 1.15, 0), _mat(Color(0.95, 0.80, 0.30), 0.25, 0.8))

	# Warm interior lighting & ceiling fixtures
	for lx in [-2.8, 2.8]:
		_box(g, Vector3(0.8, 0.12, 0.8), Vector3(lx, h - 0.08, 0), mat_lamp)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.90, 0.72) if atype == "restaurant" else Color(0.96, 0.98, 1.0)
	light.light_energy = 1.65
	light.omni_range = 13.0
	light.position = Vector3(0.0, h - 0.55, 0.0)
	g.add_child(light)

	# Interior Counter + Shopkeeper NPC inside!
	_box(g, Vector3(5.6, 1.08, 1.05), Vector3(0, 0.66, -2.6), mat_wood, body)
	_box(g, Vector3(5.8, 0.10, 1.20), Vector3(0, 1.24, -2.6), _mat(Color(0.92, 0.90, 0.85), 0.3))
	var keeper := CharacterRig.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(abs(wx * 13.0 + wz * 7.0))
	keeper.build_npc(atype == "mall", rng, "shopkeeper")
	keeper.position = Vector3(0.0, 0.22, -3.5)
	keeper.rotation_degrees.y = 180.0  # Face incoming customers (+Z)!
	g.add_child(keeper)

	# Venue-specific detailed Pakistani furniture & sittable chairs!
	if atype == "restaurant":
		# Chai & Biryani tables + wooden chairs you can actually SIT in!
		for tx in [-3.2, 3.2]:
			_box(g, Vector3(1.5, 0.82, 1.5), Vector3(tx, 0.62, 1.2), mat_wood, body)
			# Brass chai kettle & plates on table
			_box(g, Vector3(0.32, 0.26, 0.32), Vector3(tx, 1.15, 1.2), _mat(Color(0.88, 0.72, 0.28), 0.25, 0.75))
			# Sittable chair beside table
			var chair_pos := Vector3(tx, 0.22, 2.35)
			_box(g, Vector3(0.65, 0.50, 0.65), chair_pos + Vector3(0, 0.25, 0), mat_wood)
			_box(g, Vector3(0.65, 0.55, 0.12), chair_pos + Vector3(0, 0.72, 0.28), mat_wood)
			seat_spots.append({
				"pos": origin + chair_pos + Vector3(0, 0.45, 0),
				"yaw": 0.0,  # Face table (-Z)
				"label": "Sit at %s" % str(act.get("name", "Dhaba")),
			})
	elif atype == "mall":
		# Colorful Pakistani garment display racks & velvet boutique bench!
		var rack_cols := [Color(0.10, 0.46, 0.42), Color(0.82, 0.24, 0.34), Color(0.92, 0.76, 0.26), Color(0.22, 0.34, 0.56)]
		for i in range(4):
			var rx := -3.6 if i < 2 else 3.6
			var rz := -0.4 + (i % 2) * 2.2
			_box(g, Vector3(1.8, 1.6, 0.6), Vector3(rx, 1.0, rz), _mat(rack_cols[i], 0.75), body)
		_box(g, Vector3(2.2, 0.50, 0.85), Vector3(0, 0.46, 1.2), mat_accent)
		seat_spots.append({"pos": origin + Vector3(0, 0.72, 1.2), "yaw": PI, "label": "Sit on Boutique Lounge"})
	else:
		# Showroom indoor display pedestal with scale showcase car!
		_box(g, Vector3(4.2, 0.35, 2.6), Vector3(-2.4, 0.36, 0.8), _mat(Color(0.22, 0.26, 0.30), 0.3, 0.4))
		var mini_spec := VehicleCatalog.get_spec("honda_civic")
		var mini := VehicleMeshBuilder.build_vehicle_mesh(mini_spec, Color(0.82, 0.14, 0.18))
		var vroot: Node3D = mini["visual_root"]
		vroot.scale = Vector3(0.68, 0.68, 0.68)
		vroot.position = Vector3(-2.4, 0.54, 0.8)
		vroot.rotation_degrees.y = 35.0
		g.add_child(vroot)

	interiors.append({
		"origin": origin,
		"half_ext": Vector3(w * 0.5, h, d * 0.5),
		"door_world": origin + Vector3(0.0, 0.5, d * 0.5),
		"counter_world": origin + Vector3(0.0, 0.5, -1.6),
		"door_pivot": door_piv,
		"door_open": false,
		"door_angle": 0.0,
		"act": act,
	})


func _spawn_park_bench_cluster(act: Dictionary) -> void:
	var wx := float(act["x"])
	var wz := float(act["z"])
	var wy := city_manager.get_terrain_height(wx, wz)
	var mat_w := _mat(Color(0.46, 0.28, 0.15), 0.75)
	var mat_i := _mat(Color(0.16, 0.18, 0.20), 0.5, 0.6)
	for offset_x in [-4.5, 4.5]:
		var bp := Vector3(wx + offset_x, city_manager.get_terrain_height(wx + offset_x, wz + 3.0), wz + 3.0)
		var g := Node3D.new()
		g.position = bp
		_root.add_child(g)
		_box(g, Vector3(2.0, 0.12, 0.62), Vector3(0, 0.52, 0), mat_w)
		_box(g, Vector3(2.0, 0.52, 0.10), Vector3(0, 0.82, 0.26), mat_w)
		_box(g, Vector3(0.12, 0.52, 0.55), Vector3(-0.82, 0.26, 0), mat_i)
		_box(g, Vector3(0.12, 0.52, 0.55), Vector3(0.82, 0.26, 0), mat_i)
		seat_spots.append({
			"pos": bp + Vector3(0.0, 0.58, 0.0),
			"yaw": 0.0,
			"label": "Sit on Park Bench",
		})


func _process(delta: float) -> void:
	# Smoothly swing opened doors!
	for ven in interiors:
		var target := -1.48 if bool(ven["door_open"]) else 0.0
		var cur := float(ven["door_angle"])
		if absf(cur - target) > 0.005:
			cur = lerpf(cur, target, minf(1.0, delta * 7.5))
			ven["door_angle"] = cur
			var piv: Node3D = ven["door_pivot"]
			if is_instance_valid(piv):
				piv.rotation.y = cur


func is_player_indoors(pos: Vector3) -> bool:
	for ven in interiors:
		var o: Vector3 = ven["origin"]
		var he: Vector3 = ven["half_ext"]
		if absf(pos.x - o.x) < he.x - 0.3 and absf(pos.z - o.z) < he.z - 0.3 and pos.y >= o.y - 0.5 and pos.y <= o.y + he.y:
			return true
	return false


func find_nearest_door(pos: Vector3, max_dist: float = 3.2) -> Dictionary:
	var best: Dictionary = {}
	var best_d := max_dist
	for ven in interiors:
		var dp: Vector3 = ven["door_world"]
		var d := pos.distance_to(dp)
		if d < best_d:
			best_d = d
			best = ven
	return best


func toggle_door(ven: Dictionary) -> void:
	ven["door_open"] = not bool(ven["door_open"])
	AudioManager.play_sfx("door_shop")


func find_nearest_seat(pos: Vector3, max_dist: float = 2.6) -> Dictionary:
	var best: Dictionary = {}
	var best_d := max_dist
	for s in seat_spots:
		var d := pos.distance_to(s["pos"] as Vector3)
		if d < best_d:
			best_d = d
			best = s
	return best
