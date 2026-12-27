class_name VehicleMeshBuilder
extends RefCounted
## Constructs distinct, immediately recognizable 3D vehicle models for all 14
## Pakistani vehicles (including Truck Art on buses/rickshaws, headlights,
## brake taillights, Pakistani plates, and spinning wheels).


static func _mat(col: Color, rough: float = 0.35, metal: float = 0.25, emit: Color = Color(0, 0, 0), emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _wheel(parent: Node3D, radius: float, width: float, pos: Vector3, mat_tire: Material, mat_rim: Material) -> Node3D:
	var w_piv := Node3D.new()
	w_piv.position = pos
	parent.add_child(w_piv)

	var tire := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = width
	cm.radial_segments = 12
	tire.mesh = cm
	tire.rotation_degrees.z = 90.0
	tire.material_override = mat_tire
	w_piv.add_child(tire)

	var rim := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = radius * 0.56
	rm.bottom_radius = radius * 0.56
	rm.height = width + 0.03
	rm.radial_segments = 10
	rim.mesh = rm
	rim.rotation_degrees.z = 90.0
	rim.material_override = mat_rim
	w_piv.add_child(rim)

	return w_piv


static func build_vehicle_mesh(spec: Dictionary, paint_color: Color) -> Dictionary:
	## Returns {"visual_root": Node3D, "wheels": Array[Node3D], "headlight_mat": StandardMaterial3D}
	var root := Node3D.new()
	var wheels: Array[Node3D] = []

	var style := str(spec.get("body_style", "sedan"))
	var sz: Vector3 = spec.get("size", Vector3(1.8, 1.45, 4.3))
	var w := sz.x
	var h := sz.y
	var l := sz.z

	var mat_body := _mat(paint_color, 0.28, 0.35)
	var mat_dark := _mat(Color(0.11, 0.12, 0.14), 0.72, 0.15)
	var mat_glass := _mat(Color(0.16, 0.26, 0.34), 0.10, 0.45)
	var mat_chrome := _mat(Color(0.84, 0.86, 0.88), 0.18, 0.82)
	var mat_tire := _mat(Color(0.08, 0.08, 0.09), 0.90, 0.0)
	var mat_head := _mat(Color(1.0, 0.96, 0.82), 0.2, 0.0, Color(1.0, 0.94, 0.72), 1.4)
	var mat_tail := _mat(Color(0.86, 0.10, 0.10), 0.25, 0.0, Color(0.95, 0.12, 0.10), 0.9)
	var mat_plate := _mat(Color(0.94, 0.96, 0.92), 0.5, 0.0)

	var mat_truck_art := _mat(Color(1, 1, 1), 0.42, 0.1)
	if ResourceLoader.exists("res://assets/textures/truck_art.png"):
		mat_truck_art.albedo_texture = load("res://assets/textures/truck_art.png")

	# Vehicle faces -Z in Godot!
	if style == "bike_cd70" or style == "bike_ybr":
		var is_ybr := (style == "bike_ybr")
		# Two wheels
		wheels.append(_wheel(root, 0.34, 0.11, Vector3(0.0, 0.34, -0.68), mat_tire, mat_chrome))
		wheels.append(_wheel(root, 0.34, 0.12, Vector3(0.0, 0.34, 0.66), mat_tire, mat_chrome))
		# Frame, iconic red/blue fuel tank, seat, engine block, chrome exhaust
		_box(root, Vector3(0.24, 0.36, 0.72), Vector3(0.0, 0.52, 0.0), mat_dark)
		_box(root, Vector3(0.32, 0.24, 0.62), Vector3(0.0, 0.82, -0.20), mat_body)
		_box(root, Vector3(0.28, 0.16, 0.78), Vector3(0.0, 0.76, 0.36), mat_dark)
		# Chrome silencer pipe
		_box(root, Vector3(0.08, 0.10, 0.95), Vector3(0.18, 0.38, 0.35), mat_chrome)
		# Front fork & handlebars
		_box(root, Vector3(0.12, 0.68, 0.10), Vector3(0.0, 0.72, -0.58), mat_chrome, Vector3(18, 0, 0))
		_box(root, Vector3(0.76, 0.06, 0.06), Vector3(0.0, 1.04, -0.48), mat_chrome)
		if is_ybr:
			# Sporty YBR front visor fairing
			_box(root, Vector3(0.36, 0.32, 0.28), Vector3(0.0, 0.96, -0.64), mat_body, Vector3(-18, 0, 0))
		# Headlight & taillight
		_box(root, Vector3(0.18, 0.16, 0.12), Vector3(0.0, 0.92, -0.72), mat_head)
		_box(root, Vector3(0.14, 0.10, 0.08), Vector3(0.0, 0.78, 0.84), mat_tail)

	elif style == "rickshaw" or style == "qingqi":
		var is_qingqi := (style == "qingqi")
		var mat_canopy := _mat(Color(0.96, 0.80, 0.14) if not is_qingqi else Color(0.86, 0.20, 0.22), 0.65, 0.0)
		# Classic 3 wheels (1 front steerable, 2 rear)
		wheels.append(_wheel(root, 0.26, 0.14, Vector3(0.0, 0.26, -l * 0.38), mat_tire, mat_chrome))
		wheels.append(_wheel(root, 0.28, 0.16, Vector3(-w * 0.44, 0.28, l * 0.32), mat_tire, mat_chrome))
		wheels.append(_wheel(root, 0.28, 0.16, Vector3(w * 0.44, 0.28, l * 0.32), mat_tire, mat_chrome))
		# Lower green/colorful rickshaw body + Pakistani truck-art rear panel
		_box(root, Vector3(w * 0.94, 0.56, l * 0.86), Vector3(0.0, 0.58, 0.06), mat_body)
		_box(root, Vector3(w * 0.96, 0.34, 0.12), Vector3(0.0, 0.86, l * 0.48), mat_truck_art)
		# Front windshield shield
		_box(root, Vector3(w * 0.82, 0.62, 0.12), Vector3(0.0, 1.12, -l * 0.30), mat_body, Vector3(-12, 0, 0))
		_box(root, Vector3(w * 0.68, 0.42, 0.14), Vector3(0.0, 1.24, -l * 0.28), mat_glass, Vector3(-12, 0, 0))
		# Curved yellow/red Pakistani canopy roof + steel struts
		_box(root, Vector3(w * 0.96, 0.18, l * 0.78), Vector3(0.0, h - 0.06, 0.06), mat_canopy)
		for sx in [-w * 0.44, w * 0.44]:
			_box(root, Vector3(0.06, 0.88, 0.06), Vector3(sx, 1.28, l * 0.36), mat_chrome)
			_box(root, Vector3(0.06, 0.88, 0.06), Vector3(sx, 1.28, -l * 0.22), mat_chrome)
		if is_qingqi:
			# Open rear facing side benches
			_box(root, Vector3(0.32, 0.22, 1.15), Vector3(-w * 0.32, 0.78, 0.45), mat_dark)
			_box(root, Vector3(0.32, 0.22, 1.15), Vector3(w * 0.32, 0.78, 0.45), mat_dark)
		# Bright front headlight + taillights
		_box(root, Vector3(0.24, 0.20, 0.12), Vector3(0.0, 0.72, -l * 0.42), mat_head)
		_box(root, Vector3(0.22, 0.14, 0.08), Vector3(-w * 0.35, 0.64, l * 0.49), mat_tail)
		_box(root, Vector3(0.22, 0.14, 0.08), Vector3(w * 0.35, 0.64, l * 0.49), mat_tail)

	elif style == "pak_bus":
		# Iconic colorful Pakistani W-11 / Truck-Art Minibus!
		for wz in [-l * 0.32, l * 0.30]:
			wheels.append(_wheel(root, 0.48, 0.26, Vector3(-w * 0.48, 0.48, wz), mat_tire, mat_chrome))
			wheels.append(_wheel(root, 0.48, 0.26, Vector3(w * 0.48, 0.48, wz), mat_tire, mat_chrome))
		# Main lower decorative truck-art hull
		_box(root, Vector3(w, 1.25, l), Vector3(0.0, 1.05, 0.0), mat_truck_art)
		# Upper window belt
		_box(root, Vector3(w * 0.98, 0.92, l * 0.97), Vector3(0.0, 2.08, 0.0), mat_glass)
		# Roof + festive Pakistani Taj (decorative arched front crown!)
		_box(root, Vector3(w * 1.02, 0.28, l * 1.02), Vector3(0.0, 2.66, 0.0), mat_body)
		_box(root, Vector3(w * 0.92, 0.48, 0.35), Vector3(0.0, 2.98, -l * 0.45), mat_truck_art)
		# Chrome bumper, dual headlights, taillights
		_box(root, Vector3(w * 1.04, 0.26, 0.24), Vector3(0.0, 0.56, -l * 0.51), mat_chrome)
		for sx in [-w * 0.36, w * 0.36]:
			_box(root, Vector3(0.32, 0.24, 0.10), Vector3(sx, 0.92, -l * 0.51), mat_head)
			_box(root, Vector3(0.32, 0.24, 0.10), Vector3(sx, 0.92, l * 0.51), mat_tail)

	elif style == "van_bolan":
		# Iconic boxy Suzuki Bolan / Carry Dabba delivery van
		for wz in [-l * 0.32, l * 0.32]:
			wheels.append(_wheel(root, 0.31, 0.18, Vector3(-w * 0.47, 0.31, wz), mat_tire, mat_chrome))
			wheels.append(_wheel(root, 0.31, 0.18, Vector3(w * 0.47, 0.31, wz), mat_tire, mat_chrome))
		_box(root, Vector3(w, 0.85, l), Vector3(0.0, 0.72, 0.0), mat_body)
		_box(root, Vector3(w * 0.96, 0.78, l * 0.95), Vector3(0.0, 1.48, 0.04), mat_body)
		_box(root, Vector3(w * 0.88, 0.52, 0.10), Vector3(0.0, 1.48, -l * 0.47), mat_glass)
		# Green Pakistani express delivery stripe
		_box(root, Vector3(w + 0.03, 0.22, l * 0.92), Vector3(0.0, 0.82, 0.0), _mat(Color(0.08, 0.52, 0.26)))
		for sx in [-w * 0.35, w * 0.35]:
			_box(root, Vector3(0.24, 0.18, 0.08), Vector3(sx, 0.68, -l * 0.50), mat_head)
			_box(root, Vector3(0.22, 0.24, 0.08), Vector3(sx, 0.74, l * 0.50), mat_tail)

	else:
		# Cars & SUVs: Mehran, Alto, Cultus, Civic, Corolla, Yaris, City, Fortuner!
		var is_suv := (style == "suv_vip")
		var is_hatch := style.begins_with("hatch")
		var is_sport := (style == "sedan_sport")

		var wr := 0.40 if is_suv else 0.32
		var clearance := 0.36 if is_suv else 0.24
		for wz in [-l * 0.31, l * 0.31]:
			wheels.append(_wheel(root, wr, 0.22 if is_suv else 0.18, Vector3(-w * 0.47, wr, wz), mat_tire, mat_chrome))
			wheels.append(_wheel(root, wr, 0.22 if is_suv else 0.18, Vector3(w * 0.47, wr, wz), mat_tire, mat_chrome))

		# Lower chassis body
		var body_h := 0.72 if is_suv else (0.56 if is_sport else 0.60)
		_box(root, Vector3(w, body_h, l), Vector3(0.0, clearance + body_h * 0.5, 0.0), mat_body)

		# Cabin greenhouse (pushed rearward on sedans, longer roof on SUV/hatchbacks!)
		var cab_l := l * (0.64 if (is_suv or is_hatch) else 0.52)
		var cab_z := 0.14 if is_hatch else (0.18 if is_suv else 0.08)
		var cab_h := 0.64 if is_suv else (0.52 if is_sport else 0.56)
		var cab_y := clearance + body_h + cab_h * 0.46
		_box(root, Vector3(w * 0.86, cab_h, cab_l), Vector3(0.0, cab_y, cab_z), mat_body)
		# Tinted glass band wrapping windshield, side windows & rear glass
		_box(root, Vector3(w * 0.89, cab_h * 0.74, cab_l * 0.88), Vector3(0.0, cab_y + 0.02, cab_z), mat_glass)
		_box(root, Vector3(w * 0.80, cab_h * 0.72, cab_l + 0.04), Vector3(0.0, cab_y + 0.02, cab_z), mat_glass)

		if is_suv:
			# Fortuner VIP roof rails & elevated chrome grille
			_box(root, Vector3(0.08, 0.09, cab_l * 0.88), Vector3(-w * 0.36, cab_y + cab_h * 0.54, cab_z), mat_chrome)
			_box(root, Vector3(0.08, 0.09, cab_l * 0.88), Vector3(w * 0.36, cab_y + cab_h * 0.54, cab_z), mat_chrome)

		# Front chrome grille, bumpers, Pakistani number plates, headlights & taillights
		_box(root, Vector3(w * 0.52, 0.22, 0.08), Vector3(0.0, clearance + body_h * 0.45, -l * 0.505), mat_dark)
		_box(root, Vector3(w * 0.48, 0.06, 0.10), Vector3(0.0, clearance + body_h * 0.52, -l * 0.508), mat_chrome)
		_box(root, Vector3(w * 1.02, 0.22, 0.18), Vector3(0.0, clearance + 0.12, -l * 0.48), mat_dark)
		_box(root, Vector3(w * 1.02, 0.22, 0.18), Vector3(0.0, clearance + 0.12, l * 0.48), mat_dark)
		_box(root, Vector3(0.38, 0.12, 0.04), Vector3(0.0, clearance + 0.16, -l * 0.51), mat_plate)
		_box(root, Vector3(0.38, 0.12, 0.04), Vector3(0.0, clearance + 0.16, l * 0.51), mat_plate)

		var light_y := clearance + body_h * 0.62
		for sx in [-w * 0.36, w * 0.36]:
			_box(root, Vector3(0.30, 0.16, 0.08), Vector3(sx, light_y, -l * 0.505), mat_head)
			_box(root, Vector3(0.34, 0.16, 0.08), Vector3(sx, light_y, l * 0.505), mat_tail)

	return {"visual_root": root, "wheels": wheels, "headlight_mat": mat_head}
