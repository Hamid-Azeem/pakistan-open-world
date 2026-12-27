class_name VehicleController
extends CharacterBody3D
## Arcade-realistic Pakistani vehicle physics supporting all 14 vehicles,
## player driving (touch buttons / virtual joystick / keyboard) + AI road-graph
## traffic driving, fuel consumption, vehicle damage, headlights, and horns.

signal horn_honked(pos: Vector3, horn_type: String)

var vehicle_id: String = "toyota_corolla"
var spec: Dictionary = {}
var city_manager: CityManager = null

var visual_root: Node3D
var wheels: Array[Node3D] = []
var headlight_mat: StandardMaterial3D
var headlight_spot: SpotLight3D
var smoke_particles: GPUParticles3D

# Driving & vehicle state
var is_player_controlled: bool = false
var is_ai_traffic: bool = false
var is_parked: bool = true
var driver_player: Node = null

var forward_speed: float = 0.0
var steer_angle: float = 0.0
var fuel: float = 100.0
var vehicle_health: float = 100.0
var headlights_on: bool = false
var _fuel_warned: bool = false

# Touch inputs fed by GameHUD
var touch_throttle: float = 0.0   # -1..+1
var touch_steer: float = 0.0      # -1..+1
var touch_brake: bool = false

# AI Traffic road-graph state
var ai_prev_node: int = -1
var ai_target_node: int = -1
var ai_desired_speed: float = 11.0
var _ai_honk_cd: float = 0.0
var _crash_cd: float = 0.0


func setup(p_vehicle_id: String, p_city_manager: CityManager, p_color_idx: int = -1, p_is_ai: bool = false) -> void:
	vehicle_id = p_vehicle_id
	city_manager = p_city_manager
	spec = VehicleCatalog.get_spec(vehicle_id)
	is_ai_traffic = p_is_ai
	is_parked = not p_is_ai

	collision_layer = 4
	collision_mask = 1 | 4  # World + other Vehicles

	var sz: Vector3 = spec.get("size", Vector3(1.8, 1.45, 4.3))
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(sz.x * 0.94, sz.y * 0.88, sz.z * 0.95)
	col.shape = box
	col.position = Vector3(0.0, sz.y * 0.46, 0.0)
	add_child(col)

	var colors: Array = spec.get("colors", [Color(0.95, 0.95, 0.94)])
	var col_choice: Color = colors[randi() % colors.size()] if p_color_idx < 0 else colors[p_color_idx % colors.size()]
	var built := VehicleMeshBuilder.build_vehicle_mesh(spec, col_choice)
	visual_root = built["visual_root"]
	wheels = built["wheels"]
	headlight_mat = built["headlight_mat"]
	add_child(visual_root)

	# Front headlight beam (only active on player vehicle at night for mobile performance!)
	headlight_spot = SpotLight3D.new()
	headlight_spot.light_color = Color(1.0, 0.95, 0.80)
	headlight_spot.light_energy = 3.2
	headlight_spot.spot_range = 38.0
	headlight_spot.spot_angle = 36.0
	headlight_spot.position = Vector3(0.0, 0.9, -sz.z * 0.5)
	headlight_spot.visible = false
	add_child(headlight_spot)

	# Low-health engine smoke emitter
	smoke_particles = GPUParticles3D.new()
	smoke_particles.amount = 24
	smoke_particles.lifetime = 1.1
	smoke_particles.emitting = false
	smoke_particles.position = Vector3(0.0, sz.y * 0.65, -sz.z * 0.35)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 22.0
	pm.initial_velocity_min = 1.4
	pm.initial_velocity_max = 2.6
	pm.gravity = Vector3(0, 1.5, 0)
	smoke_particles.process_material = pm
	var puff := SphereMesh.new()
	puff.radius = 0.28
	puff.height = 0.56
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.24, 0.24, 0.26, 0.6)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = smat
	smoke_particles.draw_pass_1 = puff
	add_child(smoke_particles)

	fuel = randf_range(68.0, 100.0) if not p_is_ai else 100.0
	ai_desired_speed = minf(float(spec.get("top_speed", 25.0)) * 0.45, randf_range(9.5, 15.5))


