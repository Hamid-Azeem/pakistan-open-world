class_name VehicleMeshBuilder
extends RefCounted
## Next-Gen VehicleMeshBuilder v2.0 for all 16 Pakistani vehicles:
## - Steerable front wheel pivots + spinning wheel hubs
## - Functional brake lights, left/right turn indicator blinkers, and headlights
## - Working animated driver door pivot (swings open on enter/exit!)
## - First-Person Interior Dashboard Cockpit with rotating steering wheel & glowing dials!
## - Visual hood damage pivot + Emergency Rescue 1122 flashing red/blue lightbar!


static func _mat(col: Color, rough: float = 0.32, metal: float = 0.30, emit: Color = Color(0, 0, 0), emit_e: float = 0.0) -> StandardMaterial3D:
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


static func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top; cm.bottom_radius = r_bot; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _wheel(parent: Node3D, radius: float, width: float, pos: Vector3, mat_tire: Material, mat_rim: Material, is_front: bool, steer_list: Array[Node3D], spin_list: Array[Node3D]) -> void:
	var steer_piv := Node3D.new()
	steer_piv.position = pos
	parent.add_child(steer_piv)
	if is_front:
		steer_list.append(steer_piv)

	var spin_piv := Node3D.new()
	steer_piv.add_child(spin_piv)
	spin_list.append(spin_piv)

	_cyl(spin_piv, radius, radius, width, Vector3.ZERO, mat_tire, Vector3(0, 0, 90), 14)
	_cyl(spin_piv, radius * 0.58, radius * 0.58, width + 0.03, Vector3.ZERO, mat_rim, Vector3(0, 0, 90), 10)
	# Spoke detail bar so wheel spin is unmistakably visible!
	_box(spin_piv, Vector3(width + 0.04, radius * 0.95, 0.08), Vector3.ZERO, mat_tire)


