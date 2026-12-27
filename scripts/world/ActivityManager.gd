class_name ActivityManager
extends Node3D
## Spawns and manages interactive Pakistani open-world activities:
## Restaurants & Chai Dhabas, PSO Petrol Stations, Shopping Malls/Boutiques,
## Vehicle Showrooms, Parks, and 10 hidden Heritage Stars per city!

signal activity_triggered(activity_data: Dictionary)

var city_manager: CityManager
var activities: Array = []
var collectibles: Array = []

var _act_root: Node3D
var _star_nodes: Dictionary = {}  # star_id -> Node3D
var _beacon_meshes: Array[MeshInstance3D] = []
var _spin_t: float = 0.0


func _ready() -> void:
	_act_root = Node3D.new()
	_act_root.name = "ActivitiesRoot"
	add_child(_act_root)


func setup_for_city(p_city_manager: CityManager) -> void:
	city_manager = p_city_manager
	for c in _act_root.get_children():
		c.queue_free()
	_star_nodes.clear()
	_beacon_meshes.clear()

	activities = city_manager.manifest.get("activities", [])
	collectibles = city_manager.manifest.get("collectibles", [])

	for act in activities:
		_spawn_activity_prop(act)

	for st in collectibles:
		if not GameState.is_star_collected(city_manager.city_id, str(st["id"])):
			_spawn_collectible(st)


func _mat(col: Color, emit_e: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_e
	return m


func _spawn_activity_prop(act: Dictionary) -> void:
	var atype := str(act.get("type", "restaurant"))
	var pos := Vector3(float(act["x"]), city_manager.get_terrain_height(float(act["x"]), float(act["z"])), float(act["z"]))
	var g := Node3D.new()
	g.position = pos
	_act_root.add_child(g)

	var beacon_col := Color(0.98, 0.56, 0.16)  # Restaurant orange
	if atype == "petrol":
		beacon_col = Color(0.18, 0.85, 0.34)   # PSO green
		_build_petrol_canopy(g)
	elif atype == "mall":
		beacon_col = Color(0.86, 0.34, 0.78)   # Boutique magenta
		_build_kiosk(g, Color(0.55, 0.22, 0.50), Color(0.95, 0.84, 0.42))
	elif atype == "showroom":
		beacon_col = Color(0.24, 0.74, 0.98)   # Showroom cyan
		_build_kiosk(g, Color(0.14, 0.34, 0.52), Color(0.96, 0.80, 0.24))
	elif atype == "park":
		beacon_col = Color(0.28, 0.86, 0.44)
	else:
		_build_kiosk(g, Color(0.76, 0.26, 0.18), Color(0.96, 0.84, 0.32))

	# Glowing vertical interactive beacon ring
	var ring := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.65
	cyl.bottom_radius = 1.65
	cyl.height = 0.35
	cyl.radial_segments = 14
	ring.mesh = cyl
	ring.material_override = _mat(beacon_col, 1.5, 0.55)
	ring.position = Vector3(0.0, 0.3, 0.0)
	g.add_child(ring)
	_beacon_meshes.append(ring)

	# Floating activity title sign
	var lbl := Label3D.new()
	lbl.text = str(act.get("name", ""))
	lbl.font_size = 34
	lbl.pixel_size = 0.032
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = beacon_col.lightened(0.4)
	lbl.outline_modulate = Color(0.04, 0.08, 0.06)
	lbl.outline_size = 10
	lbl.position = Vector3(0.0, 7.6 if atype == "petrol" else 5.2, 0.0)
	g.add_child(lbl)


func _build_petrol_canopy(g: Node3D) -> void:
	var green := _mat(Color(0.06, 0.48, 0.22))
	var yellow := _mat(Color(0.96, 0.80, 0.18), 0.3)
	var white := _mat(Color(0.92, 0.92, 0.90))
	# Iconic PSO green/yellow canopy
	var roof := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(11.0, 0.9, 8.0)
	roof.mesh = bm
	roof.material_override = green
	roof.position = Vector3(0, 5.4, 0)
	g.add_child(roof)

	var stripe := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(11.2, 0.32, 8.2)
	stripe.mesh = sm
	stripe.material_override = yellow
	stripe.position = Vector3(0, 5.0, 0)
	g.add_child(stripe)

	for px in [-4.2, 4.2]:
		var col := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.65, 5.2, 0.65)
		col.mesh = cm
		col.material_override = white
		col.position = Vector3(px, 2.6, 0)
		g.add_child(col)

		var pump := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.8, 1.7, 0.6)
		pump.mesh = pm
		pump.material_override = green
		pump.position = Vector3(px * 0.5, 0.85, 0)
		g.add_child(pump)


func _build_kiosk(g: Node3D, col_main: Color, col_trim: Color) -> void:
	var m1 := _mat(col_main)
	var m2 := _mat(col_trim, 0.25)
	var canopy := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(5.2, 0.45, 3.6)
	canopy.mesh = bm
	canopy.material_override = m1
	canopy.position = Vector3(0, 3.4, -2.2)
	g.add_child(canopy)

	var counter := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(4.6, 1.1, 1.1)
	counter.mesh = cm
	counter.material_override = m2
	counter.position = Vector3(0, 0.55, -2.5)
	g.add_child(counter)


func _spawn_collectible(st: Dictionary) -> void:
	var pos := Vector3(float(st["x"]), city_manager.get_terrain_height(float(st["x"]), float(st["z"])) + 1.4, float(st["z"]))
	var g := Node3D.new()
	g.position = pos
	_act_root.add_child(g)

	var star := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.1, 1.1, 1.1)
	star.mesh = bm
	star.rotation_degrees = Vector3(45, 45, 0)
	star.material_override = _mat(Color(1.0, 0.84, 0.20), 2.0)
	g.add_child(star)
	_star_nodes[str(st["id"])] = g


func _process(delta: float) -> void:
	_spin_t += delta
	for sid in _star_nodes:
		var n: Node3D = _star_nodes[sid]
		if is_instance_valid(n):
			n.rotation.y += delta * 2.2
			n.position.y += sin(_spin_t * 3.0) * delta * 0.35


func check_collectibles(player_pos: Vector3) -> void:
	for st in collectibles:
		var sid := str(st["id"])
		if not _star_nodes.has(sid):
			continue
		var n: Node3D = _star_nodes[sid]
		if is_instance_valid(n) and player_pos.distance_to(n.global_position) < 4.5:
			if GameState.mark_star_collected(city_manager.city_id, sid, str(st["name"]), int(st.get("reward_pkr", 250))):
				n.queue_free()
				_star_nodes.erase(sid)


func find_nearest_activity(player_pos: Vector3, max_dist: float = 11.5) -> Dictionary:
	var best: Dictionary = {}
	var best_d := max_dist
	for act in activities:
		var p := Vector3(float(act["x"]), player_pos.y, float(act["z"]))
		var d := player_pos.distance_to(p)
		if d < best_d:
			best_d = d
			best = act
	return best
