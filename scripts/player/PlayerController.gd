class_name PlayerController
extends CharacterBody3D
## Advanced Third-Person & First-Person Player Controller v2.0:
## - Smooth physics-weighted acceleration, deceleration, slope grounding & jump/landing squash
## - Multi-mode Camera System (On-Foot: 3rd-Person / 1st-Person; Vehicle: Chase / Hood / 1st-Person Interior Cockpit!)
## - Dynamic speed FOV, impact camera shake, collision-safe spring-arm pull-in
## - Sitting on Pakistani restaurant chairs & park benches, physical RigidBody3D prop pushing,
##   and seamless Muqu <-> Cuto character switching!

signal camera_mode_changed(mode_label: String)

const WALK_SPEED := 5.6
const SPRINT_SPEED := 10.4
const JUMP_VEL := 8.4
const GRAVITY := 23.0

var city_manager: Node = null
var rig: CharacterRig
var camera: Camera3D

# Camera modes
var on_foot_cam_mode: int = 0   # 0 = Third-Person, 1 = First-Person
var vehicle_cam_mode: int = 0   # 0 = Chase Cam, 1 = Hood Cam, 2 = First-Person Interior Dashboard!
var cam_yaw: float = 0.0
var cam_pitch: float = -0.28
var cam_distance: float = 6.0
var _cam_current_pos: Vector3 = Vector3.ZERO
var _cam_init: bool = false
var _cam_shake: float = 0.0
var _bob_phase: float = 0.0

# Multi-touch / keyboard inputs fed by GameHUD
var touch_move_vec: Vector2 = Vector2.ZERO
var touch_sprint: bool = false
var touch_jump_pressed: bool = false

# Vehicle, sitting & locomotion state
var current_vehicle: VehicleController = null
var is_sitting: bool = false
var _facing_yaw: float = 0.0
var _turn_rate: float = 0.0
var _coyote_timer: float = 0.0
var _was_grounded: bool = true
var _peak_fall_vel: float = 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4 | 16  # World + Vehicles + Movable Street Props!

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
	camera.fov = 68.0
	camera.near = 0.14
	camera.far = 720.0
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
	rig.build_character(cid, GameState.get_equipped_outfit(cid))


func add_camera_shake(intensity: float) -> void:
	_cam_shake = clampf(_cam_shake + intensity, 0.0, 1.0)


func cycle_camera_mode() -> String:
	if is_driving():
		vehicle_cam_mode = (vehicle_cam_mode + 1) % 3
		current_vehicle.set_cockpit_visible(vehicle_cam_mode == 2)
		rig.visible = current_vehicle.show_seated_driver() and (vehicle_cam_mode != 2)
		AudioManager.set_interior_mode(vehicle_cam_mode == 2 and not current_vehicle.is_open_bike())
		var lbl := "3rd-Person Chase" if vehicle_cam_mode == 0 else ("Hood View" if vehicle_cam_mode == 1 else "1st-Person Interior")
		camera_mode_changed.emit(lbl)
		return lbl
	else:
		on_foot_cam_mode = (on_foot_cam_mode + 1) % 2
		rig.visible = (on_foot_cam_mode == 0)
		var lbl := "3rd-Person" if on_foot_cam_mode == 0 else "1st-Person"
		camera_mode_changed.emit(lbl)
		return lbl


func sit_at(seat_pos: Vector3, seat_yaw: float) -> void:
	if is_driving():
		return
	is_sitting = true
	global_position = seat_pos
	velocity = Vector3.ZERO
	_facing_yaw = seat_yaw
	rig.rotation.y = seat_yaw
	AudioManager.play_sfx("interact")


func stand_up() -> void:
	if not is_sitting:
		return
	is_sitting = false
	global_position += Vector3(0, 0.15, 0)


func teleport_to(pos: Vector3, yaw: float = 0.0) -> void:
	if current_vehicle != null:
		exit_vehicle()
	is_sitting = false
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
	cam_pitch = clampf(cam_pitch - delta_xy.y * sens, -1.05, 0.34)


func trigger_jump() -> void:
	if is_sitting:
		stand_up()
		return
	touch_jump_pressed = true