static func build_vehicle_mesh(spec: Dictionary, paint_color: Color) -> Dictionary:
	var root := Node3D.new()
	var body_pivot := Node3D.new()  # Suspension bounce/roll/pitch applies to body while wheels stay grounded!
	root.add_child(body_pivot)

	var spin_wheels: Array[Node3D] = []
	var steer_wheels: Array[Node3D] = []

	var style := str(spec.get("body_style", "sedan"))
	var sz: Vector3 = spec.get("size", Vector3(1.8, 1.45, 4.3))
	var w := sz.x; var h := sz.y; var l := sz.z

	var mat_body := _mat(paint_color, 0.24, 0.42)
	var mat_dark := _mat(Color(0.11, 0.12, 0.14), 0.72, 0.15)
	var mat_glass := _mat(Color(0.14, 0.24, 0.34, 0.72), 0.08, 0.50)
	mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mat_chrome := _mat(Color(0.86, 0.88, 0.90), 0.16, 0.86)
	var mat_tire := _mat(Color(0.08, 0.08, 0.09), 0.92, 0.0)
	var mat_head := _mat(Color(1.0, 0.96, 0.82), 0.2, 0.0, Color(1.0, 0.94, 0.72), 0.6)
	var mat_brake := _mat(Color(0.82, 0.08, 0.08), 0.22, 0.0, Color(1.0, 0.10, 0.08), 0.55)
	var mat_ind_l := _mat(Color(0.92, 0.56, 0.08), 0.25, 0.0, Color(1.0, 0.64, 0.06), 0.0)
	var mat_ind_r := _mat(Color(0.92, 0.56, 0.08), 0.25, 0.0, Color(1.0, 0.64, 0.06), 0.0)
	var mat_plate := _mat(Color(0.95, 0.97, 0.92), 0.45, 0.0)
	var mat_siren_r: StandardMaterial3D = null
	var mat_siren_b: StandardMaterial3D = null

	var mat_truck_art := _mat(Color(1, 1, 1), 0.38, 0.10)
	if ResourceLoader.exists("res://assets/textures/truck_art.png"):
		mat_truck_art.albedo_texture = load("res://assets/textures/truck_art.png")

	var door_pivot: Node3D = null
	var hood_pivot: Node3D = null
	var exterior_cabin: Node3D = null

	if style == "bike_cd70" or style == "bike_ybr":
		var is_ybr := (style == "bike_ybr")
		_wheel(root, 0.34, 0.11, Vector3(0.0, 0.34, -0.68), mat_tire, mat_chrome, true, steer_wheels, spin_wheels)
		_wheel(root, 0.34, 0.12, Vector3(0.0, 0.34, 0.66), mat_tire, mat_chrome, false, steer_wheels, spin_wheels)
		_box(body_pivot, Vector3(0.24, 0.36, 0.72), Vector3(0.0, 0.52, 0.0), mat_dark)
		_box(body_pivot, Vector3(0.32, 0.24, 0.62), Vector3(0.0, 0.82, -0.20), mat_body)
		_box(body_pivot, Vector3(0.28, 0.16, 0.78), Vector3(0.0, 0.76, 0.36), mat_dark)
		_box(body_pivot, Vector3(0.08, 0.10, 0.95), Vector3(0.18, 0.38, 0.35), mat_chrome)
		_box(body_pivot, Vector3(0.12, 0.68, 0.10), Vector3(0.0, 0.72, -0.58), mat_chrome, Vector3(18, 0, 0))
		_box(body_pivot, Vector3(0.76, 0.06, 0.06), Vector3(0.0, 1.04, -0.48), mat_chrome)
		if is_ybr:
			_box(body_pivot, Vector3(0.36, 0.32, 0.28), Vector3(0.0, 0.96, -0.64), mat_body, Vector3(-18, 0, 0))
		_box(body_pivot, Vector3(0.18, 0.16, 0.12), Vector3(0.0, 0.92, -0.72), mat_head)
		_box(body_pivot, Vector3(0.14, 0.10, 0.08), Vector3(0.0, 0.78, 0.84), mat_brake)
		_box(body_pivot, Vector3(0.07, 0.07, 0.06), Vector3(-0.22, 0.78, 0.82), mat_ind_l)
		_box(body_pivot, Vector3(0.07, 0.07, 0.06), Vector3(0.22, 0.78, 0.82), mat_ind_r)

	elif style == "rickshaw" or style == "qingqi":
		var is_qingqi := (style == "qingqi")
		var mat_canopy := _mat(Color(0.96, 0.80, 0.14) if not is_qingqi else Color(0.86, 0.20, 0.22), 0.65, 0.0)
		_wheel(root, 0.26, 0.14, Vector3(0.0, 0.26, -l * 0.38), mat_tire, mat_chrome, true, steer_wheels, spin_wheels)
		_wheel(root, 0.28, 0.16, Vector3(-w * 0.44, 0.28, l * 0.32), mat_tire, mat_chrome, false, steer_wheels, spin_wheels)
		_wheel(root, 0.28, 0.16, Vector3(w * 0.44, 0.28, l * 0.32), mat_tire, mat_chrome, false, steer_wheels, spin_wheels)
		_box(body_pivot, Vector3(w * 0.94, 0.56, l * 0.86), Vector3(0.0, 0.58, 0.06), mat_body)
		_box(body_pivot, Vector3(w * 0.96, 0.36, 0.12), Vector3(0.0, 0.86, l * 0.48), mat_truck_art)
		_box(body_pivot, Vector3(w * 0.82, 0.62, 0.12), Vector3(0.0, 1.12, -l * 0.30), mat_body, Vector3(-12, 0, 0))
		_box(body_pivot, Vector3(w * 0.68, 0.42, 0.14), Vector3(0.0, 1.24, -l * 0.28), mat_glass, Vector3(-12, 0, 0))
		_box(body_pivot, Vector3(w * 0.96, 0.18, l * 0.78), Vector3(0.0, h - 0.06, 0.06), mat_canopy)
		for sx in [-w * 0.44, w * 0.44]:
			_box(body_pivot, Vector3(0.06, 0.88, 0.06), Vector3(sx, 1.28, l * 0.36), mat_chrome)
			_box(body_pivot, Vector3(0.06, 0.88, 0.06), Vector3(sx, 1.28, -l * 0.22), mat_chrome)
		if is_qingqi:
			_box(body_pivot, Vector3(0.32, 0.22, 1.15), Vector3(-w * 0.32, 0.78, 0.45), mat_dark)
			_box(body_pivot, Vector3(0.32, 0.22, 1.15), Vector3(w * 0.32, 0.78, 0.45), mat_dark)
		_box(body_pivot, Vector3(0.24, 0.20, 0.12), Vector3(0.0, 0.72, -l * 0.42), mat_head)
		_box(body_pivot, Vector3(0.22, 0.14, 0.08), Vector3(-w * 0.35, 0.64, l * 0.49), mat_brake)
		_box(body_pivot, Vector3(0.22, 0.14, 0.08), Vector3(w * 0.35, 0.64, l * 0.49), mat_brake)
		_box(body_pivot, Vector3(0.12, 0.10, 0.08), Vector3(-w * 0.44, 0.76, l * 0.49), mat_ind_l)
		_box(body_pivot, Vector3(0.12, 0.10, 0.08), Vector3(w * 0.44, 0.76, l * 0.49), mat_ind_r)

	elif style == "pak_bus" or style == "bedford_truck":
		var is_truck := (style == "bedford_truck")
		for wz in [-l * 0.32, l * 0.30]:
			var is_f: bool = (float(wz) < 0.0)
			_wheel(root, 0.50, 0.28, Vector3(-w * 0.48, 0.50, wz), mat_tire, mat_chrome, is_f, steer_wheels, spin_wheels)
			_wheel(root, 0.50, 0.28, Vector3(w * 0.48, 0.50, wz), mat_tire, mat_chrome, is_f, steer_wheels, spin_wheels)
		if is_truck:
			# Iconic Pakistani Bedford Jingle Truck! Extended nose hood + carved wood taj + tall ornate cargo bed!
			_box(body_pivot, Vector3(w * 0.72, 0.95, 1.85), Vector3(0.0, 1.10, -l * 0.38), mat_truck_art)
			_box(body_pivot, Vector3(w * 0.92, 1.65, 1.55), Vector3(0.0, 1.68, -l * 0.18), mat_body)
			_box(body_pivot, Vector3(w * 0.86, 0.65, 0.14), Vector3(0.0, 2.02, -l * 0.29), mat_glass)
			# Iconic towering painted wooden crown (Taj) above cab!
			_box(body_pivot, Vector3(w * 0.96, 0.78, 0.55), Vector3(0.0, 2.95, -l * 0.22), mat_truck_art)
			# Ornate high wooden cargo box wrapped in Pakistani truck art!
			_box(body_pivot, Vector3(w, 2.05, l * 0.62), Vector3(0.0, 1.82, l * 0.18), mat_truck_art)
			_box(body_pivot, Vector3(w * 1.04, 0.28, 0.26), Vector3(0.0, 0.60, -l * 0.52), mat_chrome)
		else:
			_box(body_pivot, Vector3(w, 1.25, l), Vector3(0.0, 1.05, 0.0), mat_truck_art)
			_box(body_pivot, Vector3(w * 0.98, 0.92, l * 0.97), Vector3(0.0, 2.08, 0.0), mat_glass)
			_box(body_pivot, Vector3(w * 1.02, 0.28, l * 1.02), Vector3(0.0, 2.66, 0.0), mat_body)
			_box(body_pivot, Vector3(w * 0.92, 0.48, 0.35), Vector3(0.0, 2.98, -l * 0.45), mat_truck_art)
			_box(body_pivot, Vector3(w * 1.04, 0.26, 0.24), Vector3(0.0, 0.56, -l * 0.51), mat_chrome)
		for sx in [-w * 0.36, w * 0.36]:
			_box(body_pivot, Vector3(0.32, 0.24, 0.10), Vector3(sx, 0.92, -l * 0.51), mat_head)
			_box(body_pivot, Vector3(0.32, 0.24, 0.10), Vector3(sx, 0.92, l * 0.51), mat_brake)
		_box(body_pivot, Vector3(0.18, 0.18, 0.10), Vector3(-w * 0.46, 0.92, l * 0.51), mat_ind_l)
		_box(body_pivot, Vector3(0.18, 0.18, 0.10), Vector3(w * 0.46, 0.92, l * 0.51), mat_ind_r)

	elif style == "van_bolan" or style == "ambulance":
		var is_amb := (style == "ambulance")
		var wr := 0.38 if is_amb else 0.31
		for wz in [-l * 0.32, l * 0.32]:
			var is_f: bool = (float(wz) < 0.0)
			_wheel(root, wr, 0.20, Vector3(-w * 0.47, wr, wz), mat_tire, mat_chrome, is_f, steer_wheels, spin_wheels)
			_wheel(root, wr, 0.20, Vector3(w * 0.47, wr, wz), mat_tire, mat_chrome, is_f, steer_wheels, spin_wheels)
		_box(body_pivot, Vector3(w, h * 0.48, l), Vector3(0.0, wr + h * 0.22, 0.0), mat_body)
		_box(body_pivot, Vector3(w * 0.96, h * 0.44, l * 0.94), Vector3(0.0, wr + h * 0.64, 0.06), mat_body)
		_box(body_pivot, Vector3(w * 0.88, h * 0.30, 0.12), Vector3(0.0, wr + h * 0.64, -l * 0.46), mat_glass)
		# Accent racing stripe (Green for Bolan Delivery, Rescue 1122 Red & Green cross for Ambulance!)
		var stripe_col := Color(0.86, 0.12, 0.14) if is_amb else Color(0.08, 0.52, 0.26)
		_box(body_pivot, Vector3(w + 0.03, 0.26, l * 0.92), Vector3(0.0, wr + h * 0.30, 0.0), _mat(stripe_col, 0.4))
		if is_amb:
			# Iconic Rescue 1122 / Edhi flashing red & blue roof lightbar!
			mat_siren_r = _mat(Color(1.0, 0.12, 0.12), 0.2, 0.0, Color(1.0, 0.08, 0.08), 3.4)
			mat_siren_b = _mat(Color(0.12, 0.42, 1.0), 0.2, 0.0, Color(0.12, 0.48, 1.0), 3.4)
			_box(body_pivot, Vector3(0.55, 0.22, 0.36), Vector3(-0.34, wr + h * 0.90, -l * 0.22), mat_siren_r)
			_box(body_pivot, Vector3(0.55, 0.22, 0.36), Vector3(0.34, wr + h * 0.90, -l * 0.22), mat_siren_b)
		for sx in [-w * 0.35, w * 0.35]:
			_box(body_pivot, Vector3(0.26, 0.20, 0.08), Vector3(sx, wr + 0.42, -l * 0.50), mat_head)
			_box(body_pivot, Vector3(0.24, 0.26, 0.08), Vector3(sx, wr + 0.46, l * 0.50), mat_brake)
		_box(body_pivot, Vector3(0.14, 0.14, 0.08), Vector3(-w * 0.44, wr + 0.46, l * 0.50), mat_ind_l)
		_box(body_pivot, Vector3(0.14, 0.14, 0.08), Vector3(w * 0.44, wr + 0.46, l * 0.50), mat_ind_r)

	else:
		# Cars & SUVs: Mehran, Alto, Cultus, Civic, Corolla, Yaris, City, Fortuner!
		var is_suv := (style == "suv_vip")
		var is_hatch := style.begins_with("hatch")
		var is_sport := (style == "sedan_sport")

		var wr := 0.40 if is_suv else 0.32
		var clearance := 0.36 if is_suv else 0.24
		for wz in [-l * 0.31, l * 0.31]:
			var is_f: bool = (float(wz) < 0.0)
			_wheel(root, wr, 0.22 if is_suv else 0.18, Vector3(-w * 0.47, wr, wz), mat_tire, mat_chrome, is_f, steer_wheels, spin_wheels)
			_wheel(root, wr, 0.22 if is_suv else 0.18, Vector3(w * 0.47, wr, wz), mat_tire, mat_chrome, is_f, steer_wheels, spin_wheels)

		var body_h := 0.72 if is_suv else (0.56 if is_sport else 0.60)
		_box(body_pivot, Vector3(w, body_h, l), Vector3(0.0, clearance + body_h * 0.5, 0.0), mat_body)

		# Separate damageable hood panel (buckles upward when vehicle is heavily crashed!)
		hood_pivot = Node3D.new()
		hood_pivot.position = Vector3(0.0, clearance + body_h, -l * 0.16)
		body_pivot.add_child(hood_pivot)
		_box(hood_pivot, Vector3(w * 0.90, 0.08, l * 0.32), Vector3(0.0, 0.02, -l * 0.16), mat_body)

		# Working animated driver-side door pivot (swings outward when entering/exiting!)
		door_pivot = Node3D.new()
		door_pivot.position = Vector3(-w * 0.505, clearance + body_h * 0.5, -l * 0.16)
		body_pivot.add_child(door_pivot)
		_box(door_pivot, Vector3(0.08, body_h * 0.90, l * 0.32), Vector3(0.0, 0.0, l * 0.16), mat_body)
		_box(door_pivot, Vector3(0.10, 0.06, 0.18), Vector3(-0.02, 0.12, l * 0.24), mat_chrome)  # Door handle!

		exterior_cabin = Node3D.new()
		body_pivot.add_child(exterior_cabin)
		var cab_l := l * (0.64 if (is_suv or is_hatch) else 0.52)
		var cab_z := 0.14 if is_hatch else (0.18 if is_suv else 0.08)
		var cab_h := 0.64 if is_suv else (0.52 if is_sport else 0.56)
		var cab_y := clearance + body_h + cab_h * 0.46
		_box(exterior_cabin, Vector3(w * 0.86, cab_h, cab_l), Vector3(0.0, cab_y, cab_z), mat_body)
		_box(exterior_cabin, Vector3(w * 0.89, cab_h * 0.74, cab_l * 0.88), Vector3(0.0, cab_y + 0.02, cab_z), mat_glass)
		_box(exterior_cabin, Vector3(w * 0.80, cab_h * 0.72, cab_l + 0.04), Vector3(0.0, cab_y + 0.02, cab_z), mat_glass)

		# Side wing mirrors!
		_box(body_pivot, Vector3(0.22, 0.13, 0.12), Vector3(-w * 0.54, clearance + body_h + 0.12, -l * 0.12), mat_body)
		_box(body_pivot, Vector3(0.22, 0.13, 0.12), Vector3(w * 0.54, clearance + body_h + 0.12, -l * 0.12), mat_body)

		if is_suv:
			_box(exterior_cabin, Vector3(0.08, 0.09, cab_l * 0.88), Vector3(-w * 0.36, cab_y + cab_h * 0.54, cab_z), mat_chrome)
			_box(exterior_cabin, Vector3(0.08, 0.09, cab_l * 0.88), Vector3(w * 0.36, cab_y + cab_h * 0.54, cab_z), mat_chrome)

		_box(body_pivot, Vector3(w * 0.52, 0.22, 0.08), Vector3(0.0, clearance + body_h * 0.45, -l * 0.505), mat_dark)
		_box(body_pivot, Vector3(w * 0.48, 0.06, 0.10), Vector3(0.0, clearance + body_h * 0.52, -l * 0.508), mat_chrome)
		_box(body_pivot, Vector3(w * 1.02, 0.22, 0.18), Vector3(0.0, clearance + 0.12, -l * 0.48), mat_dark)
		_box(body_pivot, Vector3(w * 1.02, 0.22, 0.18), Vector3(0.0, clearance + 0.12, l * 0.48), mat_dark)
		_box(body_pivot, Vector3(0.38, 0.12, 0.04), Vector3(0.0, clearance + 0.16, -l * 0.51), mat_plate)
		_box(body_pivot, Vector3(0.38, 0.12, 0.04), Vector3(0.0, clearance + 0.16, l * 0.51), mat_plate)

		var light_y := clearance + body_h * 0.62
		for sx in [-w * 0.36, w * 0.36]:
			_box(body_pivot, Vector3(0.30, 0.16, 0.08), Vector3(sx, light_y, -l * 0.505), mat_head)
			_box(body_pivot, Vector3(0.34, 0.16, 0.08), Vector3(sx, light_y, l * 0.505), mat_brake)
		_box(body_pivot, Vector3(0.14, 0.12, 0.09), Vector3(-w * 0.46, light_y, -l * 0.505), mat_ind_l)
		_box(body_pivot, Vector3(0.14, 0.12, 0.09), Vector3(-w * 0.46, light_y, l * 0.505), mat_ind_l)
		_box(body_pivot, Vector3(0.14, 0.12, 0.09), Vector3(w * 0.46, light_y, -l * 0.505), mat_ind_r)
		_box(body_pivot, Vector3(0.14, 0.12, 0.09), Vector3(w * 0.46, light_y, l * 0.505), mat_ind_r)

	# FIRST-PERSON INTERIOR COCKPIT DASHBOARD & ROTATING STEERING WHEEL!
	var cockpit := Node3D.new()
	cockpit.visible = false
	body_pivot.add_child(cockpit)
	var dash_z := -l * 0.18
	var dash_y := h * 0.68
	var mat_dash := _mat(Color(0.11, 0.12, 0.15), 0.72, 0.08)
	var mat_dial := _mat(Color(0.14, 0.90, 0.76), 0.2, 0.0, Color(0.14, 0.94, 0.78), 2.4)
	var mat_dial_rpm := _mat(Color(1.0, 0.66, 0.18), 0.2, 0.0, Color(1.0, 0.64, 0.16), 2.4)
	_box(cockpit, Vector3(w * 0.90, 0.28, 0.46), Vector3(0.0, dash_y, dash_z), mat_dash)
	var drv_x := 0.0 if (style.begins_with("bike") or style == "rickshaw" or style == "qingqi") else 0.34
	# Illuminated Pakistani dashboard instrument cluster & infotainment screen!
	_box(cockpit, Vector3(0.42, 0.18, 0.06), Vector3(drv_x, dash_y + 0.19, dash_z + 0.18), mat_dark)
	_cyl(cockpit, 0.065, 0.065, 0.05, Vector3(drv_x - 0.10, dash_y + 0.19, dash_z + 0.21), mat_dial, Vector3(90, 0, 0), 12)
	_cyl(cockpit, 0.065, 0.065, 0.05, Vector3(drv_x + 0.10, dash_y + 0.19, dash_z + 0.21), mat_dial_rpm, Vector3(90, 0, 0), 12)
	_box(cockpit, Vector3(0.28, 0.16, 0.05), Vector3(0.0, dash_y + 0.17, dash_z + 0.21), _mat(Color(0.10, 0.42, 0.34), 0.2, 0.0, Color(0.14, 0.68, 0.50), 1.4))
	# Animated 3D steering wheel right in front of driver!
	var steering_wheel := Node3D.new()
	steering_wheel.position = Vector3(drv_x, dash_y + 0.21, dash_z + 0.38)
	steering_wheel.rotation_degrees.x = -18.0
	cockpit.add_child(steering_wheel)
	_cyl(steering_wheel, 0.17, 0.17, 0.04, Vector3.ZERO, mat_dark, Vector3(90, 0, 0), 16)
	_cyl(steering_wheel, 0.13, 0.13, 0.045, Vector3.ZERO, mat_dash, Vector3(90, 0, 0), 14)
	_box(steering_wheel, Vector3(0.32, 0.04, 0.05), Vector3.ZERO, mat_chrome)
	_box(steering_wheel, Vector3(0.04, 0.16, 0.05), Vector3(0.0, -0.08, 0.0), mat_chrome)
	# Sleek A-pillars & roof header framing the windshield cleanly
	_box(cockpit, Vector3(0.07, 0.72, 0.08), Vector3(-w * 0.44, dash_y + 0.44, dash_z + 0.06), mat_dash, Vector3(-22, 0, 0))
	_box(cockpit, Vector3(0.07, 0.72, 0.08), Vector3(w * 0.44, dash_y + 0.44, dash_z + 0.06), mat_dash, Vector3(-22, 0, 0))
	_box(cockpit, Vector3(w * 0.92, 0.08, 0.16), Vector3(0.0, dash_y + 0.76, dash_z + 0.22), mat_dash)
	# Rearview mirror hanging from top center windshield!
	_box(cockpit, Vector3(0.24, 0.07, 0.04), Vector3(0.0, dash_y + 0.66, dash_z + 0.24), mat_dark)

	return {
		"visual_root": root,
		"body_pivot": body_pivot,
		"wheels": spin_wheels,
		"steer_wheels": steer_wheels,
		"headlight_mat": mat_head,
		"brakelight_mat": mat_brake,
		"ind_left_mat": mat_ind_l,
		"ind_right_mat": mat_ind_r,
		"siren_r_mat": mat_siren_r,
		"siren_b_mat": mat_siren_b,
		"door_pivot": door_pivot,
		"hood_pivot": hood_pivot,
		"exterior_cabin": exterior_cabin,
		"cockpit": cockpit,
		"steering_wheel": steering_wheel,
		"cockpit_eye_local": Vector3(drv_x, dash_y + 0.46, dash_z + 0.86),
	}
