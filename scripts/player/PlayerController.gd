class_name PlayerController
extends CharacterBody3D
## Third-person player controller supporting Muqu & Cuto, touch virtual joystick +
## keyboard controls, smooth spring-arm camera orbit, jumping, sprinting,
## vehicle entry/exit, and terrain height grounding.

const WALK_SPEED := 5.6
const SPRINT_SPEED := 10.2
const JUMP_VEL := 8.2
const GRAVITY := 22.0

var city_manager: Node = null
var rig: CharacterRig
var camera: Camera3D

# Third-person camera orbit angles
var cam_yaw: float = 0.0
var cam_pitch: float = -0.32
var cam_distance: float = 6.2
var _cam_current_pos: Vector3 = Vector3.ZERO
var _cam_init: bool = false

# Touch / mobile inputs fed by GameHUD
var touch_move_vec: Vector2 = Vector2.ZERO
var touch_sprint: bool = false
var touch_jump_pressed: bool = false

# Vehicle state
var current_vehicle: Node = null
var _facing_yaw: float = 0.0
var _step_timer: float = 0.0
var _coyote_timer: float = 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4  # World + Vehicles

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.78
	col.shape = cap
	col.position = Vector3(0.0, 0.90, 0.0)
	add_child(col)

	rig = CharacterRig.new()
	add_child(rig)
	refresh_character_appearance()

	camera = Camera3D.new()
	camera.fov = 66.0
	camera.near = 0.2
	camera.far = 650.0
	camera.current = true
	add_child(camera)
	camera.top_level = true

	GameState.character_changed.connect(_on_character_or_outfit_changed)
	GameState.outfit_changed.connect(_on_outfit_changed)


func _on_character_or_outfit_changed(_cid: String) -> void:
	refresh_character_appearance()


func _on_outfit_changed(cid: String, _oid: String) -> void:
	if cid == GameState.current_character:
		refresh_character_appearance()


func refresh_character_appearance() -> void:
	if rig == null:
		return
	var cid := GameState.current_character
	var oid := GameState.get_equipped_outfit(cid)
	rig.build_character(cid, oid)


func teleport_to(pos: Vector3, yaw: float = 0.0) -> void:
	if current_vehicle != null:
		exit_vehicle()
	global_position = pos
	velocity = Vector3.ZERO
	_facing_yaw = yaw
	cam_yaw = yaw
	if rig:
		rig.rotation.y = yaw
	_cam_init = false


func add_camera_orbit(delta_xy: Vector2) -> void:
	var sens := 0.0055 * float(GameState.settings.get("camera_sensitivity", 1.0))
	cam_yaw -= delta_xy.x * sens
	cam_pitch = clampf(cam_pitch - delta_xy.y * sens, -1.05, 0.28)


func trigger_jump() -> void:
	touch_jump_pressed = true


func enter_vehicle(vehicle: Node) -> void:
	if current_vehicle != null or vehicle == null:
		return
	current_vehicle = vehicle
	current_vehicle.set_player_controlled(true, self)
	AudioManager.play_sfx("door")
	# Disable player capsule while seated inside vehicle
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	# Place character visibly in the vehicle's seat
	var seat_local: Vector3 = current_vehicle.get_seat_offset()
	rig.reparent(current_vehicle, false)
	rig.position = seat_local
	rig.rotation = Vector3.ZERO
	rig.visible = current_vehicle.show_seated_driver()
	cam_distance = current_vehicle.get_camera_distance()


func exit_vehicle() -> void:
	if current_vehicle == null:
		return
	var veh := current_vehicle
	var exit_pos: Vector3 = veh.get_exit_position()
	if city_manager != null and city_manager.has_method("get_terrain_height"):
		var gy: float = city_manager.get_terrain_height(exit_pos.x, exit_pos.z)
		exit_pos.y = maxf(exit_pos.y, gy + 0.15)
	veh.set_player_controlled(false, null)
	AudioManager.play_sfx("door")
	AudioManager.stop_engine()

	rig.reparent(self, false)
	rig.position = Vector3.ZERO
	rig.rotation = Vector3(0.0, _facing_yaw, 0.0)
	rig.visible = true

	global_position = exit_pos
	velocity = Vector3.ZERO
	collision_layer = 2
	collision_mask = 1 | 4
	current_vehicle = null
	cam_distance = 6.2


func is_driving() -> bool:
	return current_vehicle != null and is_instance_valid(current_vehicle)


func get_active_position() -> Vector3:
	if is_driving():
		return current_vehicle.global_position
	return global_position


func get_active_yaw() -> float:
	if is_driving():
		return current_vehicle.rotation.y
	return _facing_yaw