func enter_vehicle(vehicle: VehicleController) -> void:
	if current_vehicle != null or vehicle == null:
		return
	is_sitting = false
	current_vehicle = vehicle
	current_vehicle.set_player_controlled(true, self)
	if not current_vehicle.impact_occurred.is_connected(add_camera_shake):
		current_vehicle.impact_occurred.connect(add_camera_shake)
	AudioManager.play_sfx("door")
	GameState.trigger_haptic(22)

	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO

	var seat_local: Vector3 = current_vehicle.get_seat_offset()
	rig.reparent(current_vehicle, false)
	rig.position = seat_local
	rig.rotation = Vector3.ZERO
	current_vehicle.set_cockpit_visible(vehicle_cam_mode == 2)
	rig.visible = current_vehicle.show_seated_driver() and (vehicle_cam_mode != 2)
	AudioManager.set_interior_mode(vehicle_cam_mode == 2 and not current_vehicle.is_open_bike())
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
	AudioManager.set_interior_mode(false)

	rig.reparent(self, false)
	rig.position = Vector3.ZERO
	rig.rotation = Vector3(0.0, _facing_yaw, 0.0)
	rig.visible = (on_foot_cam_mode == 0)

	global_position = exit_pos
	velocity = Vector3.ZERO
	collision_layer = 2
	collision_mask = 1 | 4 | 16
	current_vehicle = null
	cam_distance = 6.0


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
	if _cam_shake > 0.0:
		_cam_shake = maxf(0.0, _cam_shake - delta * 2.6)

	if is_driving():
		global_position = current_vehicle.global_position
		var drive_style := "bike" if current_vehicle.is_open_bike() else "car"
		rig.update_animation(delta, 0.0, false, false, drive_style, false, 0.0, current_vehicle.steer_visual_angle)
		_update_camera(delta)
		return

	var kb_x := Input.get_axis("move_left", "move_right")
	var kb_y := Input.get_axis("move_forward", "move_back")
	var move_2d := Vector2(kb_x, kb_y)
	if touch_move_vec.length() > 0.06:
		move_2d = touch_move_vec
	if move_2d.length() > 1.0:
		move_2d = move_2d.normalized()

	var is_moving := move_2d.length() > 0.08
	if is_sitting:
		if is_moving:
			stand_up()
		else:
			rig.update_animation(delta, 0.0, false, false, "", true)
			_update_camera(delta)
			return

	var wants_sprint := (Input.is_action_pressed("sprint") or touch_sprint) and is_moving and GameState.stamina > 4.0
	if wants_sprint:
		GameState.modify_stamina(-delta * 15.0)
	else:
		GameState.modify_stamina(delta * 14.0)

	var cam_fwd := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw)).normalized()
	var cam_right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw)).normalized()
	var move_dir := (cam_right * move_2d.x - cam_fwd * move_2d.y)
	if move_dir.length() > 0.01:
		move_dir = move_dir.normalized()

	var target_speed := SPRINT_SPEED if wants_sprint else WALK_SPEED
	var target_vel := move_dir * (target_speed * minf(1.0, move_2d.length()))
	# Realistic inertia: smooth acceleration and foot-planting deceleration
	var accel_rate := 10.5 if is_moving else 14.0
	velocity.x = lerpf(velocity.x, target_vel.x, minf(1.0, delta * accel_rate))
	velocity.z = lerpf(velocity.z, target_vel.z, minf(1.0, delta * accel_rate))

	var terrain_y := 0.0
	if city_manager != null and city_manager.has_method("get_terrain_height"):
		terrain_y = city_manager.get_terrain_height(global_position.x, global_position.z)

	var grounded := is_on_floor() or global_position.y <= terrain_y + 0.14
	if grounded:
		if not _was_grounded and _peak_fall_vel < -6.5:
			rig.trigger_land_impact(clampf(absf(_peak_fall_vel) / 14.0, 0.3, 1.0))
			add_camera_shake(clampf(absf(_peak_fall_vel) / 38.0, 0.05, 0.28))
			AudioManager.play_sfx("step", 0.15)
		_peak_fall_vel = 0.0
		_coyote_timer = 0.14
	else:
		_peak_fall_vel = minf(_peak_fall_vel, velocity.y)
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_was_grounded = grounded

	if (Input.is_action_just_pressed("jump") or touch_jump_pressed) and _coyote_timer > 0.0:
		velocity.y = JUMP_VEL
		_coyote_timer = 0.0
		GameState.trigger_haptic(14)
		AudioManager.play_sfx("step", 0.12)
	touch_jump_pressed = false

	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	move_and_slide()

	# Push movable RigidBody3D street props (cones, crates, bins) naturally when bumped!
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var obj := col.get_collider()
		if obj is RigidBody3D:
			var rb := obj as RigidBody3D
			rb.sleeping = false
			rb.apply_central_impulse(-col.get_normal() * maxf(2.5, velocity.length() * 0.65) + Vector3(0, 1.0, 0))

	if city_manager != null and city_manager.has_method("get_terrain_height"):
		var gy: float = city_manager.get_terrain_height(global_position.x, global_position.z)
		if global_position.y < gy:
			global_position.y = gy
			if velocity.y < 0.0:
				velocity.y = 0.0
		if city_manager.has_method("clamp_to_city_bounds"):
			var cl: Vector3 = city_manager.clamp_to_city_bounds(global_position)
			global_position.x = cl.x
			global_position.z = cl.z

	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if horiz_speed > 0.35:
		var target_yaw := atan2(-velocity.x, -velocity.z)
		var prev_yaw := _facing_yaw
		_facing_yaw = lerp_angle(_facing_yaw, target_yaw, minf(1.0, delta * 11.0))
		_turn_rate = wrapf(_facing_yaw - prev_yaw, -PI, PI) / maxf(0.008, delta)
		rig.rotation.y = _facing_yaw
		_bob_phase += delta * (11.0 if wants_sprint else 7.2)
	else:
		_turn_rate = lerpf(_turn_rate, 0.0, delta * 10.0)

	# Sync footstep sound directly to CharacterRig's exact stride heel-strike!
	var step_hit := rig.update_animation(delta, horiz_speed, wants_sprint, not grounded and absf(velocity.y) > 0.4, "", false, _turn_rate)
	if step_hit and grounded:
		AudioManager.play_sfx("step", 0.14)

	_update_camera(delta)


