class_name CharacterRig
extends Node3D
## Next-Gen Articulated 3D Humanoid Rig v2.0 for Muqu (Male), Cuto (Female),
## and Pakistani NPCs with full upper/lower limb joints (elbows & knees!),
## smooth locomotion blending, turn banking, jump/landing squash, sitting,
## door opening, driving steering animation, stumble reactions, and exact stride
## footstep sync.

const OUTFIT_CATALOG := {
	"muqu": [
		{
			"id": "street_casual", "name": "Karachi Street Casual", "price": 0,
			"top": Color(0.14, 0.25, 0.42), "accent": Color(0.92, 0.90, 0.84),
			"pants": Color(0.18, 0.22, 0.30), "shoes": Color(0.90, 0.90, 0.92),
			"kurta": false, "waistcoat": false,
		},
		{
			"id": "shalwar_kameez", "name": "Classic Shalwar Kameez", "price": 0,
			"top": Color(0.93, 0.91, 0.85), "accent": Color(0.16, 0.26, 0.20),
			"pants": Color(0.91, 0.89, 0.83), "shoes": Color(0.32, 0.20, 0.12),
			"kurta": true, "waistcoat": true,
		},
		{
			"id": "islamabad_jacket", "name": "Margalla Smart Jacket", "price": 800,
			"top": Color(0.18, 0.20, 0.22), "accent": Color(0.74, 0.48, 0.20),
			"pants": Color(0.45, 0.38, 0.30), "shoes": Color(0.24, 0.16, 0.10),
			"kurta": false, "waistcoat": false,
		},
		{
			"id": "cricket_green", "name": "Green Team Jersey", "price": 600,
			"top": Color(0.06, 0.48, 0.24), "accent": Color(0.95, 0.84, 0.26),
			"pants": Color(0.10, 0.26, 0.16), "shoes": Color(0.94, 0.95, 0.94),
			"kurta": false, "waistcoat": false,
		},
	],
	"cuto": [
		{
			"id": "modern_kurti", "name": "Modern Embroidered Kurti", "price": 0,
			"top": Color(0.10, 0.46, 0.48), "accent": Color(0.94, 0.78, 0.36),
			"dupatta": Color(0.86, 0.32, 0.36), "pants": Color(0.94, 0.92, 0.88),
			"shoes": Color(0.34, 0.20, 0.16), "kurta": true,
		},
		{
			"id": "classic_shalwar", "name": "Emerald Shalwar Kameez", "price": 0,
			"top": Color(0.09, 0.42, 0.28), "accent": Color(0.95, 0.82, 0.40),
			"dupatta": Color(0.96, 0.88, 0.62), "pants": Color(0.95, 0.93, 0.88),
			"shoes": Color(0.74, 0.56, 0.26), "kurta": true,
		},
		{
			"id": "islamabad_chic", "name": "F-7 Pastel Cardigan", "price": 850,
			"top": Color(0.68, 0.56, 0.62), "accent": Color(0.96, 0.94, 0.90),
			"dupatta": Color(0.24, 0.32, 0.44), "pants": Color(0.22, 0.24, 0.30),
			"shoes": Color(0.28, 0.20, 0.18), "kurta": true,
		},
		{
			"id": "festive_gulabo", "name": "Festive Coral & Gold", "price": 1100,
			"top": Color(0.78, 0.22, 0.34), "accent": Color(0.98, 0.84, 0.34),
			"dupatta": Color(0.96, 0.72, 0.28), "pants": Color(0.96, 0.90, 0.78),
			"shoes": Color(0.84, 0.66, 0.24), "kurta": true,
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
var _elbow_l: Node3D
var _arm_r: Node3D
var _elbow_r: Node3D
var _leg_l: Node3D
var _knee_l: Node3D
var _leg_r: Node3D
var _knee_r: Node3D
var _dupatta: Node3D

var _anim_phase: float = 0.0
var _prev_sin_sign: float = 1.0
var _blend_move: float = 0.0
var _interact_timer: float = 0.0
var _door_timer: float = 0.0
var _land_squash: float = 0.0
var _stumble_timer: float = 0.0
var _look_timer: float = 0.0
var _look_target_yaw: float = 0.0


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
	_build_rig_from_spec(spec, is_female, Color(0.75, 0.56, 0.42) if not is_female else Color(0.81, 0.63, 0.49), false)


func build_npc(female: bool, rng: RandomNumberGenerator, role: String = "civilian") -> void:
	is_female = female
	char_id = "npc"
	var skins := [Color(0.78, 0.60, 0.45), Color(0.72, 0.53, 0.39), Color(0.66, 0.47, 0.34), Color(0.82, 0.65, 0.51)]
	var skin: Color = skins[rng.randi() % skins.size()]
	var spec: Dictionary = {}
	if female:
		var tops := [Color(0.68, 0.20, 0.32), Color(0.14, 0.46, 0.42), Color(0.46, 0.24, 0.52), Color(0.80, 0.50, 0.22), Color(0.20, 0.36, 0.58)]
		var dupattas := [Color(0.95, 0.84, 0.45), Color(0.92, 0.92, 0.90), Color(0.88, 0.36, 0.44), Color(0.22, 0.62, 0.54)]
		spec = {
			"top": tops[rng.randi() % tops.size()], "accent": Color(0.94, 0.82, 0.42),
			"dupatta": dupattas[rng.randi() % dupattas.size()],
			"pants": Color(0.92, 0.90, 0.86), "shoes": Color(0.26, 0.18, 0.14), "kurta": true,
		}
	else:
		var tops := [Color(0.92, 0.90, 0.86), Color(0.22, 0.32, 0.46), Color(0.24, 0.38, 0.28), Color(0.56, 0.48, 0.38), Color(0.32, 0.26, 0.24)]
		var kurta := rng.randf() < 0.62 or role == "uncle" or role == "shopkeeper"
		spec = {
			"top": tops[rng.randi() % tops.size()], "accent": Color(0.18, 0.22, 0.26),
			"pants": Color(0.90, 0.88, 0.84) if kurta else Color(0.18, 0.20, 0.26),
			"shoes": Color(0.24, 0.16, 0.12), "kurta": kurta,
			"waistcoat": (role == "uncle" or role == "shopkeeper" or rng.randf() < 0.25),
		}
	_build_rig_from_spec(spec, female, skin, not female and (role == "uncle" or rng.randf() < 0.18))


func _make_mat(col: Color, rough: float = 0.72) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm; mi.material_override = mat; mi.position = pos; parent.add_child(mi)
	return mi


func _add_capsule(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CapsuleMesh.new()
	cm.radius = radius; cm.height = height; cm.radial_segments = 10; cm.rings = 4
	mi.mesh = cm; mi.material_override = mat; mi.position = pos; parent.add_child(mi)
	return mi


func _add_sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var sm := SphereMesh.new()
	sm.radius = radius; sm.height = radius * 2.0; sm.radial_segments = 12; sm.rings = 8
	mi.mesh = sm; mi.material_override = mat; mi.position = pos; parent.add_child(mi)
	return mi


func _build_rig_from_spec(spec: Dictionary, female: bool, skin_col: Color, has_cap: bool) -> void:
	for c in get_children():
		c.queue_free()

	var mat_skin := _make_mat(skin_col, 0.62)
	var mat_hair := _make_mat(Color(0.08, 0.06, 0.05), 0.76)
	var mat_eye := _make_mat(Color(0.06, 0.05, 0.05), 0.18)
	var mat_top := _make_mat(spec.get("top", Color(0.2, 0.3, 0.5)), 0.76)
	var mat_accent := _make_mat(spec.get("accent", Color(0.9, 0.8, 0.4)), 0.62)
	var mat_pants := _make_mat(spec.get("pants", Color(0.2, 0.2, 0.25)), 0.80)
	var mat_shoes := _make_mat(spec.get("shoes", Color(0.2, 0.15, 0.12)), 0.52)

	var h_scale := 0.94 if female else 1.0
	var shoulder_w := 0.38 if female else 0.45

	_root_pivot = Node3D.new()
	_root_pivot.scale = Vector3(h_scale, h_scale, h_scale)
	add_child(_root_pivot)

	_hips = Node3D.new()
	_hips.position = Vector3(0.0, 0.93, 0.0)
	_root_pivot.add_child(_hips)

	_add_capsule(_hips, shoulder_w * 0.38, 0.28, Vector3(0, 0.0, 0), mat_pants)

	_torso = Node3D.new()
	_torso.position = Vector3(0.0, 0.09, 0.0)
	_hips.add_child(_torso)

	# Rounded sculpted chest & shoulders (less boxy!)
	_add_box(_torso, Vector3(shoulder_w * 0.94, 0.48, 0.22), Vector3(0.0, 0.26, 0.0), mat_top)
	_add_sphere(_torso, 0.095, Vector3(-shoulder_w * 0.48, 0.44, 0.0), mat_top)
	_add_sphere(_torso, 0.095, Vector3(shoulder_w * 0.48, 0.44, 0.0), mat_top)
	_add_box(_torso, Vector3(0.07, 0.26, 0.235), Vector3(0.0, 0.36, -0.006), mat_accent)

	if bool(spec.get("kurta", false)):
		_add_box(_torso, Vector3(shoulder_w * 0.94, 0.34, 0.24), Vector3(0.0, -0.09, 0.0), mat_top)
		_add_box(_torso, Vector3(shoulder_w * 0.96, 0.05, 0.25), Vector3(0.0, -0.25, 0.0), mat_accent)

	if bool(spec.get("waistcoat", false)):
		_add_box(_torso, Vector3(shoulder_w + 0.02, 0.44, 0.245), Vector3(0.0, 0.25, 0.0), mat_accent)
		_add_box(_torso, Vector3(0.09, 0.42, 0.255), Vector3(0.0, 0.26, -0.01), mat_top)

	_dupatta = null
	if female and spec.has("dupatta"):
		var mat_dup := _make_mat(spec["dupatta"], 0.66)
		_dupatta = Node3D.new()
		_dupatta.position = Vector3(0.0, 0.48, 0.0)
		_torso.add_child(_dupatta)
		_add_box(_dupatta, Vector3(0.11, 0.46, 0.26), Vector3(-0.14, -0.20, 0.0), mat_dup)
		var sash := _add_box(_dupatta, Vector3(0.36, 0.10, 0.26), Vector3(0.0, -0.24, -0.01), mat_dup)
		sash.rotation_degrees.z = -24.0
		_add_box(_dupatta, Vector3(0.12, 0.56, 0.05), Vector3(-0.15, -0.34, 0.14), mat_dup)

	# Head with sculpted brows, eyes, nose & hair
	_head = Node3D.new()
	_head.position = Vector3(0.0, 0.55, 0.0)
	_torso.add_child(_head)
	_add_capsule(_head, 0.054, 0.13, Vector3(0, 0.03, 0), mat_skin)
	_add_sphere(_head, 0.142, Vector3(0, 0.18, 0), mat_skin)
	_add_sphere(_head, 0.017, Vector3(-0.048, 0.20, -0.128), mat_eye)
	_add_sphere(_head, 0.017, Vector3(0.048, 0.20, -0.128), mat_eye)
	_add_box(_head, Vector3(0.042, 0.014, 0.015), Vector3(-0.048, 0.226, -0.132), mat_hair)
	_add_box(_head, Vector3(0.042, 0.014, 0.015), Vector3(0.048, 0.226, -0.132), mat_hair)
	_add_box(_head, Vector3(0.024, 0.038, 0.028), Vector3(0.0, 0.172, -0.142), mat_skin)

	if female:
		_add_sphere(_head, 0.150, Vector3(0, 0.22, 0.025), mat_hair)
		_add_box(_head, Vector3(0.24, 0.34, 0.11), Vector3(0, 0.06, 0.11), mat_hair)
		if spec.has("dupatta"):
			_add_box(_head, Vector3(0.27, 0.05, 0.18), Vector3(0, 0.33, 0.05), _make_mat(spec["dupatta"], 0.66))
	else:
		_add_box(_head, Vector3(0.26, 0.10, 0.26), Vector3(0, 0.30, 0.01), mat_hair)
		_add_box(_head, Vector3(0.27, 0.11, 0.12), Vector3(0, 0.22, 0.10), mat_hair)
		if char_id == "muqu":
			_add_box(_head, Vector3(0.15, 0.042, 0.036), Vector3(0, 0.10, -0.122), _make_mat(Color(0.16, 0.12, 0.10), 0.9))
		if has_cap:
			_add_box(_head, Vector3(0.24, 0.11, 0.26), Vector3(0, 0.36, 0), _make_mat(Color(0.15, 0.15, 0.17), 0.8))

	# Articulated Two-Segment Arms (Shoulder -> Upper Arm -> Elbow -> Forearm -> Hand!)
	var arm_x := shoulder_w * 0.5 + 0.065
	_arm_l = Node3D.new(); _arm_l.position = Vector3(-arm_x, 0.45, 0.0); _torso.add_child(_arm_l)
	_add_capsule(_arm_l, 0.056, 0.30, Vector3(0, -0.14, 0), mat_top)
	_elbow_l = Node3D.new(); _elbow_l.position = Vector3(0, -0.28, 0); _arm_l.add_child(_elbow_l)
	_add_capsule(_elbow_l, 0.046, 0.26, Vector3(0, -0.12, 0), mat_skin)
	_add_sphere(_elbow_l, 0.048, Vector3(0, -0.26, 0), mat_skin)

	_arm_r = Node3D.new(); _arm_r.position = Vector3(arm_x, 0.45, 0.0); _torso.add_child(_arm_r)
	_add_capsule(_arm_r, 0.056, 0.30, Vector3(0, -0.14, 0), mat_top)
	_elbow_r = Node3D.new(); _elbow_r.position = Vector3(0, -0.28, 0); _arm_r.add_child(_elbow_r)
	_add_capsule(_elbow_r, 0.046, 0.26, Vector3(0, -0.12, 0), mat_skin)
	_add_sphere(_elbow_r, 0.048, Vector3(0, -0.26, 0), mat_skin)

	# Articulated Two-Segment Legs (Hip -> Thigh -> Knee -> Shin -> Sculpted Shoe!)
	var leg_x := 0.105 if female else 0.12
	_leg_l = Node3D.new(); _leg_l.position = Vector3(-leg_x, -0.05, 0.0); _hips.add_child(_leg_l)
	_add_capsule(_leg_l, 0.076, 0.42, Vector3(0, -0.21, 0), mat_pants)
	_knee_l = Node3D.new(); _knee_l.position = Vector3(0, -0.43, 0); _leg_l.add_child(_knee_l)
	_add_capsule(_knee_l, 0.064, 0.40, Vector3(0, -0.20, 0), mat_pants)
	_add_box(_knee_l, Vector3(0.125, 0.09, 0.24), Vector3(0, -0.41, -0.045), mat_shoes)

	_leg_r = Node3D.new(); _leg_r.position = Vector3(leg_x, -0.05, 0.0); _hips.add_child(_leg_r)
	_add_capsule(_leg_r, 0.076, 0.42, Vector3(0, -0.21, 0), mat_pants)
	_knee_r = Node3D.new(); _knee_r.position = Vector3(0, -0.43, 0); _leg_r.add_child(_knee_r)
	_add_capsule(_knee_r, 0.064, 0.40, Vector3(0, -0.20, 0), mat_pants)
	_add_box(_knee_r, Vector3(0.125, 0.09, 0.24), Vector3(0, -0.41, -0.045), mat_shoes)


func trigger_interact_wave() -> void:
	_interact_timer = 0.85


func trigger_door_open() -> void:
	_door_timer = 0.55


func trigger_land_impact(strength: float = 1.0) -> void:
	_land_squash = clampf(strength, 0.2, 1.0)


func trigger_stumble() -> void:
	_stumble_timer = 0.85


func update_animation(delta: float, speed: float, is_sprinting: bool, in_air: bool, drive_mode: String = "", is_sitting: bool = false, turn_rate: float = 0.0, steer_in: float = 0.0) -> bool:
	## Returns true on the exact stride frame a foot touches the ground (for crisp footstep sync!)
	if _hips == null:
		return false

	var footstep_hit := false
	if _interact_timer > 0.0:
		_interact_timer = maxf(0.0, _interact_timer - delta)
	if _door_timer > 0.0:
		_door_timer = maxf(0.0, _door_timer - delta)
	if _stumble_timer > 0.0:
		_stumble_timer = maxf(0.0, _stumble_timer - delta)
	if _land_squash > 0.0:
		_land_squash = maxf(0.0, _land_squash - delta * 3.8)

	# 1. Driving Seated Pose (arms steer the handlebars/wheel naturally!)
	if drive_mode != "":
		_hips.position.y = 0.56 if drive_mode == "car" else 0.68
		_torso.rotation = Vector3(-0.20 if drive_mode == "bike" else 0.05, 0.0, clampf(steer_in * 0.14, -0.2, 0.2))
		_leg_l.rotation.x = 1.38 if drive_mode == "car" else 0.88
		_leg_r.rotation.x = 1.38 if drive_mode == "car" else 0.88
		_knee_l.rotation.x = -1.25 if drive_mode == "car" else -0.95
		_knee_r.rotation.x = -1.25 if drive_mode == "car" else -0.95
		_arm_l.rotation = Vector3(0.92 + steer_in * 0.16, 0.0, 0.16)
		_arm_r.rotation = Vector3(0.92 - steer_in * 0.16, 0.0, -0.16)
		_elbow_l.rotation.x = 0.45
		_elbow_r.rotation.x = 0.45
		_head.rotation = Vector3(0.0, clampf(steer_in * 0.25, -0.35, 0.35), 0.0)
		return false

	# 2. Sitting on Chair / Park Bench Pose!
	if is_sitting:
		_anim_phase += delta * 1.8
		_hips.position.y = lerpf(_hips.position.y, 0.54, delta * 10.0)
		_torso.rotation = _torso.rotation.lerp(Vector3(0.06, 0.0, 0.0), delta * 8.0)
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 1.48, delta * 10.0)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 1.48, delta * 10.0)
		_knee_l.rotation.x = lerpf(_knee_l.rotation.x, -1.48, delta * 10.0)
		_knee_r.rotation.x = lerpf(_knee_r.rotation.x, -1.48, delta * 10.0)
		_arm_l.rotation = _arm_l.rotation.lerp(Vector3(0.45, 0, 0.08), delta * 8.0)
		_arm_r.rotation = _arm_r.rotation.lerp(Vector3(0.45, 0, -0.08), delta * 8.0)
		_elbow_l.rotation.x = lerpf(_elbow_l.rotation.x, 0.55, delta * 8.0)
		_elbow_r.rotation.x = lerpf(_elbow_r.rotation.x, 0.55, delta * 8.0)
		_head.rotation.y = sin(_anim_phase * 0.7) * 0.32
		return false

	# 3. Physics Stumble / Impact Reaction Pose
	if _stumble_timer > 0.0:
		var st := _stumble_timer / 0.85
		_hips.position.y = 0.84
		_torso.rotation = Vector3(0.32 * st, 0.0, sin(st * 12.0) * 0.22)
		_arm_l.rotation = Vector3(1.1 * st, 0, 0.65 * st)
		_arm_r.rotation = Vector3(0.9 * st, 0, -0.65 * st)
		_elbow_l.rotation.x = 0.5
		_elbow_r.rotation.x = 0.5
		return false

	# 4. Airborne Jump / Fall Pose
	if in_air:
		_hips.position.y = lerpf(_hips.position.y, 0.97, delta * 10.0)
		_torso.rotation.x = lerpf(_torso.rotation.x, -0.12, delta * 8.0)
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.68, delta * 10.0)
		_knee_l.rotation.x = lerpf(_knee_l.rotation.x, -0.78, delta * 10.0)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, -0.35, delta * 10.0)
		_knee_r.rotation.x = lerpf(_knee_r.rotation.x, -0.45, delta * 10.0)
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -0.65, delta * 10.0)
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, 0.75, delta * 10.0)
		_elbow_l.rotation.x = lerpf(_elbow_l.rotation.x, 0.75, delta * 10.0)
		_elbow_r.rotation.x = lerpf(_elbow_r.rotation.x, 0.75, delta * 10.0)
		return false

	# 5. Smooth Blended Idle <-> Walk <-> Sprint Locomotion with Knee Bend & Elbow Swing!
	var norm_spd := clampf(speed / 9.8, 0.0, 1.0)
	_blend_move = lerpf(_blend_move, norm_spd, minf(1.0, delta * 10.0))

	if _blend_move > 0.04:
		var freq := lerpf(6.6, 12.4, _blend_move)
		var leg_amp := lerpf(0.42, 0.94, _blend_move)
		_anim_phase += delta * freq
		var s := sin(_anim_phase)
		var c := cos(_anim_phase)

		# Exact stride zero-crossing triggers footstep sound right on heel strike!
		if (s >= 0.0 and _prev_sin_sign < 0.0) or (s < 0.0 and _prev_sin_sign >= 0.0):
			if speed > 0.6:
				footstep_hit = true
		_prev_sin_sign = s

		var l_hip := s * leg_amp
		var r_hip := -s * leg_amp
		# Natural knee flexion when leg swings forward/up!
		var l_knee := -maxf(0.0, c) * lerpf(0.55, 1.15, _blend_move) - _land_squash * 0.65
		var r_knee := -maxf(0.0, -c) * lerpf(0.55, 1.15, _blend_move) - _land_squash * 0.65

		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, l_hip, delta * 16.0)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, r_hip, delta * 16.0)
		_knee_l.rotation.x = lerpf(_knee_l.rotation.x, l_knee, delta * 16.0)
		_knee_r.rotation.x = lerpf(_knee_r.rotation.x, r_knee, delta * 16.0)

		var arm_amp := lerpf(0.36, 0.88, _blend_move)
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -s * arm_amp, delta * 14.0)
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, s * arm_amp, delta * 14.0)
		var elb_bend := lerpf(0.28, 1.12, _blend_move)
		_elbow_l.rotation.x = lerpf(_elbow_l.rotation.x, elb_bend + maxf(0.0, -s) * 0.35, delta * 14.0)
		_elbow_r.rotation.x = lerpf(_elbow_r.rotation.x, elb_bend + maxf(0.0, s) * 0.35, delta * 14.0)

		var bob := absf(c) * lerpf(0.028, 0.078, _blend_move)
		_hips.position.y = 0.93 + bob - _land_squash * 0.14
		# Natural forward sprint lean + smooth banking into turns!
		_torso.rotation.x = lerpf(_torso.rotation.x, lerpf(-0.04, -0.18, _blend_move), delta * 10.0)
		_torso.rotation.y = lerpf(_torso.rotation.y, s * lerpf(0.05, 0.14, _blend_move), delta * 12.0)
		_torso.rotation.z = lerpf(_torso.rotation.z, clampf(turn_rate * 0.09, -0.22, 0.22), delta * 8.0)
		_head.rotation.y = lerpf(_head.rotation.y, clampf(turn_rate * 0.15, -0.35, 0.35), delta * 8.0)
		if _dupatta:
			_dupatta.rotation.x = 0.10 + _blend_move * 0.28 + absf(s) * 0.12
	else:
		# Natural Idle Breathing + Curious Look-Around Head Motion!
		_anim_phase += delta * 2.1
		_look_timer -= delta
		if _look_timer <= 0.0:
			_look_timer = randf_range(2.4, 5.2)
			_look_target_yaw = randf_range(-0.42, 0.42)
		_hips.position.y = 0.93 + sin(_anim_phase) * 0.014 - _land_squash * 0.15
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, delta * 10.0)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, delta * 10.0)
		_knee_l.rotation.x = lerpf(_knee_l.rotation.x, -_land_squash * 0.6, delta * 10.0)
		_knee_r.rotation.x = lerpf(_knee_r.rotation.x, -_land_squash * 0.6, delta * 10.0)
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, sin(_anim_phase) * 0.04, delta * 8.0)
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -sin(_anim_phase) * 0.04, delta * 8.0)
		_elbow_l.rotation.x = lerpf(_elbow_l.rotation.x, 0.18, delta * 8.0)
		_elbow_r.rotation.x = lerpf(_elbow_r.rotation.x, 0.18, delta * 8.0)
		_torso.rotation = _torso.rotation.lerp(Vector3(sin(_anim_phase) * 0.02, 0.0, 0.0), delta * 8.0)
		_head.rotation.y = lerpf(_head.rotation.y, _look_target_yaw, delta * 2.6)

	# Door-opening reach OR Friendly Pakistani Salam wave override on right arm
	if _door_timer > 0.0:
		_arm_r.rotation.x = 1.25
		_elbow_r.rotation.x = 0.35
	elif _interact_timer > 0.0:
		_arm_r.rotation.x = 2.40
		_arm_r.rotation.z = -0.35 + sin(_interact_timer * 24.0) * 0.22
		_elbow_r.rotation.x = 0.45
	else:
		_arm_r.rotation.z = lerpf(_arm_r.rotation.z, 0.0, delta * 10.0)
		_arm_l.rotation.z = lerpf(_arm_l.rotation.z, 0.0, delta * 10.0)

	return footstep_hit
