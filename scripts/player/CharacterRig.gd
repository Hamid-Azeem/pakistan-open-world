class_name CharacterRig
extends Node3D
## Procedural articulated 3D humanoid rig for playable characters Muqu (Male)
## and Cuto (Female), plus reusable Pakistani NPC styling, customizable outfits,
## and smooth procedural animations (idle, walk, run, jump, drive, interact).

const OUTFIT_CATALOG := {
	"muqu": [
		{
			"id": "street_casual",
			"name": "Karachi Street Casual",
			"price": 0,
			"top": Color(0.14, 0.25, 0.42),
			"accent": Color(0.92, 0.90, 0.84),
			"pants": Color(0.18, 0.22, 0.30),
			"shoes": Color(0.90, 0.90, 0.92),
			"kurta": false,
			"waistcoat": false,
		},
		{
			"id": "shalwar_kameez",
			"name": "Classic Shalwar Kameez",
			"price": 0,
			"top": Color(0.93, 0.91, 0.85),
			"accent": Color(0.18, 0.26, 0.20),
			"pants": Color(0.91, 0.89, 0.83),
			"shoes": Color(0.32, 0.20, 0.12),
			"kurta": true,
			"waistcoat": true,
		},
		{
			"id": "islamabad_jacket",
			"name": "Margalla Smart Jacket",
			"price": 800,
			"top": Color(0.18, 0.20, 0.22),
			"accent": Color(0.74, 0.48, 0.20),
			"pants": Color(0.45, 0.38, 0.30),
			"shoes": Color(0.24, 0.16, 0.10),
			"kurta": false,
			"waistcoat": false,
		},
		{
			"id": "cricket_green",
			"name": "Green Team Jersey",
			"price": 600,
			"top": Color(0.06, 0.48, 0.24),
			"accent": Color(0.95, 0.84, 0.26),
			"pants": Color(0.10, 0.26, 0.16),
			"shoes": Color(0.94, 0.95, 0.94),
			"kurta": false,
			"waistcoat": false,
		},
	],
	"cuto": [
		{
			"id": "modern_kurti",
			"name": "Modern Embroidered Kurti",
			"price": 0,
			"top": Color(0.10, 0.46, 0.48),
			"accent": Color(0.94, 0.78, 0.36),
			"dupatta": Color(0.86, 0.32, 0.36),
			"pants": Color(0.94, 0.92, 0.88),
			"shoes": Color(0.34, 0.20, 0.16),
			"kurta": true,
		},
		{
			"id": "classic_shalwar",
			"name": "Emerald Shalwar Kameez",
			"price": 0,
			"top": Color(0.09, 0.42, 0.28),
			"accent": Color(0.95, 0.82, 0.40),
			"dupatta": Color(0.96, 0.88, 0.62),
			"pants": Color(0.95, 0.93, 0.88),
			"shoes": Color(0.74, 0.56, 0.26),
			"kurta": true,
		},
		{
			"id": "islamabad_chic",
			"name": "F-7 Pastel Cardigan",
			"price": 850,
			"top": Color(0.68, 0.56, 0.62),
			"accent": Color(0.96, 0.94, 0.90),
			"dupatta": Color(0.24, 0.32, 0.44),
			"pants": Color(0.22, 0.24, 0.30),
			"shoes": Color(0.28, 0.20, 0.18),
			"kurta": true,
		},
		{
			"id": "festive_gulabo",
			"name": "Festive Coral & Gold",
			"price": 1100,
			"top": Color(0.78, 0.22, 0.34),
			"accent": Color(0.98, 0.84, 0.34),
			"dupatta": Color(0.96, 0.72, 0.28),
			"pants": Color(0.96, 0.90, 0.78),
			"shoes": Color(0.84, 0.66, 0.24),
			"kurta": true,
		},
	],
}

var char_id: String = "muqu"
var outfit_id: String = "street_casual"
var is_female: bool = false

var _root_pivot: Node3D
var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _dupatta: Node3D

var _anim_time: float = 0.0
var _interact_timer: float = 0.0


func build_character(p_char_id: String, p_outfit_id: String = "") -> void:
	char_id = p_char_id
	is_female = (char_id == "cuto")
	var list: Array = OUTFIT_CATALOG.get(char_id, OUTFIT_CATALOG["muqu"])
	var spec: Dictionary = list[0]
	for item in list:
		if item["id"] == p_outfit_id:
			spec = item
			break
	outfit_id = spec["id"]
	_build_rig_from_spec(spec, is_female, Color(0.74, 0.55, 0.41) if not is_female else Color(0.80, 0.62, 0.48), false)