func _update_camera(delta: float) -> void:
	if camera == null:
		return

	var shake_off := Vector3.ZERO
	if _cam_shake > 0.01:
		var mag := _cam_shake * 0.28
		shake_off = Vector3(randf_range(-mag, mag), randf_range(-mag, mag), randf_range(-mag, mag))

	# Vehicle First-Person Interior Dashboard Camera!
	if is_driving() and vehicle_cam_mode == 2:
		var cockpit_xf := current_vehicle.get_cockpit_camera_transform()
		camera.global_transform = cockpit_xf
		camera.global_position += shake_off * 0.45
		camera.fov = lerpf(camera.fov, 72.0 + absf(current_vehicle.get_forward_speed()) * 0.25, delta * 6.0)
		return

	# Vehicle Hood / Bumper Camera!
	if is_driving() and vehicle_cam_mode == 1:
		var sz: Vector3 = current_vehicle.spec.get("size", Vector3(1.8, 1.45, 4.3))
		var hood_pos := current_vehicle.body_pivot.to_global(Vector3(0.0, sz.y * 0.88, -sz.z * 0.22))
		var ahead := current_vehicle.body_pivot.to_global(Vector3(0.0, sz.y * 0.72, -25.0))
		camera.global_position = hood_pos + shake_off * 0.4
		camera.look_at(ahead, Vector3.UP)
		camera.fov = lerpf(camera.fov, 74.0 + absf(current_vehicle.get_forward_speed()) * 0.32, delta * 6.0)
		return

	# On-Foot First-Person Exploration Camera!
	if not is_driving() and on_foot_cam_mode == 1:
		var eye_h := 1.18 if is_sitting else 1.62
		var bob := sin(_bob_phase) * 0.045 if Vector2(velocity.x, velocity.z).length() > 0.5 else 0.0
		var eye_pos := global_position + Vector3(0.0, eye_h + bob, 0.0) + shake_off * 0.3
		var look_dir := Vector3(-sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), -cos(cam_yaw) * cos(cam_pitch)).normalized()
		camera.global_position = eye_pos
		camera.look_at(eye_pos + look_dir * 12.0, Vector3.UP)
		camera.fov = lerpf(camera.fov, 74.0, delta * 8.0)
		return

	# Smooth Dynamic Third-Person Camera (On-Foot OR Vehicle Chase)
	var focus_pos: Vector3
	var dist := cam_distance
	var target_fov := 68.0
	if is_driving():
		focus_pos = current_vehicle.global_position + Vector3(0.0, 1.85, 0.0)
		var spd := current_vehicle.get_forward_speed()
		target_fov = clampf(68.0 + absf(spd) * 0.36, 68.0, 82.0)
		dist = cam_distance + clampf(absf(spd) * 0.045, 0.0, 1.8)
		if absf(spd) > 1.8:
			cam_yaw = lerp_angle(cam_yaw, current_vehicle.rotation.y, minf(1.0, delta * 2.8))
	else:
		focus_pos = global_position + Vector3(0.0, 1.25 if is_sitting else 1.65, 0.0)
		var hspd := Vector2(velocity.x, velocity.z).length()
		target_fov = lerpf(66.0, 74.0, clampf(hspd / SPRINT_SPEED, 0.0, 1.0))

	camera.fov = lerpf(camera.fov, target_fov, minf(1.0, delta * 6.0))

	var horiz := cos(cam_pitch) * dist
	var offset := Vector3(sin(cam_yaw) * horiz, -sin(cam_pitch) * dist, cos(cam_yaw) * horiz)
	var desired_pos := focus_pos + offset

	# Smooth wall-collision spring-arm pull-in
	var space := get_world_3d().direct_space_state
	if space != null:
		var query := PhysicsRayQueryParameters3D.create(focus_pos, desired_pos, 1)
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			desired_pos = hit["position"] + hit["normal"] * 0.45

	if city_manager != null and city_manager.has_method("get_terrain_height"):
		var cam_gy: float = city_manager.get_terrain_height(desired_pos.x, desired_pos.z)
		if desired_pos.y < cam_gy + 0.85:
			desired_pos.y = cam_gy + 0.85

	if not _cam_init:
		_cam_current_pos = desired_pos
		_cam_init = true
	else:
		_cam_current_pos = _cam_current_pos.lerp(desired_pos, minf(1.0, delta * 13.0))

	camera.global_position = _cam_current_pos + shake_off
	camera.look_at(focus_pos, Vector3.UP)
