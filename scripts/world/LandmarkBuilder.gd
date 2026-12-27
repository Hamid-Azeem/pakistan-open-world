class_name LandmarkBuilder
extends RefCounted
## Builds iconic, architecturally recognizable 3D Pakistani hero landmarks
## for both Karachi and Islamabad at their real-world OSM-projected coordinates.


static func _mat(col: Color, rough: float = 0.65, metal: float = 0.0, emit: Color = Color(0, 0, 0), emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, collider_body: StaticBody3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	if collider_body != null:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		cs.position = pos
		cs.rotation_degrees = rot_deg
		collider_body.add_child(cs)
	return mi


static func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, segs: int = 14) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bot
	mesh.height = h
	mesh.radial_segments = segs
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _sphere(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = h
	mesh.radial_segments = 18
	mesh.rings = 10
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func build_landmark(lm: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Landmark_" + str(lm.get("id", "lm"))
	root.position = Vector3(float(lm["x"]), float(lm["y"]), float(lm["z"]))
	root.rotation.y = float(lm.get("yaw", 0.0))

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)

	var ltype := str(lm.get("type", "markaz_plaza"))
	match ltype:
		"mazar_e_quaid":
			_build_mazar_e_quaid(root, body)
		"teen_talwar":
			_build_teen_talwar(root, body)
		"empress_market":
			_build_empress_market(root, body)
		"char_minar":
			_build_char_minar(root, body)
		"sea_view":
			_build_sea_view(root, body)
		"port_grand":
			_build_port_grand(root, body)
		"burns_road":
			_build_burns_road(root, body)
		"faisal_mosque":
			_build_faisal_mosque(root, body)
		"daman_e_koh":
			_build_daman_e_koh(root, body)
		"pakistan_monument":
			_build_pakistan_monument(root, body)
		"centaurus_mall":
			_build_centaurus_mall(root, body)
		"parliament":
			_build_parliament(root, body)
		"mall_tower":
			_build_dolmen_mall(root, body)
		"office_tower":
			_build_shahrah_hub(root, body)
		_:
			_build_plaza(root, body, lm)

	# Floating 3D title plaque so players immediately recognize landmarks as they approach!
	var lbl := Label3D.new()
	lbl.text = "%s\n%s" % [str(lm.get("name", "")), str(lm.get("urdu", ""))]
	lbl.font_size = 56
	lbl.pixel_size = 0.065
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color(1.0, 0.94, 0.68)
	lbl.outline_modulate = Color(0.05, 0.14, 0.10)
	lbl.outline_size = 14
	lbl.position = Vector3(0.0, 34.0 if ltype in ["faisal_mosque", "centaurus_mall", "mazar_e_quaid"] else 20.0, 0.0)
	lbl.no_depth_test = false
	root.add_child(lbl)

	return root


static func _build_mazar_e_quaid(root: Node3D, body: StaticBody3D) -> void:
	var marble := _mat(Color(0.97, 0.97, 0.95), 0.32, 0.08)
	var arch_dark := _mat(Color(0.14, 0.22, 0.20), 0.5)
	var gold := _mat(Color(0.95, 0.80, 0.28), 0.25, 0.85, Color(0.95, 0.78, 0.25), 0.35)
	var pool := _mat(Color(0.12, 0.52, 0.64), 0.12, 0.2)
	var garden := _mat(Color(0.18, 0.52, 0.22), 0.88)

	# Lush garden courtyard & deep stone retaining foundation so slopes never leave floating edges
	_box(root, Vector3(94, 7.0, 94), Vector3(0, -3.2, 0), garden)
	_box(root, Vector3(54, 5.0, 54), Vector3(0, 1.2, 0), marble, Vector3.ZERO, body)
	_box(root, Vector3(44, 2.4, 44), Vector3(0, 4.4, 0), marble, Vector3.ZERO, body)
	# Ceremonial front steps & reflecting pool flush with courtyard
	_box(root, Vector3(14, 2.4, 12), Vector3(0, 1.3, 30), marble)
	_box(root, Vector3(12, 0.5, 22), Vector3(0, 0.45, 42), pool)
	# Iconic cube mausoleum hall
	_box(root, Vector3(26, 17, 26), Vector3(0, 14.0, 0), marble, Vector3.ZERO, body)
	# Four Moorish pointed portal arches (one per face)
	for rot_y in [0.0, 90.0, 180.0, 270.0]:
		var b := Basis(Vector3.UP, deg_to_rad(rot_y))
		_box(root, Vector3(9.5, 11.5, 0.8), b * Vector3(0, 11.8, 13.1), arch_dark, Vector3(0, rot_y, 0))
	# Soaring white marble dome + golden crescent finial
	_cyl(root, 10.6, 11.2, 2.5, Vector3(0, 23.6, 0), marble, 20)
	_sphere(root, 10.5, 18.0, Vector3(0, 25.0, 0), marble)
	_cyl(root, 0.15, 0.45, 5.0, Vector3(0, 35.8, 0), gold, 8)


static func _build_teen_talwar(root: Node3D, body: StaticBody3D) -> void:
	var marble := _mat(Color(0.95, 0.94, 0.90), 0.35)
	var accent := _mat(Color(0.08, 0.42, 0.24), 0.5)
	var grass := _mat(Color(0.20, 0.52, 0.22), 0.88)
	_cyl(root, 14.0, 15.0, 0.8, Vector3(0, 0.4, 0), grass, 20)
	_cyl(root, 8.5, 9.5, 1.4, Vector3(0, 1.3, 0), marble, 16)
	# Three iconic marble swords curving upward
	for i in range(3):
		var ang := i * TAU / 3.0
		var pos := Vector3(cos(ang) * 3.2, 10.5, sin(ang) * 3.2)
		var rot := Vector3(sin(ang) * 7.0, -rad_to_deg(ang), -cos(ang) * 7.0)
		_box(root, Vector3(1.5, 19.0, 0.45), pos, marble, rot, body)
		_box(root, Vector3(2.8, 0.5, 0.7), Vector3(cos(ang) * 3.2, 3.6, sin(ang) * 3.2), accent, rot)


static func _build_empress_market(root: Node3D, body: StaticBody3D) -> void:
	var stone := _mat(Color(0.76, 0.62, 0.44), 0.82)
	var trim := _mat(Color(0.56, 0.42, 0.28), 0.85)
	var roof := _mat(Color(0.28, 0.46, 0.38), 0.6)
	var dial := _mat(Color(0.98, 0.95, 0.82), 0.3, 0.0, Color(1.0, 0.92, 0.65), 0.9)
	# Heritage colonial wings
	_box(root, Vector3(44, 10.5, 18), Vector3(0, 5.25, 0), stone, Vector3.ZERO, body)
	_box(root, Vector3(46, 1.4, 20), Vector3(0, 11.2, 0), trim)
	# Iconic central Saddar Clock Tower
	_box(root, Vector3(9.0, 26.0, 9.0), Vector3(0, 13.0, 0), stone, Vector3.ZERO, body)
	_cyl(root, 0.3, 4.6, 7.5, Vector3(0, 29.8, 0), roof, 8)
	# Illuminated clock dials
	_cyl(root, 2.2, 2.2, 9.4, Vector3(0, 21.5, 0), dial, 16)


static func _build_char_minar(root: Node3D, body: StaticBody3D) -> void:
	var cream := _mat(Color(0.92, 0.86, 0.72), 0.65)
	var gold := _mat(Color(0.92, 0.75, 0.28), 0.35, 0.6)
	var grass := _mat(Color(0.18, 0.50, 0.24), 0.85)
	_cyl(root, 12.0, 13.0, 0.8, Vector3(0, 0.4, 0), grass, 18)
	_box(root, Vector3(11, 8.0, 11), Vector3(0, 4.5, 0), cream, Vector3.ZERO, body)
	for sx in [-4.5, 4.5]:
		for sz in [-4.5, 4.5]:
			_cyl(root, 0.95, 1.15, 17.5, Vector3(sx, 9.2, sz), cream, 10)
			_sphere(root, 1.35, 2.2, Vector3(sx, 18.6, sz), gold)


static func _build_sea_view(root: Node3D, body: StaticBody3D) -> void:
	var deck := _mat(Color(0.76, 0.68, 0.54), 0.84)
	var rail := _mat(Color(0.94, 0.94, 0.92), 0.5)
	var canopy := _mat(Color(0.08, 0.48, 0.62), 0.6)
	var lamp := _mat(Color(1.0, 0.88, 0.52), 0.2, 0.0, Color(1.0, 0.82, 0.40), 1.8)
	_box(root, Vector3(56, 1.2, 16), Vector3(0, 0.6, 0), deck, Vector3.ZERO, body)
	_box(root, Vector3(56, 1.1, 0.4), Vector3(0, 1.7, 7.8), rail)
	# Beachfront shade pavilions & sunset lanterns
	for px in [-18.0, 0.0, 18.0]:
		_box(root, Vector3(8.5, 0.45, 7.5), Vector3(px, 5.4, 0), canopy)
		for cx in [-3.6, 3.6]:
			_cyl(root, 0.2, 0.22, 4.8, Vector3(px + cx, 3.0, -2.8), rail, 8)
			_cyl(root, 0.2, 0.22, 4.8, Vector3(px + cx, 3.0, 2.8), rail, 8)
		_sphere(root, 0.55, 1.0, Vector3(px, 4.8, 0), lamp)


static func _build_port_grand(root: Node3D, body: StaticBody3D) -> void:
	var wood := _mat(Color(0.52, 0.34, 0.20), 0.82)
	var arch := _mat(Color(0.84, 0.24, 0.22), 0.55)
	var gold := _mat(Color(0.96, 0.78, 0.28), 0.3, 0.4, Color(1.0, 0.82, 0.36), 1.2)
	if ResourceLoader.exists("res://assets/textures/truck_art.png"):
		arch.albedo_texture = load("res://assets/textures/truck_art.png")
	_box(root, Vector3(52, 1.2, 22), Vector3(0, 0.6, 0), wood, Vector3.ZERO, body)
	# Iconic festive Port Grand welcome gateway
	_box(root, Vector3(2.8, 12.0, 2.8), Vector3(-11, 6.5, 0), arch, Vector3.ZERO, body)
	_box(root, Vector3(2.8, 12.0, 2.8), Vector3(11, 6.5, 0), arch, Vector3.ZERO, body)
	_box(root, Vector3(26.0, 3.4, 3.0), Vector3(0, 12.4, 0), arch)
	# Festive waterfront string lamps
	for lx in [-18, -12, -6, 0, 6, 12, 18]:
		_sphere(root, 0.48, 0.85, Vector3(float(lx), 9.5, 5.5), gold)


static func _build_burns_road(root: Node3D, body: StaticBody3D) -> void:
	var arch := _mat(Color(0.78, 0.20, 0.24), 0.5)
	if ResourceLoader.exists("res://assets/textures/truck_art.png"):
		arch.albedo_texture = load("res://assets/textures/truck_art.png")
	var neon := _mat(Color(1.0, 0.82, 0.26), 0.2, 0.0, Color(1.0, 0.75, 0.20), 2.0)
	_box(root, Vector3(2.0, 10.5, 2.0), Vector3(-9.5, 5.25, 0), arch, Vector3.ZERO, body)
	_box(root, Vector3(2.0, 10.5, 2.0), Vector3(9.5, 5.25, 0), arch, Vector3.ZERO, body)
	_box(root, Vector3(22.0, 2.6, 2.2), Vector3(0, 10.5, 0), arch)
	_box(root, Vector3(19.0, 0.45, 2.5), Vector3(0, 10.5, 0), neon)


static func _build_faisal_mosque(root: Node3D, body: StaticBody3D) -> void:
	var white := _mat(Color(0.98, 0.98, 0.97), 0.34, 0.05)
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	var warm_cream := _mat(Color(0.92, 0.90, 0.85), 0.45)
	var stone_base := _mat(Color(0.76, 0.74, 0.68), 0.78)
	var gold := _mat(Color(0.96, 0.82, 0.30), 0.22, 0.88, Color(0.95, 0.80, 0.28), 0.4)
	var water := _mat(Color(0.14, 0.58, 0.68), 0.12)

	# Deep grounded stone retaining terrace + grand marble courtyard & reflecting fountain
	_box(root, Vector3(90, 12.0, 90), Vector3(0, -5.0, 0), stone_base)
	_box(root, Vector3(88, 1.8, 88), Vector3(0, 0.9, 0), warm_cream, Vector3.ZERO, body)
	_box(root, Vector3(24, 0.5, 16), Vector3(0, 1.9, 28), water)

	# Iconic 4-sided Bedouin-tent sloped triangular white shell roof (Faisal Mosque signature!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base_y := 2.0
	var peak_y := 30.0
	var r := 24.0
	var corners := [
		Vector3(-r, base_y, -r), Vector3(r, base_y, -r),
		Vector3(r, base_y, r), Vector3(-r, base_y, r),
	]
	var peak := Vector3(0.0, peak_y, 0.0)
	for i in range(4):
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var mid := (a + b) * 0.5 + Vector3(0, 11.5, 0)
		# Two iconic triangular folded tent facets per side
		st.add_vertex(a); st.add_vertex(mid); st.add_vertex(peak)
		st.add_vertex(mid); st.add_vertex(b); st.add_vertex(peak)
		st.add_vertex(a); st.add_vertex(b); st.add_vertex(mid)
	st.generate_normals()
	var roof_mi := MeshInstance3D.new()
	roof_mi.mesh = st.commit()
	roof_mi.material_override = white
	root.add_child(roof_mi)

	# Prayer hall core collider
	_box(root, Vector3(32, 16, 32), Vector3(0, 10.0, 0), white, Vector3.ZERO, body)

	# Four iconic towering pencil-thin Turkish-inspired minarets with gold spires!
	for sx in [-29.0, 29.0]:
		for sz in [-29.0, 29.0]:
			_cyl(root, 1.35, 1.75, 48.0, Vector3(sx, 25.0, sz), white, 10)
			_cyl(root, 0.08, 1.4, 7.0, Vector3(sx, 52.5, sz), gold, 10)


static func _build_daman_e_koh(root: Node3D, body: StaticBody3D) -> void:
	var stone := _mat(Color(0.78, 0.74, 0.66), 0.80)
	var rail := _mat(Color(0.32, 0.28, 0.24), 0.70)
	var roof := _mat(Color(0.14, 0.44, 0.26), 0.65)
	# Panoramic Margalla hilltop viewing terrace overlooking Islamabad
	_cyl(root, 24.0, 27.0, 3.6, Vector3(0, 0.2, 0), stone, 20)
	_box(root, Vector3(38, 1.2, 22), Vector3(0, 1.6, 0), stone, Vector3.ZERO, body)
	# Scenic timber/stone viewing gazebo
	_box(root, Vector3(14, 0.6, 10), Vector3(0, 6.8, -4), roof)
	for cx in [-6.0, 6.0]:
		for cz in [-8.0, 0.0]:
			_cyl(root, 0.25, 0.28, 5.2, Vector3(cx, 4.2, cz), rail, 8)
	# Panoramic south railing looking out over Faisal Mosque & Blue Area
	_box(root, Vector3(34, 1.0, 0.35), Vector3(0, 2.7, 10.5), rail)


static func _build_pakistan_monument(root: Node3D, body: StaticBody3D) -> void:
	var granite := _mat(Color(0.86, 0.83, 0.78), 0.45)
	var cream := _mat(Color(0.95, 0.92, 0.84), 0.38)
	var gold := _mat(Color(0.92, 0.76, 0.28), 0.28, 0.75)
	# Raised Shakarparian terrace
	_cyl(root, 26.0, 30.0, 2.6, Vector3(0, 1.0, 0), granite, 24)
	# Central black/gold granite crescent & star emblem
	_cyl(root, 4.2, 4.8, 1.8, Vector3(0, 2.8, 0), gold, 14)
	# Iconic 4 large curved blooming lotus petals + 3 smaller inner petals!
	for i in range(4):
		var ang := i * TAU / 4.0 + 0.35
		var pos := Vector3(cos(ang) * 10.5, 11.5, sin(ang) * 10.5)
		var rot := Vector3(sin(ang) * 24.0, -rad_to_deg(ang) + 90.0, -cos(ang) * 24.0)
		_box(root, Vector3(8.5, 22.0, 2.2), pos, cream, rot, body)
		_box(root, Vector3(5.6, 18.0, 0.6), Vector3(cos(ang) * 9.5, 11.5, sin(ang) * 9.5), gold, rot)
	for i in range(3):
		var ang := i * TAU / 3.0 + 0.8
		var pos := Vector3(cos(ang) * 6.8, 7.5, sin(ang) * 6.8)
		var rot := Vector3(sin(ang) * 20.0, -rad_to_deg(ang) + 90.0, -cos(ang) * 20.0)
		_box(root, Vector3(4.6, 13.0, 1.6), pos, cream, rot)


static func _build_centaurus_mall(root: Node3D, body: StaticBody3D) -> void:
	var podium := _mat(Color(0.86, 0.88, 0.90), 0.42, 0.15)
	var glass := _mat(Color(0.24, 0.56, 0.74), 0.16, 0.55, Color(0.18, 0.42, 0.60), 0.35)
	var trim := _mat(Color(0.95, 0.96, 0.98), 0.35, 0.35)
	# Broad luxury shopping mall podium
	_box(root, Vector3(54, 12.0, 32), Vector3(0, 6.0, 0), podium, Vector3.ZERO, body)
	_box(root, Vector3(55, 1.2, 33), Vector3(0, 12.2, 0), trim)
	# Iconic 3 soaring Centaurus glass towers!
	var heights := [44.0, 56.0, 46.0]
	var xs := [-16.5, 0.0, 16.5]
	for i in range(3):
		var h: float = heights[i]
		_box(root, Vector3(11.5, h, 14.0), Vector3(xs[i], 12.0 + h * 0.5, 0), glass, Vector3.ZERO, body)
		_box(root, Vector3(12.2, 1.2, 14.6), Vector3(xs[i], 12.0 + h, 0), trim)


static func _build_parliament(root: Node3D, body: StaticBody3D) -> void:
	var white := _mat(Color(0.96, 0.96, 0.94), 0.40)
	var green := _mat(Color(0.04, 0.42, 0.20), 0.65)
	var gold := _mat(Color(0.92, 0.78, 0.30), 0.3, 0.6)
	# Grand stepped ceremonial Parliament House on Constitution Avenue
	_box(root, Vector3(58, 16.0, 26), Vector3(0, 8.0, 0), white, Vector3.ZERO, body)
	_box(root, Vector3(44, 6.0, 22), Vector3(0, 19.0, 0), white)
	for x in range(-22, 24, 6):
		_cyl(root, 0.65, 0.72, 15.0, Vector3(float(x), 8.0, 13.8), white, 8)
	# Pakistani Flag soaring out front!
	_cyl(root, 0.18, 0.25, 24.0, Vector3(0, 12.0, 22.0), gold, 8)
	_box(root, Vector3(2.2, 4.2, 0.16), Vector3(1.2, 21.8, 22.0), white)
	_box(root, Vector3(5.6, 4.2, 0.16), Vector3(5.1, 21.8, 22.0), green)


static func _build_dolmen_mall(root: Node3D, body: StaticBody3D) -> void:
	var glass := _mat(Color(0.20, 0.50, 0.66), 0.18, 0.5, Color(0.18, 0.38, 0.52), 0.3)
	var stone := _mat(Color(0.92, 0.88, 0.82), 0.45)
	_box(root, Vector3(46, 15, 28), Vector3(0, 7.5, 0), stone, Vector3.ZERO, body)
	_box(root, Vector3(22, 34, 18), Vector3(-10, 24, 0), glass, Vector3.ZERO, body)
	_box(root, Vector3(18, 28, 16), Vector3(12, 21, 0), glass, Vector3.ZERO, body)


static func _build_shahrah_hub(root: Node3D, body: StaticBody3D) -> void:
	var glass := _mat(Color(0.18, 0.38, 0.56), 0.2, 0.55, Color(0.16, 0.32, 0.48), 0.35)
	var concrete := _mat(Color(0.84, 0.84, 0.82), 0.55)
	_box(root, Vector3(18, 42, 18), Vector3(-12, 21, 0), glass, Vector3.ZERO, body)
	_box(root, Vector3(16, 34, 16), Vector3(12, 17, 4), concrete, Vector3.ZERO, body)


static func _build_plaza(root: Node3D, body: StaticBody3D, lm: Dictionary) -> void:
	var base := _mat(Color(0.92, 0.88, 0.80), 0.6)
	var accent := _mat(Color(0.08, 0.46, 0.28), 0.55)
	var ltype := str(lm.get("type", ""))
	if ltype == "park_pavilion":
		_cyl(root, 12.0, 13.0, 1.0, Vector3(0, 0.5, 0), base, 16)
		_cyl(root, 0.4, 9.5, 4.5, Vector3(0, 8.2, 0), accent, 12)
		for i in range(6):
			var a := i * TAU / 6.0
			_cyl(root, 0.3, 0.32, 5.8, Vector3(cos(a) * 7.5, 3.6, sin(a) * 7.5), base, 8)
	else:
		_box(root, Vector3(26, 11, 20), Vector3(0, 5.5, 0), base, Vector3.ZERO, body)
		_box(root, Vector3(27, 1.6, 21), Vector3(0, 11.4, 0), accent)