func set_player_controlled(active: bool, player_node: Node) -> void:
	is_player_controlled = active
	driver_player = player_node
	if active:
		is_ai_traffic = false
		is_parked = false
	else:
		touch_throttle = 0.0
		touch_steer = 0.0
		touch_brake = false
		is_parked = true
		if headlight_spot:
			headlight_spot.visible = false


func is_open_bike() -> bool:
	var cat := str(spec.get("category", "car"))
	return cat == "bike"


func show_seated_driver() -> bool:
	var cat := str(spec.get("category", "car"))
	return cat == "bike" or cat == "rickshaw"


func get_seat_offset() -> Vector3:
	var cat := str(spec.get("category", "car"))
	if cat == "bike":
		return Vector3(0.0, 0.22, 0.14)
	elif cat == "rickshaw":
		return Vector3(0.0, 0.25, -0.35)
	return Vector3(-0.32, 0.25, 0.05)


func get_camera_distance() -> float:
	var cat := str(spec.get("category", "car"))
	if cat == "bus":
		return 12.2
	elif cat == "suv":
		return 9.2
	elif cat == "bike":
		return 6.4
	return 8.0


func get_exit_position() -> Vector3:
	var sz: Vector3 = spec.get("size", Vector3(1.8, 1.45, 4.3))
	var side_offset := global_transform.basis.x * -(sz.x * 0.5 + 1.25)
	return global_position + side_offset + Vector3(0.0, 0.25, 0.0)


func get_forward_speed() -> float:
	return forward_speed


func get_speed_kmh() -> int:
	return int(round(absf(forward_speed) * 3.6))


func get_display_name() -> String:
	return str(spec.get("name", vehicle_id))


func refuel_full() -> void:
	fuel = 100.0
	_fuel_warned = false
	AudioManager.play_sfx("refuel")


func repair_full() -> void:
	vehicle_health = 100.0
	if smoke_particles:
		smoke_particles.emitting = false


func honk_horn() -> void:
	var htype := str(spec.get("horn", "car"))
	AudioManager.play_horn(htype)
	horn_honked.emit(global_position, htype)


func toggle_headlights() -> void:
	headlights_on = not headlights_on
	_apply_headlights()


func sync_night_lights(is_night: bool) -> void:
	if is_night:
		headlights_on = true
	_apply_headlights()


func _apply_headlights() -> void:
	if headlight_spot:
		headlight_spot.visible = is_player_controlled and headlights_on
	if headlight_mat:
		headlight_mat.emission_energy_multiplier = 2.6 if headlights_on else 0.4


func _physics_process(delta: float) -> void:
	if _crash_cd > 0.0:
		_crash_cd -= delta
	if _ai_honk_cd > 0.0:
		_ai_honk_cd -= delta

	if is_player_controlled:
		_step_player_driving(delta)
	elif is_ai_traffic:
		_step_ai_traffic(delta)
	else:
		# Parked deceleration
		forward_speed = move_toward(forward_speed, 0.0, delta * 14.0)
		if absf(forward_speed) > 0.05:
			_apply_motion(delta, 0.0)
		else:
			_snap_to_terrain()