func _physics_process(delta: float) -> void:
	if is_driving():
		global_position = current_vehicle.global_position
		var drive_style := "bike" if current_vehicle.is_open_bike() else "car"
		rig.update_animation(delta, 0.0, false, false, drive_style)
		_update_camera(delta)
		return

	# Read combined keyboard + mobile joystick input
	var kb_x := Input.get_axis("move_left", "move_right")
	var kb_y := Input.get_axis("move_forward", "move_back")
	var move_2d := Vector2(kb_x, kb_y)
	if touch_move_vec.length() > 0.08:
		move_2d = touch_move_vec
	if move_2d.length() > 1.0:
		move_2d = move_2d.normalized()

	var is_moving := move_2d.length() > 0.1
	var wants_sprint := (Input.is_action_pressed("sprint") or touch_sprint) and is_moving and GameState.stamina > 4.0

	if wants_sprint:
		GameState.modify_stamina(-delta * 16.0)
	else:
		GameState.modify_stamina(delta * 14.0)

	# Camera-relative world movement direction
	var cam_fwd := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw)).normalized()
	var cam_right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw)).normalized()
	var move_dir := (cam_right * move_2d.x - cam_fwd * move_2d.y)
	if move_dir.length() > 0.01:
		move_dir = move_dir.normalized()

	var target_speed := SPRINT_SPEED if wants_sprint else WALK_SPEED
	var target_vel := move_dir * (target_speed * minf(1.0, move_2d.length()))
	velocity.x = lerpf(velocity.x, target_vel.x, delta * 12.0)
	velocity.z = lerpf(velocity.z, target_vel.z, delta * 12.0)

	# Ground check + deterministic terrain floor safety net
	var terrain_y := 0.0
	if city_manager != null and city_manager.has_method("get_terrain_height"):
		terrain_y = city_manager.get_terrain_height(global_position.x, global_position.z)

	var grounded := is_on_floor() or global_position.y <= terrain_y + 0.12
	if grounded:
		_coyote_timer = 0.14
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if (Input.is_action_just_pressed("jump") or touch_jump_pressed) and _coyote_timer > 0.0:
		velocity.y = JUMP_VEL
		_coyote_timer = 0.0
		AudioManager.play_sfx("step", 0.12)
	touch_jump_pressed = false

	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	move_and_slide()

	# Prevent falling below terrain or walking deep into Karachi ocean
	if city_manager != null and city_manager.has_method("get_terrain_height"):
		var gy: float = city_manager.get_terrain_height(global_position.x, global_position.z)
		if global_position.y < gy:
			global_position.y = gy
			if velocity.y < 0.0:
				velocity.y = 0.0
		if city_manager.has_method("clamp_to_city_bounds"):
			var clamped: Vector3 = city_manager.clamp_to_city_bounds(global_position)
			global_position.x = clamped.x
			global_position.z = clamped.z

	# Rotate character smoothly toward movement heading
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if horiz_speed > 0.45:
		var target_yaw := atan2(-velocity.x, -velocity.z)
		_facing_yaw = lerp_angle(_facing_yaw, target_yaw, delta * 11.0)
		rig.rotation.y = _facing_yaw
		# Footstep audio
		_step_timer -= delta
		if _step_timer <= 0.0 and grounded:
			_step_timer = 0.27 if wants_sprint else 0.40
			AudioManager.play_sfx("step", 0.12)

	rig.update_animation(delta, horiz_speed, wants_sprint, not grounded and velocity.y > 0.3, "")
	_update_camera(delta)


func _update_camera(delta: float) -> void:
	if camera == null:
		return

	var focus_pos: Vector3
	var dist := cam_distance
	if is_driving():
		focus_pos = current_vehicle.global_position + Vector3(0.0, 1.9, 0.0)
		# Gently auto-align camera behind vehicle when moving forward
		var spd: float = current_vehicle.get_forward_speed()
		if absf(spd) > 2.0:
			var veh_back_yaw: float = current_vehicle.rotation.y
			cam_yaw = lerp_angle(cam_yaw, veh_back_yaw, delta * 2.2)
	else:
		focus_pos = global_position + Vector3(0.0, 1.65, 0.0)

	# Spherical camera offset around focus point
	var horiz := cos(cam_pitch) * dist
	var offset := Vector3(
		sin(cam_yaw) * horiz,
		-sin(cam_pitch) * dist,
		cos(cam_yaw) * horiz
	)
	var desired_pos := focus_pos + offset

	# Raycast pull-in against buildings so camera never clips inside walls
	var space := get_world_3d().direct_space_state
	if space != null:
		var query := PhysicsRayQueryParameters3D.create(focus_pos, desired_pos, 1)
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			desired_pos = hit["position"] + hit["normal"] * 0.45

	# Clamp camera smoothly above terrain
	if city_manager != null and city_manager.has_method("get_terrain_height"):
		var cam_gy: float = city_manager.get_terrain_height(desired_pos.x, desired_pos.z)
		if desired_pos.y < cam_gy + 0.8:
			desired_pos.y = cam_gy + 0.8

	if not _cam_init:
		_cam_current_pos = desired_pos
		_cam_init = true
	else:
		_cam_current_pos = _cam_current_pos.lerp(desired_pos, minf(1.0, delta * 12.0))

	camera.global_position = _cam_current_pos
	camera.look_at(focus_pos, Vector3.UP)
