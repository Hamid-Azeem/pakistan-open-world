class_name NPCController
extends CharacterBody3D
## Intelligent Pakistani NPC v2.0:
## - Distinct personalities (calm, hurried, friendly, cautious) & time-of-day routines
## - Sidewalk walking with crosswalk vehicle-yield awareness & collision avoidance
## - Organic NPC-to-NPC Pakistani street conversations with gesturing
## - Dynamic reactions to player proximity, vehicle horns, nearby crashes, and stumbles!

var npc_name: String = "Bilal"
var npc_role: String = "civilian"
var personality: String = "calm"  # calm | hurried | friendly | cautious
var is_female: bool = false
var city_manager: CityManager
var rig: CharacterRig
var speech_label: Label3D

var _walk_target: Vector3 = Vector3.ZERO
var _state: String = "walk"  # walk | pause | chat_npc | wait_cross | flee | talk
var _state_timer: float = 0.0
var _bubble_timer: float = 0.0
var _ambient_cd: float = 12.0
var _chat_cd: float = 15.0
var _walk_speed: float = 2.1
var _facing_yaw: float = 0.0
var _cur_node: int = -1
var _chat_partner: NPCController = null


func setup(p_city_manager: CityManager, rng: RandomNumberGenerator, start_pos: Vector3, start_node: int) -> void:
	city_manager = p_city_manager
	_cur_node = start_node
	is_female = rng.randf() < 0.42
	var roles := ["civilian", "student", "office", "shopkeeper", "uncle"]
	npc_role = roles[rng.randi() % roles.size()]
	if is_female and npc_role == "uncle":
		npc_role = "civilian"
	var pers := ["calm", "hurried", "friendly", "cautious"]
	personality = pers[rng.randi() % pers.size()]
	npc_name = DialogueData.get_random_name(is_female)
	_walk_speed = rng.randf_range(2.6, 3.2) if personality == "hurried" else rng.randf_range(1.75, 2.35)
	_ambient_cd = rng.randf_range(6.0, 20.0)
	_chat_cd = rng.randf_range(8.0, 22.0)

	collision_layer = 8
	collision_mask = 1 | 2 | 4  # World + Player + Vehicles

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34; cap.height = 1.72
	col.shape = cap; col.position = Vector3(0, 0.88, 0)
	add_child(col)

	rig = CharacterRig.new()
	add_child(rig)
	rig.build_npc(is_female, rng, npc_role)

	speech_label = Label3D.new()
	speech_label.font_size = 28
	speech_label.pixel_size = 0.014
	speech_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	speech_label.modulate = Color(1.0, 0.98, 0.88)
	speech_label.outline_modulate = Color(0.04, 0.14, 0.10)
	speech_label.outline_size = 9
	speech_label.position = Vector3(0.0, 2.34, 0.0)
	speech_label.visible = false
	add_child(speech_label)

	global_position = start_pos
	_pick_next_walk_target()


func show_speech_bubble(text: String, duration: float = 4.4) -> void:
	if speech_label:
		speech_label.text = "%s: \"%s\"" % [npc_name, text]
		speech_label.visible = true
		_bubble_timer = duration


func start_npc_chat(partner: NPCController, line: String) -> void:
	_chat_partner = partner
	_state = "chat_npc"
	_state_timer = randf_range(4.2, 6.8)
	_chat_cd = 28.0
	var dir := partner.global_position - global_position
	_facing_yaw = atan2(-dir.x, -dir.z)
	rig.rotation.y = _facing_yaw
	rig.trigger_interact_wave()
	if line != "":
		show_speech_bubble(line, 4.8)


func react_to_horn(horn_pos: Vector3) -> void:
	var away := (global_position - horn_pos)
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3(1, 0, 0)
	_walk_target = global_position + away * 8.5
	_state = "flee"
	_state_timer = 2.4
	show_speech_bubble(Localization.pick_text(DialogueData.get_horn_reaction()), 4.5)
	rig.trigger_interact_wave()


func react_to_collision(from_pos: Vector3) -> void:
	var away := (global_position - from_pos)
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3(1, 0, 0)
	_walk_target = global_position + away * 9.0
	_state = "flee"
	_state_timer = 3.0
	rig.trigger_stumble()
	show_speech_bubble(Localization.pick_text(DialogueData.get_collision_reaction()), 4.5)