func _step_player_driving(delta: float) -> void:
	var kb_fwd := Input.get_axis("move_back", "move_forward")
	var kb_steer := Input.get_axis("move_right", "move_left")  # +1 = left, -1 = right
	var kb_brake := Input.is_action_pressed("jump")

	var throttle := kb_fwd
	if absf(touch_throttle) > 0.05:
		throttle = touch_throttle
	var steer_in := kb_steer
	if absf(touch_steer) > 0.05:
		steer_in = -touch_steer  # touch_steer +1 is right, turn left is +yaw
	var handbrake := kb_brake or touch_brake

	var max_spd := float(spec.get("top_speed", 30.0))
	var accel := float(spec.get("accel", 14.0))
	var turn_rate := float(spec.get("turn", 2.2))

	# Limp speed if tank is empty!
	if fuel <= 0.1:
		max_spd = minf(max_spd, 6.5)
		accel *= 0.4
	elif vehicle_health < 35.0:
		max_spd *= 0.72

	if handbrake:
		forward_speed = move_toward(forward_speed, 0.0, delta * 28.0)
	elif throttle > 0.05:
		if forward_speed < -0.5:
			forward_speed = move_toward(forward_speed, 0.0, delta * 24.0)
		else:
			forward_speed = move_toward(forward_speed, max_spd * throttle, delta * accel)
	elif throttle < -0.05:
		if forward_speed > 0.5:
			forward_speed = move_toward(forward_speed, 0.0, delta * 26.0)
		else:
			forward_speed = move_toward(forward_speed, -max_spd * 0.35 * absf(throttle), delta * accel * 0.75)
	else:
		# Smooth engine coasting drag
		forward_speed = move_toward(forward_speed, 0.0, delta * 6.5)

	# Burn fuel proportionally to movement
	if absf(forward_speed) > 1.0:
		var burn := float(spec.get("fuel_burn", 0.45)) * delta * (0.25 + absf(forward_speed) / maxf(1.0, max_spd))
		fuel = maxf(0.0, fuel - burn)
		GameState.stats["km_driven"] = float(GameState.stats.get("km_driven", 0.0)) + absf(forward_speed) * delta / 1000.0
		if fuel < 18.0 and not _fuel_warned:
			_fuel_warned = true
			GameState.show_toast("Low Fuel!", Localization.t("fuel_low"), Color(0.96, 0.60, 0.18))

	# Speed-sensitive responsive steering
	var spd_factor := clampf(absf(forward_speed) / 4.0, 0.0, 1.0)
	var rev_sign := 1.0 if forward_speed >= -0.2 else -1.0
	var yaw_delta := steer_in * turn_rate * spd_factor * rev_sign * delta
	rotation.y += yaw_delta

	_apply_motion(delta, steer_in)

	# Update dynamic engine audio pitch
	var eng_type := str(spec.get("engine", "car"))
	AudioManager.update_engine(eng_type, absf(forward_speed) / maxf(1.0, max_spd))

	# Smoke visuals when damaged
	if smoke_particles:
		smoke_particles.emitting = (vehicle_health < 45.0)


