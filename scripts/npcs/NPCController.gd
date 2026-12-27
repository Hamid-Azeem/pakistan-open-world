class_name NPCController
extends CharacterBody3D
## Autonomous Pakistani NPC with daily sidewalk walking routines, shop pauses,
## dynamic vehicle/horn dodge reactions, and floating 3D speech bubbles.

var npc_name: String = "Bilal"
var npc_role: String = "civilian"
var is_female: bool = false
var city_manager: CityManager
var rig: CharacterRig
var speech_label: Label3D

var _walk_target: Vector3 = Vector3.ZERO
var _state: String = "walk"  # walk | pause | dodge | talk
var _state_timer: float = 0.0
var _bubble_timer: float = 0.0
var _ambient_cd: float = 12.0
var _walk_speed: float = 2.1
var _facing_yaw: float = 0.0
var _cur_node: int = -1


func setup(p_city_manager: CityManager, rng: RandomNumberGenerator, start_pos: Vector3, start_node: int) -> void:
	city_manager = p_city_manager
	_cur_node = start_node
	is_female = rng.randf() < 0.42
	var roles := ["civilian", "student", "office", "shopkeeper", "uncle"]
	npc_role = roles[rng.randi() % roles.size()]
	if is_female and npc_role == "uncle":
		npc_role = "civilian"
	npc_name = DialogueData.get_random_name(is_female)
	_walk_speed = rng.randf_range(1.85, 2.65)
	_ambient_cd = rng.randf_range(6.0, 22.0)

	collision_layer = 8
	collision_mask = 1  # Collide with world buildings

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.72
	col.shape = cap
	col.position = Vector3(0, 0.88, 0)
	add_child(col)

	rig = CharacterRig.new()
	add_child(rig)
	rig.build_npc(is_female, rng, npc_role)

	speech_label = Label3D.new()
	speech_label.font_size = 30
	speech_label.pixel_size = 0.015
	speech_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	speech_label.modulate = Color(1.0, 0.98, 0.88)
	speech_label.outline_modulate = Color(0.04, 0.14, 0.10)
	speech_label.outline_size = 9
	speech_label.position = Vector3(0.0, 2.32, 0.0)
	speech_label.visible = false
	add_child(speech_label)

	global_position = start_pos
	_pick_next_walk_target()


func show_speech_bubble(text: String, duration: float = 4.2) -> void:
	if speech_label:
		speech_label.text = "%s: \"%s\"" % [npc_name, text]
		speech_label.visible = true
		_bubble_timer = duration


func react_to_horn(horn_pos: Vector3) -> void:
	var away := (global_position - horn_pos)
	away.y = 0.0
	if away.length() < 0.1:
		away = Vector3(1, 0, 0)
	away = away.normalized()
	_walk_target = global_position + away * 7.5
	_state = "dodge"
	_state_timer = 2.0
	var line := Localization.pick_text(DialogueData.get_horn_reaction())
	show_speech_bubble(line, 4.5)
	rig.trigger_interact_wave()


func react_to_collision(from_pos: Vector3) -> void:
	var away := (global_position - from_pos)
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3(1, 0, 0)
	_walk_target = global_position + away * 6.0
	_state = "dodge"
	_state_timer = 2.4
	show_speech_bubble(Localization.pick_text(DialogueData.get_collision_reaction()), 4.5)


func greet_player(player_pos: Vector3) -> Dictionary:
	_state = "talk"
	_state_timer = 5.5
	var dir := player_pos - global_position
	_facing_yaw = atan2(-dir.x, -dir.z)
	rig.rotation.y = _facing_yaw
	rig.trigger_interact_wave()
	var d := DialogueData.get_greeting(GameState.current_character, city_manager.city_id)
	var line := Localization.pick_text(d)
	show_speech_bubble(line, 5.5)
	return {"name": npc_name, "role": npc_role, "text": line, "raw": d}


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
		# Walk along sidewalk offset from road center!
		var side_off := Vector2(randf_range(-6.5, 6.5), randf_range(-6.5, 6.5))
		_walk_target = Vector3(float(np[0]) + side_off.x, 0.0, float(np[1]) + side_off.y)
	else:
		_walk_target = global_position + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20))


func _physics_process(delta: float) -> void:
	if _bubble_timer > 0.0:
		_bubble_timer -= delta
		if _bubble_timer <= 0.0 and speech_label:
			speech_label.visible = false

	_ambient_cd -= delta
	if _ambient_cd <= 0.0 and _state == "walk":
		_ambient_cd = randf_range(16.0, 32.0)
		var cam := get_viewport().get_camera_3d()
		if cam != null and global_position.distance_to(cam.global_position) < 26.0:
			var line := Localization.pick_text(DialogueData.get_ambient(city_manager.city_id))
			show_speech_bubble(line, 4.4)

	if _state == "pause" or _state == "talk":
		_state_timer -= delta
		velocity = Vector3.ZERO
		rig.update_animation(delta, 0.0, false, false, "")
		if _state_timer <= 0.0:
			_state = "walk"
			_pick_next_walk_target()
		return

	var to_t := _walk_target - global_position
	to_t.y = 0.0
	var dist := to_t.length()

	if _state == "dodge":
		_state_timer -= delta
		if _state_timer <= 0.0 or dist < 1.2:
			_state = "walk"
			_pick_next_walk_target()
			return

	if dist < 2.2:
		# Daily routine pause (window shopping, checking phone, chatting!)
		_state = "pause"
		_state_timer = randf_range(2.2, 6.0)
		return

	var dir := to_t / dist
	var spd := (_walk_speed * 2.1) if _state == "dodge" else _walk_speed
	velocity = Vector3(dir.x * spd, 0.0, dir.z * spd)
	move_and_slide()

	if city_manager != null:
		global_position.y = city_manager.get_terrain_height(global_position.x, global_position.z)

	_facing_yaw = lerp_angle(_facing_yaw, atan2(-dir.x, -dir.z), delta * 8.0)
	rig.rotation.y = _facing_yaw
	rig.update_animation(delta, spd, _state == "dodge", false, "")