func build_npc(female: bool, rng: RandomNumberGenerator, role: String = "civilian") -> void:
	is_female = female
	char_id = "npc"
	var skins := [
		Color(0.78, 0.60, 0.45),
		Color(0.72, 0.53, 0.39),
		Color(0.66, 0.47, 0.34),
		Color(0.82, 0.65, 0.51),
	]
	var skin: Color = skins[rng.randi() % skins.size()]
	var spec: Dictionary = {}
	if female:
		var tops := [Color(0.68, 0.20, 0.32), Color(0.14, 0.46, 0.42), Color(0.46, 0.24, 0.52), Color(0.80, 0.50, 0.22), Color(0.20, 0.36, 0.58)]
		var dupattas := [Color(0.95, 0.84, 0.45), Color(0.92, 0.92, 0.90), Color(0.88, 0.36, 0.44), Color(0.22, 0.62, 0.54)]
		spec = {
			"top": tops[rng.randi() % tops.size()],
			"accent": Color(0.94, 0.82, 0.42),
			"dupatta": dupattas[rng.randi() % dupattas.size()],
			"pants": Color(0.92, 0.90, 0.86),
			"shoes": Color(0.26, 0.18, 0.14),
			"kurta": true,
		}
	else:
		var tops := [Color(0.92, 0.90, 0.86), Color(0.22, 0.32, 0.46), Color(0.24, 0.38, 0.28), Color(0.56, 0.48, 0.38), Color(0.32, 0.26, 0.24)]
		var kurta := rng.randf() < 0.62 or role == "uncle" or role == "shopkeeper"
		spec = {
			"top": tops[rng.randi() % tops.size()],
			"accent": Color(0.18, 0.22, 0.26),
			"pants": Color(0.90, 0.88, 0.84) if kurta else Color(0.18, 0.20, 0.26),
			"shoes": Color(0.24, 0.16, 0.12),
			"kurta": kurta,
			"waistcoat": (role == "uncle" or role == "shopkeeper" or rng.randf() < 0.25),
		}
	var has_cap := (not female and (role == "uncle" or rng.randf() < 0.18))
	_build_rig_from_spec(spec, female, skin, has_cap)