func _step_ai_traffic(delta: float) -> void:
	if city_manager == null or ai_target_node < 0 or ai_target_node >= city_manager.graph_nodes.size():
		return

	var target_arr: Array = city_manager.graph_nodes[ai_target_node]
	var target_2d := Vector2(float(target_arr[0]), float(target_arr[1]))
	var my_2d := Vector2(global_position.x, global_position.z)

	# Offset slightly to right-hand lane
	var to_target := target_2d - my_2d
	var dist := to_target.length()
	if dist < 11.0:
		# Pick next road node (avoid immediate U-turn unless dead-end)
		var adj: Array = city_manager.graph_adj.get(ai_target_node, [])
		if not adj.is_empty():
			var candidates: Array = []
			for nb in adj:
				if int(nb[0]) != ai_prev_node:
					candidates.append(int(nb[0]))
			var nxt: int = candidates[randi() % candidates.size()] if not candidates.is_empty() else int(adj[0][0])
			ai_prev_node = ai_target_node
			ai_target_node = nxt
		return

	var dir_2d := to_target / dist
	var lane_right := Vector2(-dir_2d.y, dir_2d.x) * 2.4
	var aim_2d := target_2d + lane_right
	var aim_vec := aim_2d - my_2d
	var target_yaw := atan2(-aim_vec.x, -aim_vec.y)

	var angle_diff := wrapf(target_yaw - rotation.y, -PI, PI)
	rotation.y += clampf(angle_diff, -delta * 2.4, delta * 2.4)

	# Simple obstacle & red-light braking check
	var desired := ai_desired_speed
	if absf(angle_diff) > 0.55:
		desired *= 0.45

	# Check forward ray for player or other vehicles!
	var fwd := -global_transform.basis.z
	var space := get_world_3d().direct_space_state
	if space != null:
		var ray_from := global_position + Vector3(0.0, 0.9, 0.0) + fwd * (float(spec["size"].z) * 0.55)
		var ray_to := ray_from + fwd * 11.0
		var q := PhysicsRayQueryParameters3D.create(ray_from, ray_to, 2 | 4)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			desired = 0.0
			if _ai_honk_cd <= 0.0 and randf() < 0.25:
				_ai_honk_cd = 6.5
				if global_position.distance_to(get_viewport().get_camera_3d().global_position) < 42.0:
					AudioManager.play_horn(str(spec.get("horn", "car")))

	# Respect traffic lights at intersections!
	if dist < 24.0 and dist > 11.0 and city_manager.graph_adj.get(ai_target_node, []).size() >= 3:
		var moving_ns := absf(fwd.z) > absf(fwd.x)
		if moving_ns != city_manager.ns_green_phase:
			desired = 0.0

	forward_speed = move_toward(forward_speed, desired, delta * 9.5)
	_apply_motion(delta, clampf(angle_diff, -1.0, 1.0))


func _apply_motion(delta: float, steer_visual: float) -> void:
	var fwd := -global_transform.basis.z
	velocity = Vector3(fwd.x * forward_speed, velocity.y - 18.0 * delta, fwd.z * forward_speed)

	var prev_spd := forward_speed
	var collided := move_and_slide()
	if collided and get_slide_collision_count() > 0:
		for i in range(get_slide_collision_count()):
			var c := get_slide_collision(i)
			var n := c.get_normal()
			if absf(n.y) < 0.55:
				# Side/frontal impact against wall or another car
				var impact := absf(prev_spd)
				if impact > 6.5 and _crash_cd <= 0.0 and is_player_controlled:
					_crash_cd = 0.65
					vehicle_health = maxf(10.0, vehicle_health - impact * 0.9)
					AudioManager.play_sfx("crash", 0.1)
				forward_speed *= 0.42
				break

	_snap_to_terrain()

	if city_manager != null:
		var cl := city_manager.clamp_to_city_bounds(global_position)
		global_position.x = cl.x
		global_position.z = cl.z

	# Spin wheels & subtle lean/body roll visuals
	for wh in wheels:
		wh.rotation.x -= forward_speed * delta * 2.8
	if visual_root:
		var target_roll := steer_visual * clampf(forward_speed / 20.0, -1.0, 1.0) * (0.28 if is_open_bike() else 0.065)
		visual_root.rotation.z = lerpf(visual_root.rotation.z, target_roll, delta * 8.0)


func _snap_to_terrain() -> void:
	if city_manager == null:
		return
	var gy := city_manager.get_terrain_height(global_position.x, global_position.z)
	if global_position.y < gy + 0.10 or velocity.y <= 0.0:
		global_position.y = gy + 0.10
		velocity.y = 0.0

	# Pitch vehicle gently to match Daman-e-Koh mountain road slope!
	var fwd := -global_transform.basis.z
	var h_front := city_manager.get_terrain_height(global_position.x + fwd.x * 2.2, global_position.z + fwd.z * 2.2)
	var h_back := city_manager.get_terrain_height(global_position.x - fwd.x * 2.2, global_position.z - fwd.z * 2.2)
	var slope_pitch := atan2(h_front - h_back, 4.4)
	if visual_root:
		visual_root.rotation.x = lerpf(visual_root.rotation.x, slope_pitch, 0.25)