func greet_player(player_pos: Vector3) -> Dictionary:
	_state = "talk"
	_state_timer = 6.0
	var dir := player_pos - global_position
	_facing_yaw = atan2(-dir.x, -dir.z)
	rig.rotation.y = _facing_yaw
	rig.trigger_interact_wave()
	var d := DialogueData.get_greeting(GameState.current_character, city_manager.city_id)
	var line := Localization.pick_text(d)
	show_speech_bubble(line, 5.5)
	return {"name": npc_name, "role": npc_role, "personality": personality, "text": line, "raw": d}


func is_available_for_chat() -> bool:
	return _state == "walk" and _chat_cd <= 0.0


func _pick_next_walk_target() -> void:
	if city_manager == null or city_manager.graph_nodes.is_empty():
		_walk_target = global_position + Vector3(randf_range(-18, 18), 0, randf_range(-18, 18))
		return
	var adj: Array = city_manager.graph_adj.get(_cur_node, [])
	if adj.is_empty():
		_cur_node = city_manager.find_nearest_road_node(global_position)
		adj = city_manager.graph_adj.get(_cur_node, [])
	if not adj.is_empty():
		var nxt: int = int(adj[randi() % adj.size()][0])
		_cur_node = nxt
		var np: Array = city_manager.graph_nodes[nxt]
		# Keep pedestrians cleanly along sidewalk corridors (offset 6-8m from road centerline!)
		var ang := randf() * TAU
		var side_r := randf_range(5.5, 8.2)
		_walk_target = Vector3(float(np[0]) + cos(ang) * side_r, 0.0, float(np[1]) + sin(ang) * side_r)
	else:
		_walk_target = global_position + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20))


func _physics_process(delta: float) -> void:
	if _bubble_timer > 0.0:
		_bubble_timer -= delta
		if _bubble_timer <= 0.0 and speech_label:
			speech_label.visible = false
	if _chat_cd > 0.0:
		_chat_cd -= delta

	_ambient_cd -= delta
	if _ambient_cd <= 0.0 and _state == "walk":
		_ambient_cd = randf_range(15.0, 28.0)
		var cam := get_viewport().get_camera_3d()
		if cam != null and global_position.distance_to(cam.global_position) < 28.0:
			show_speech_bubble(Localization.pick_text(DialogueData.get_ambient(city_manager.city_id)), 4.4)

	if _state in ["pause", "talk", "chat_npc", "wait_cross"]:
		_state_timer -= delta
		velocity = Vector3.ZERO
		rig.update_animation(delta, 0.0, false, false, "")
		if _state_timer <= 0.0:
			_chat_partner = null
			_state = "walk"
			_pick_next_walk_target()
		return

	var to_t := _walk_target - global_position
	to_t.y = 0.0
	var dist := to_t.length()

	if _state == "flee":
		_state_timer -= delta
		if _state_timer <= 0.0 or dist < 1.5:
			_state = "walk"
			_pick_next_walk_target()
			return

	if dist < 2.3:
		# Cautious crossing check at intersections or leisurely shopfront pause!
		if personality == "cautious" and city_manager.graph_adj.get(_cur_node, []).size() >= 3:
			_state = "wait_cross"
			_state_timer = randf_range(1.6, 3.2)
		else:
			_state = "pause"
			_state_timer = randf_range(1.8, 5.2)
		return

	var dir := to_t / dist
	# Crosswalk / oncoming vehicle safety check!
	var space := get_world_3d().direct_space_state
	if space != null and _state == "walk":
		var ray_from := global_position + Vector3(0.0, 0.9, 0.0)
		var q := PhysicsRayQueryParameters3D.create(ray_from, ray_from + dir * 4.2, 4)  # Layer 4 = Vehicles
		if not space.intersect_ray(q).is_empty():
			_state = "wait_cross"
			_state_timer = 1.8
			return

	var spd := (_walk_speed * 2.2) if _state == "flee" else _walk_speed
	velocity = Vector3(dir.x * spd, 0.0, dir.z * spd)
	move_and_slide()

	if city_manager != null:
		global_position.y = city_manager.get_terrain_height(global_position.x, global_position.z)

	var prev_yaw := _facing_yaw
	_facing_yaw = lerp_angle(_facing_yaw, atan2(-dir.x, -dir.z), minf(1.0, delta * 9.0))
	var turn_rate := wrapf(_facing_yaw - prev_yaw, -PI, PI) / maxf(0.008, delta)
	rig.rotation.y = _facing_yaw
	rig.update_animation(delta, spd, _state == "flee", false, "", false, turn_rate)