func _make_mat(col: Color, rough: float = 0.72) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_capsule(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 4
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 8
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_rig_from_spec(spec: Dictionary, female: bool, skin_col: Color, has_cap: bool) -> void:
	for c in get_children():
		c.queue_free()

	var mat_skin := _make_mat(skin_col, 0.65)
	var mat_hair := _make_mat(Color(0.08, 0.06, 0.05), 0.78)
	var mat_eye := _make_mat(Color(0.06, 0.05, 0.05), 0.2)
	var mat_top := _make_mat(spec.get("top", Color(0.2, 0.3, 0.5)), 0.76)
	var mat_accent := _make_mat(spec.get("accent", Color(0.9, 0.8, 0.4)), 0.65)
	var mat_pants := _make_mat(spec.get("pants", Color(0.2, 0.2, 0.25)), 0.80)
	var mat_shoes := _make_mat(spec.get("shoes", Color(0.2, 0.15, 0.12)), 0.55)

	var h_scale := 0.94 if female else 1.0
	var shoulder_w := 0.38 if female else 0.45

	_root_pivot = Node3D.new()
	_root_pivot.scale = Vector3(h_scale, h_scale, h_scale)
	add_child(_root_pivot)

	_hips = Node3D.new()
	_hips.position = Vector3(0.0, 0.92, 0.0)
	_root_pivot.add_child(_hips)

	# Pelvis / waist
	_add_box(_hips, Vector3(shoulder_w * 0.78, 0.18, 0.22), Vector3(0.0, 0.0, 0.0), mat_pants)

	# Torso
	_torso = Node3D.new()
	_torso.position = Vector3(0.0, 0.10, 0.0)
	_hips.add_child(_torso)

	_add_box(_torso, Vector3(shoulder_w, 0.50, 0.23), Vector3(0.0, 0.26, 0.0), mat_top)
	# Collar/embroidered placket stripe
	_add_box(_torso, Vector3(0.07, 0.26, 0.245), Vector3(0.0, 0.36, -0.005), mat_accent)

	# Kurta / Kameez long flowing hem
	if bool(spec.get("kurta", false)):
		_add_box(_torso, Vector3(shoulder_w * 0.96, 0.36, 0.25), Vector3(0.0, -0.10, 0.0), mat_top)
		_add_box(_torso, Vector3(shoulder_w * 0.98, 0.05, 0.26), Vector3(0.0, -0.27, 0.0), mat_accent)

	# Pakistani Waistcoat (for Shalwar Kameez / Uncle NPCs)
	if bool(spec.get("waistcoat", false)):
		_add_box(_torso, Vector3(shoulder_w + 0.025, 0.44, 0.255), Vector3(0.0, 0.25, 0.0), mat_accent)
		_add_box(_torso, Vector3(0.09, 0.42, 0.265), Vector3(0.0, 0.26, -0.01), mat_top)

	# Graceful draped Dupatta for Cuto & female NPCs
	_dupatta = null
	if female and spec.has("dupatta"):
		var mat_dup := _make_mat(spec["dupatta"], 0.68)
		_dupatta = Node3D.new()
		_dupatta.position = Vector3(0.0, 0.48, 0.0)
		_torso.add_child(_dupatta)
		# Draped diagonally across shoulder & chest + flowing back tail
		_add_box(_dupatta, Vector3(0.11, 0.46, 0.27), Vector3(-0.14, -0.20, 0.0), mat_dup)
		var sash := _add_box(_dupatta, Vector3(0.36, 0.10, 0.27), Vector3(0.0, -0.24, -0.01), mat_dup)
		sash.rotation_degrees.z = -24.0
		_add_box(_dupatta, Vector3(0.12, 0.56, 0.05), Vector3(-0.15, -0.34, 0.14), mat_dup)

	# Head & Face (faces -Z in Godot forward convention!)
	_head = Node3D.new()
	_head.position = Vector3(0.0, 0.56, 0.0)
	_torso.add_child(_head)

	# Neck
	_add_capsule(_head, 0.055, 0.12, Vector3(0.0, 0.03, 0.0), mat_skin)
	# Head cranium
	_add_sphere(_head, 0.145, Vector3(0.0, 0.18, 0.0), mat_skin)
	# Eyes (facing -Z)
	_add_sphere(_head, 0.018, Vector3(-0.05, 0.20, -0.13), mat_eye)
	_add_sphere(_head, 0.018, Vector3(0.05, 0.20, -0.13), mat_eye)
	# Nose
	_add_box(_head, Vector3(0.025, 0.04, 0.03), Vector3(0.0, 0.17, -0.145), mat_skin)

	# Hair styling
	if female:
		# Hair crown + graceful long flowing back hair
		_add_sphere(_head, 0.153, Vector3(0.0, 0.22, 0.025), mat_hair)
		_add_box(_head, Vector3(0.24, 0.34, 0.11), Vector3(0.0, 0.06, 0.11), mat_hair)
		if spec.has("dupatta"):
			# Light scarf trim over hair crown
			var mat_scarf := _make_mat(spec["dupatta"], 0.68)
			_add_box(_head, Vector3(0.27, 0.05, 0.18), Vector3(0.0, 0.33, 0.05), mat_scarf)
	else:
		# Modern styled Pakistani male hair
		_add_box(_head, Vector3(0.27, 0.10, 0.27), Vector3(0.0, 0.30, 0.01), mat_hair)
		_add_box(_head, Vector3(0.28, 0.11, 0.12), Vector3(0.0, 0.22, 0.10), mat_hair)
		# Subtle trimmed stubble / jawline detail for Muqu
		if char_id == "muqu":
			_add_box(_head, Vector3(0.16, 0.045, 0.04), Vector3(0.0, 0.10, -0.125), _make_mat(Color(0.16, 0.12, 0.10), 0.9))
		if has_cap:
			# Classic Pakistani Jinnah / Sindhi prayer cap
			_add_box(_head, Vector3(0.24, 0.11, 0.26), Vector3(0.0, 0.36, 0.0), _make_mat(Color(0.15, 0.15, 0.17), 0.8))

	# Arms
	var arm_x := shoulder_w * 0.5 + 0.075
	_arm_l = Node3D.new()
	_arm_l.position = Vector3(-arm_x, 0.46, 0.0)
	_torso.add_child(_arm_l)
	_add_capsule(_arm_l, 0.058, 0.32, Vector3(0.0, -0.14, 0.0), mat_top)
	_add_capsule(_arm_l, 0.048, 0.28, Vector3(0.0, -0.40, 0.0), mat_skin)

	_arm_r = Node3D.new()
	_arm_r.position = Vector3(arm_x, 0.46, 0.0)
	_torso.add_child(_arm_r)
	_add_capsule(_arm_r, 0.058, 0.32, Vector3(0.0, -0.14, 0.0), mat_top)
	_add_capsule(_arm_r, 0.048, 0.28, Vector3(0.0, -0.40, 0.0), mat_skin)

	# Legs
	var leg_x := 0.105 if female else 0.12
	_leg_l = Node3D.new()
	_leg_l.position = Vector3(-leg_x, -0.06, 0.0)
	_hips.add_child(_leg_l)
	_add_capsule(_leg_l, 0.078, 0.72, Vector3(0.0, -0.38, 0.0), mat_pants)
	_add_box(_leg_l, Vector3(0.13, 0.09, 0.24), Vector3(0.0, -0.80, -0.04), mat_shoes)

	_leg_r = Node3D.new()
	_leg_r.position = Vector3(leg_x, -0.06, 0.0)
	_hips.add_child(_leg_r)
	_add_capsule(_leg_r, 0.078, 0.72, Vector3(0.0, -0.38, 0.0), mat_pants)
	_add_box(_leg_r, Vector3(0.13, 0.09, 0.24), Vector3(0.0, -0.80, -0.04), mat_shoes)


func trigger_interact_wave() -> void:
	_interact_timer = 0.85


func update_animation(delta: float, speed: float, is_sprinting: bool, in_air: bool, drive_mode: String = "") -> void:
	if _hips == null:
		return
	if _interact_timer > 0.0:
		_interact_timer = maxf(0.0, _interact_timer - delta)

	if drive_mode != "":
		# Seated driving pose (car / rickshaw / bike)
		_hips.position.y = 0.56 if drive_mode == "car" else 0.68
		_torso.rotation = Vector3(-0.18 if drive_mode == "bike" else 0.06, 0.0, 0.0)
		_leg_l.rotation.x = 1.35 if drive_mode == "car" else 0.85
		_leg_r.rotation.x = 1.35 if drive_mode == "car" else 0.85
		_arm_l.rotation = Vector3(0.95, 0.0, 0.18)
		_arm_r.rotation = Vector3(0.95, 0.0, -0.18)
		_head.rotation = Vector3(0.0, 0.0, 0.0)
		return

	if in_air:
		_hips.position.y = lerpf(_hips.position.y, 0.96, delta * 10.0)
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.55, delta * 10.0)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, -0.45, delta * 10.0)
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -0.8, delta * 10.0)
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, 0.6, delta * 10.0)
		return

	if speed > 0.35:
		var freq := 11.5 if is_sprinting else 7.8
		var amp := 0.82 if is_sprinting else 0.52
		_anim_time += delta * freq
		var swing := sin(_anim_time) * amp
		_leg_l.rotation.x = swing
		_leg_r.rotation.x = -swing
		_arm_l.rotation.x = -swing * 0.85
		_arm_r.rotation.x = swing * 0.85
		_hips.position.y = 0.92 + absf(cos(_anim_time)) * (0.075 if is_sprinting else 0.038)
		_torso.rotation.x = -0.14 if is_sprinting else -0.04
		_torso.rotation.y = sin(_anim_time) * 0.08
		if _dupatta:
			_dupatta.rotation.x = 0.12 + absf(swing) * 0.18
	else:
		_anim_time += delta * 2.2
		_hips.position.y = 0.92 + sin(_anim_time) * 0.015
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, delta * 10.0)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, delta * 10.0)
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, sin(_anim_time) * 0.04, delta * 8.0)
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -sin(_anim_time) * 0.04, delta * 8.0)
		_torso.rotation = _torso.rotation.lerp(Vector3.ZERO, delta * 8.0)
		_head.rotation.y = sin(_anim_time * 0.6) * 0.08

	# Friendly Pakistani greeting / interact wave override on right arm
	if _interact_timer > 0.0:
		_arm_r.rotation.x = 2.45
		_arm_r.rotation.z = -0.35 + sin(_interact_timer * 24.0) * 0.22
	else:
		_arm_r.rotation.z = lerpf(_arm_r.rotation.z, 0.0, delta * 10.0)
		_arm_l.rotation.z = lerpf(_arm_l.rotation.z, 0.0, delta * 10.0)
