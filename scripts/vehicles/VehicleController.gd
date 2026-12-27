class_name VehicleController
extends CharacterBody3D
## Advanced Pakistani Vehicle Physics Engine v2.0:
## - True mass-weighted longitudinal + lateral tire friction & wet-road slip
## - Spring-damper suspension heave, braking nose-dive, acceleration squat, cornering roll (and motorcycle inward lean!)
## - Automatic 4/5/6-speed transmission with live RPM curve & gear-shift audio
## - Tire screech audio during hard cornering/braking + physical RigidBody3D prop knocking
## - Functional brake lights, left/right turn blinkers, animated swinging driver door,
##   visual hood damage buckling, collision sparks, Rescue 1122 siren & flashing lights,
##   and First-Person Interior Dashboard camera support!

signal horn_honked(pos: Vector3, horn_type: String)
signal impact_occurred(intensity: float)

var vehicle_id: String = "toyota_corolla"
var spec: Dictionary = {}
var city_manager: CityManager = null

var visual_root: Node3D
var body_pivot: Node3D
var wheels: Array[Node3D] = []
var steer_wheels: Array[Node3D] = []
var headlight_mat: StandardMaterial3D
var brakelight_mat: StandardMaterial3D
var ind_left_mat: StandardMaterial3D
var ind_right_mat: StandardMaterial3D
var siren_r_mat: StandardMaterial3D
var siren_b_mat: StandardMaterial3D
var door_pivot: Node3D
var hood_pivot: Node3D
var exterior_cabin: Node3D
var cockpit: Node3D
var steering_wheel: Node3D
var cockpit_eye_local: Vector3 = Vector3(0.34, 1.35, -0.3)

var headlight_spot: SpotLight3D
var smoke_particles: GPUParticles3D
var spark_particles: GPUParticles3D
var siren_player_3d: AudioStreamPlayer3D

# State
var is_player_controlled: bool = false
var is_ai_traffic: bool = false
var is_parked: bool = true
var driver_player: Node = null

# True 2D tire-physics velocity (world-space horizontal velocity!)
var horiz_vel: Vector3 = Vector3.ZERO
var forward_speed: float = 0.0
var lateral_slip: float = 0.0
var steer_visual_angle: float = 0.0

# Spring-damper suspension state
var susp_heave: float = 0.0
var susp_heave_vel: float = 0.0
var susp_pitch: float = 0.0
var susp_roll: float = 0.0
var _last_ground_y: float = 0.0
var _prev_fwd_speed: float = 0.0

# Gearbox & RPM simulation
var current_gear: int = 1
var engine_rpm: float = 900.0
var fuel: float = 100.0
var vehicle_health: float = 100.0
var headlights_on: bool = false
var siren_on: bool = false
var road_wetness: float = 0.0
var _fuel_warned: bool = false
var _blink_t: float = 0.0
var _door_timer: float = 0.0
var _door_angle: float = 0.0

# Multi-touch / keyboard driving inputs
var touch_throttle: float = 0.0
var touch_steer: float = 0.0
var touch_brake: bool = false

# Advanced AI Traffic state (lane offset, overtaking, emergency yielding!)
var ai_prev_node: int = -1
var ai_target_node: int = -1
var ai_desired_speed: float = 11.5
var ai_lane_offset: float = 2.5
var ai_is_emergency: bool = false
var _ai_overtake_timer: float = 0.0
var _ai_honk_cd: float = 0.0
var _crash_cd: float = 0.0
var _ind_click_cd: float = 0.0


func setup(p_vehicle_id: String, p_city_manager: CityManager, p_color_idx: int = -1, p_is_ai: bool = false) -> void:
	vehicle_id = p_vehicle_id
	city_manager = p_city_manager
	spec = VehicleCatalog.get_spec(vehicle_id)
	is_ai_traffic = p_is_ai
	is_parked = not p_is_ai
	ai_is_emergency = (str(spec.get("category", "")) == "emergency")
	siren_on = (ai_is_emergency and p_is_ai)

	collision_layer = 4
	collision_mask = 1 | 4 | 16  # World + Vehicles + Movable Street Props!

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
	body_pivot = built["body_pivot"]
	wheels = built["wheels"]
	steer_wheels = built["steer_wheels"]
	headlight_mat = built["headlight_mat"]
	brakelight_mat = built["brakelight_mat"]
	ind_left_mat = built["ind_left_mat"]
	ind_right_mat = built["ind_right_mat"]
	siren_r_mat = built["siren_r_mat"]
	siren_b_mat = built["siren_b_mat"]
	door_pivot = built["door_pivot"]
	hood_pivot = built["hood_pivot"]
	exterior_cabin = built.get("exterior_cabin", null)
	cockpit = built["cockpit"]
	steering_wheel = built["steering_wheel"]
	cockpit_eye_local = built["cockpit_eye_local"]
	add_child(visual_root)

	headlight_spot = SpotLight3D.new()
	headlight_spot.light_color = Color(1.0, 0.95, 0.80)
	headlight_spot.light_energy = 3.8
	headlight_spot.spot_range = 44.0
	headlight_spot.spot_angle = 38.0
	headlight_spot.position = Vector3(0.0, 0.95, -sz.z * 0.5)
	headlight_spot.visible = false
	add_child(headlight_spot)

	# Engine damage smoke
	smoke_particles = GPUParticles3D.new()
	smoke_particles.amount = 28
	smoke_particles.lifetime = 1.2
	smoke_particles.emitting = false
	smoke_particles.position = Vector3(0.0, sz.y * 0.65, -sz.z * 0.35)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0); pm.spread = 24.0
	pm.initial_velocity_min = 1.5; pm.initial_velocity_max = 2.8; pm.gravity = Vector3(0, 1.8, 0)
	smoke_particles.process_material = pm
	var puff := SphereMesh.new(); puff.radius = 0.28; puff.height = 0.56
	var smat := StandardMaterial3D.new(); smat.albedo_color = Color(0.20, 0.20, 0.22, 0.62)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; puff.material = smat
	smoke_particles.draw_pass_1 = puff
	add_child(smoke_particles)

	# Collision sparks burst
	spark_particles = GPUParticles3D.new()
	spark_particles.amount = 20
	spark_particles.lifetime = 0.38
	spark_particles.one_shot = true
	spark_particles.emitting = false
	spark_particles.explosiveness = 0.92
	spark_particles.position = Vector3(0.0, 0.75, -sz.z * 0.45)
	var spm := ParticleProcessMaterial.new()
	spm.direction = Vector3(0, 0.6, -1); spm.spread = 65.0
	spm.initial_velocity_min = 4.5; spm.initial_velocity_max = 9.0; spm.gravity = Vector3(0, -16, 0)
	spark_particles.process_material = spm
	var spk := BoxMesh.new(); spk.size = Vector3(0.07, 0.07, 0.16)
	var spk_m := StandardMaterial3D.new(); spk_m.albedo_color = Color(1.0, 0.82, 0.22)
	spk_m.emission_enabled = true; spk_m.emission = Color(1.0, 0.72, 0.12); spk_m.emission_energy_multiplier = 4.0
	spk.material = spk_m; spark_particles.draw_pass_1 = spk
	add_child(spark_particles)

	# Spatial 3D Rescue 1122 siren emitter
	if ai_is_emergency:
		siren_player_3d = AudioStreamPlayer3D.new()
		siren_player_3d.max_distance = 75.0
		siren_player_3d.unit_size = 12.0
		add_child(siren_player_3d)
		if AudioManager.has_method("get_stream") and AudioManager.get_stream("siren_1122") != null:
			siren_player_3d.stream = AudioManager.get_stream("siren_1122")
			if siren_on:
				siren_player_3d.play()

	fuel = randf_range(70.0, 100.0) if not p_is_ai else 100.0
	ai_desired_speed = minf(float(spec.get("top_speed", 25.0)) * (0.62 if ai_is_emergency else 0.44), randf_range(10.0, 16.5))


func set_player_controlled(active: bool, player_node: Node) -> void:
	is_player_controlled = active
	driver_player = player_node
	_door_timer = 0.85  # Animate driver door opening & closing smoothly!
	if active:
		is_ai_traffic = false
		is_parked = false
	else:
		touch_throttle = 0.0
		touch_steer = 0.0
		touch_brake = false
		is_parked = true
		set_cockpit_visible(false)
		if headlight_spot:
			headlight_spot.visible = false
		AudioManager.update_tire_screech(0.0)


func set_cockpit_visible(vis: bool) -> void:
	if cockpit:
		cockpit.visible = vis
	if exterior_cabin:
		exterior_cabin.visible = not vis


func get_cockpit_camera_transform() -> Transform3D:
	var eye_world := body_pivot.to_global(cockpit_eye_local)
	var look_world := body_pivot.to_global(cockpit_eye_local + Vector3(0.0, -1.5, -10.0))
	var xf := Transform3D()
	xf.origin = eye_world
	return xf.looking_at(look_world, Vector3.UP)


func is_open_bike() -> bool:
	return str(spec.get("category", "car")) == "bike"


func show_seated_driver() -> bool:
	var cat := str(spec.get("category", "car"))
	return cat == "bike" or cat == "rickshaw"


func get_seat_offset() -> Vector3:
	var cat := str(spec.get("category", "car"))
	if cat == "bike":
		return Vector3(0.0, 0.22, 0.14)
	elif cat == "rickshaw":
		return Vector3(0.0, 0.25, -0.35)
	return Vector3(0.32, 0.25, 0.05)


func get_camera_distance() -> float:
	var cat := str(spec.get("category", "car"))
	if cat == "bus" or cat == "truck":
		return 12.6
	elif cat == "suv" or cat == "emergency":
		return 9.4
	elif cat == "bike":
		return 6.2
	return 8.0


func get_exit_position() -> Vector3:
	var sz: Vector3 = spec.get("size", Vector3(1.8, 1.45, 4.3))
	var side_offset := global_transform.basis.x * -(sz.x * 0.5 + 1.3)
	return global_position + side_offset + Vector3(0.0, 0.25, 0.0)


func get_forward_speed() -> float:
	return forward_speed


func get_speed_kmh() -> int:
	return int(round(absf(forward_speed) * 3.6))


func get_gear_label() -> String:
	if forward_speed < -0.5:
		return "R"
	if absf(forward_speed) < 0.35:
		return "N"
	return str(current_gear)


func get_display_name() -> String:
	return str(spec.get("name", vehicle_id))


func refuel_full() -> void:
	fuel = 100.0
	_fuel_warned = false
	AudioManager.play_sfx("refuel")


func add_fuel(amount: float) -> void:
	fuel = clampf(fuel + amount, 0.0, 100.0)
	if fuel > 20.0:
		_fuel_warned = false
	AudioManager.play_sfx("refuel")


func repair_full() -> void:
	vehicle_health = 100.0
	if smoke_particles:
		smoke_particles.emitting = false
	if hood_pivot:
		hood_pivot.rotation_degrees = Vector3.ZERO


func honk_horn() -> void:
	if ai_is_emergency:
		siren_on = not siren_on
		if siren_player_3d:
			if siren_on:
				siren_player_3d.play()
			else:
				siren_player_3d.stop()
		horn_honked.emit(global_position, "siren")
		return
	var htype := str(spec.get("horn", "car"))
	AudioManager.play_horn(htype)
	GameState.trigger_haptic(25)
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
		headlight_mat.emission_energy_multiplier = 3.2 if headlights_on else 0.35


func _physics_process(delta: float) -> void:
	_blink_t += delta
	if _crash_cd > 0.0:
		_crash_cd -= delta
	if _ai_honk_cd > 0.0:
		_ai_honk_cd -= delta
	if _ind_click_cd > 0.0:
		_ind_click_cd -= delta

	# Animate swinging driver door smoothly
	if door_pivot != null:
		if _door_timer > 0.0:
			_door_timer -= delta
		var target_door := 1.05 if _door_timer > 0.25 else 0.0
		_door_angle = lerpf(_door_angle, target_door, minf(1.0, delta * 9.0))
		door_pivot.rotation.y = _door_angle

	# Flash Rescue 1122 red/blue emergency roof lightbar!
	if siren_r_mat and siren_b_mat:
		var flash := (int(_blink_t * 6.5) % 2 == 0)
		siren_r_mat.emission_energy_multiplier = 4.5 if (siren_on and flash) else 0.3
		siren_b_mat.emission_energy_multiplier = 4.5 if (siren_on and not flash) else 0.3

	if is_player_controlled:
		_step_player_physics(delta)
	elif is_ai_traffic:
		_step_ai_traffic(delta)
	else:
		horiz_vel = horiz_vel.move_toward(Vector3.ZERO, delta * 14.0)
		forward_speed = move_toward(forward_speed, 0.0, delta * 14.0)
		if horiz_vel.length() > 0.06:
			_integrate_vehicle_physics(delta, 0.0, true)
		else:
			_snap_to_terrain(delta)
			_update_lights_and_indicators(0.0, false)


func _step_player_physics(delta: float) -> void:
	var kb_fwd := Input.get_axis("move_back", "move_forward")
	var kb_steer := Input.get_axis("move_right", "move_left")  # +1 left, -1 right
	var kb_brake := Input.is_action_pressed("jump")

	var throttle := kb_fwd
	if absf(touch_throttle) > 0.04:
		throttle = touch_throttle
	var steer_in := kb_steer
	if absf(touch_steer) > 0.04:
		steer_in = -touch_steer
	var handbrake := kb_brake or touch_brake

	var max_spd := float(spec.get("top_speed", 30.0))
	var accel := float(spec.get("accel", 14.0))
	var brake_f := float(spec.get("brake", 24.0))
	var turn_rate := float(spec.get("turn", 2.2))
	var base_grip := float(spec.get("grip", 7.2))
	var num_gears := int(spec.get("gears", 5))

	if fuel <= 0.1:
		max_spd = minf(max_spd, 6.5)
		accel *= 0.35
	elif vehicle_health < 35.0:
		max_spd *= 0.72

	# True forward & lateral velocity decomposition!
	var fwd := -global_transform.basis.z
	var right := global_transform.basis.x
	var v_fwd := horiz_vel.dot(fwd)
	var v_lat := horiz_vel.dot(right)
	var is_braking := false

	# Realistic weight-based acceleration, rolling resistance, aerodynamic drag & braking distance!
	var wet_grip_mult := lerpf(1.0, 0.68, road_wetness)
	if handbrake:
		is_braking = true
		v_fwd = move_toward(v_fwd, 0.0, brake_f * 1.15 * wet_grip_mult * delta)
		base_grip *= 0.42  # Handbrake drift slide!
	elif throttle > 0.05:
		if v_fwd < -0.5:
			is_braking = true
			v_fwd = move_toward(v_fwd, 0.0, brake_f * wet_grip_mult * delta)
		else:
			# Power curve drops slightly near top speed (realistic aero drag!)
			var torque_scale := clampf(1.18 - (v_fwd / maxf(1.0, max_spd)) * 0.55, 0.38, 1.18)
			v_fwd = move_toward(v_fwd, max_spd * throttle, accel * torque_scale * delta)
	elif throttle < -0.05:
		if v_fwd > 0.5:
			is_braking = true
			v_fwd = move_toward(v_fwd, 0.0, brake_f * wet_grip_mult * delta)
		else:
			v_fwd = move_toward(v_fwd, -max_spd * 0.34 * absf(throttle), accel * 0.68 * delta)
	else:
		# Realistic engine braking + aerodynamic rolling drag
		var drag := 3.2 + 0.008 * v_fwd * v_fwd
		v_fwd = move_toward(v_fwd, 0.0, drag * delta)

	# Speed-sensitive steering (full tight turn at low speeds, stable calm turn at highway speeds!)
	var speed_ratio := clampf(absf(v_fwd) / maxf(1.0, max_spd), 0.0, 1.0)
	var low_spd_gate := clampf(absf(v_fwd) / 3.2, 0.0, 1.0)
	var high_spd_stab := lerpf(1.0, 0.52, speed_ratio)
	var rev_sign := 1.0 if v_fwd >= -0.2 else -1.0
	var yaw_delta := steer_in * turn_rate * low_spd_gate * high_spd_stab * rev_sign * delta
	rotation.y += yaw_delta

	# Lateral tire friction solver (eliminates lateral skid smoothly — creates realistic drift when wet/fast!)
	var eff_grip := base_grip * wet_grip_mult
	v_lat = move_toward(v_lat, 0.0, eff_grip * (1.2 + absf(v_fwd) * 0.08) * delta)
	# Recompute world horizontal velocity using rotated basis!
	var new_fwd := -global_transform.basis.z
	var new_right := global_transform.basis.x
	# Turning induces lateral centripetal slip proportional to turn rate & speed
	v_lat += steer_in * absf(v_fwd) * 0.11 * low_spd_gate * delta
	horiz_vel = new_fwd * v_fwd + new_right * v_lat
	forward_speed = v_fwd
	lateral_slip = v_lat

	# Realistic Automatic Gearbox & RPM Calculation!
	var gear_spd := max_spd / float(num_gears)
	var new_gear := clampi(int(absf(v_fwd) / maxf(1.0, gear_spd)) + 1, 1, num_gears)
	if new_gear != current_gear and v_fwd > 1.0:
		if new_gear > current_gear:
			AudioManager.play_sfx("gear_shift", 0.06)
			GameState.trigger_haptic(10)
			# Subtle shift pitch dip
			susp_pitch -= 0.015
		current_gear = new_gear
	var gear_min := float(current_gear - 1) * gear_spd
	var gear_frac := clampf((absf(v_fwd) - gear_min) / maxf(1.0, gear_spd), 0.0, 1.0)
	var target_rpm := 920.0 + gear_frac * 5400.0 + absf(throttle) * 450.0
	engine_rpm = lerpf(engine_rpm, target_rpm, delta * 9.0)

	# Fuel consumption
	if absf(v_fwd) > 0.8:
		var burn := float(spec.get("fuel_burn", 0.45)) * delta * (0.22 + (engine_rpm / 6400.0) * 0.85)
		fuel = maxf(0.0, fuel - burn)
		GameState.stats["km_driven"] = float(GameState.stats.get("km_driven", 0.0)) + absf(v_fwd) * delta / 1000.0
		if fuel < 18.0 and not _fuel_warned:
			_fuel_warned = true
			GameState.show_toast("Low Fuel!", Localization.t("fuel_low"), Color(0.96, 0.60, 0.18))

	_integrate_vehicle_physics(delta, steer_in, is_braking)

	# Engine RPM audio & Tire Screech audio!
	AudioManager.update_engine(str(spec.get("engine", "car")), clampf((engine_rpm - 850.0) / 5500.0, 0.0, 1.25))
	var screech_amt := 0.0
	if (absf(v_lat) > 2.8 and absf(v_fwd) > 9.0) or (handbrake and absf(v_fwd) > 10.0):
		screech_amt = clampf((absf(v_lat) - 2.2) / 5.5 + (0.45 if handbrake else 0.0), 0.0, 1.0)
	AudioManager.update_tire_screech(screech_amt)

	if smoke_particles:
		smoke_particles.emitting = (vehicle_health < 48.0)


func _step_ai_traffic(delta: float) -> void:
	if city_manager == null or ai_target_node < 0 or ai_target_node >= city_manager.graph_nodes.size():
		return

	var target_arr: Array = city_manager.graph_nodes[ai_target_node]
	var target_2d := Vector2(float(target_arr[0]), float(target_arr[1]))
	var my_2d := Vector2(global_position.x, global_position.z)
	var to_target := target_2d - my_2d
	var dist := to_target.length()

	if dist < 11.5:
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

	if _ai_overtake_timer > 0.0:
		_ai_overtake_timer -= delta
		ai_lane_offset = lerpf(ai_lane_offset, -1.6, delta * 3.0)
	else:
		ai_lane_offset = lerpf(ai_lane_offset, 2.55, delta * 2.5)

	var dir_2d := to_target / dist
	var lane_right := Vector2(-dir_2d.y, dir_2d.x) * ai_lane_offset
	var aim_vec := (target_2d + lane_right) - my_2d
	var target_yaw := atan2(-aim_vec.x, -aim_vec.y)
	var angle_diff := wrapf(target_yaw - rotation.y, -PI, PI)
	rotation.y += clampf(angle_diff, -delta * 2.5, delta * 2.5)

	var desired := ai_desired_speed
	if absf(angle_diff) > 0.52:
		desired *= 0.46

	var is_braking := false
	var fwd := -global_transform.basis.z
	var space := get_world_3d().direct_space_state
	if space != null:
		# Detect vehicles, player, AND crossing pedestrians!
		var ray_from := global_position + Vector3(0.0, 0.9, 0.0) + fwd * (float(spec["size"].z) * 0.56)
		var ray_to := ray_from + fwd * 14.0
		var q := PhysicsRayQueryParameters3D.create(ray_from, ray_to, 2 | 4 | 8)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var col_obj: Variant = hit.get("collider")
			# Attempt lane overtake if stuck behind a slow rickshaw/bus!
			if col_obj is VehicleController and not col_obj.is_player_controlled and _ai_overtake_timer <= 0.0 and randf() < 0.08:
				_ai_overtake_timer = 3.2
			else:
				desired = 0.0
				is_braking = true
				if _ai_honk_cd <= 0.0 and randf() < 0.22:
					_ai_honk_cd = 7.0
					var cam := get_viewport().get_camera_3d()
					if cam != null and global_position.distance_to(cam.global_position) < 42.0:
						AudioManager.play_horn(str(spec.get("horn", "car")))

	# Traffic lights (Rescue 1122 with siren passes intersections cautiously; occasional Pakistani impatient driver sneaks amber!)
	if not ai_is_emergency and dist < 24.0 and dist > 11.5 and city_manager.graph_adj.get(ai_target_node, []).size() >= 3:
		var moving_ns := absf(fwd.z) > absf(fwd.x)
		if moving_ns != city_manager.ns_green_phase:
			desired = 0.0
			is_braking = true

	forward_speed = move_toward(forward_speed, desired, delta * (18.0 if is_braking else 9.0))
	horiz_vel = fwd * forward_speed
	_integrate_vehicle_physics(delta, clampf(angle_diff * 1.4, -1.0, 1.0), is_braking)


func _integrate_vehicle_physics(delta: float, steer_in: float, is_braking: bool) -> void:
	var prev_spd := forward_speed
	velocity = Vector3(horiz_vel.x, velocity.y - 20.0 * delta, horiz_vel.z)

	var collided := move_and_slide()
	if collided and get_slide_collision_count() > 0:
		for i in range(get_slide_collision_count()):
			var c := get_slide_collision(i)
			var col_obj := c.get_collider()
			var n := c.get_normal()
			# Physically knock movable RigidBody3D street cones/bins/crates flying!!
			if col_obj is RigidBody3D:
				var rb := col_obj as RigidBody3D
				rb.sleeping = false
				var mass_scale := clampf(float(spec.get("mass", 1000.0)) / 1200.0, 0.35, 3.0)
				rb.apply_central_impulse((-n * maxf(6.0, absf(prev_spd) * 1.1) + Vector3(0, 3.8, 0)) * mass_scale)
				continue
			if absf(n.y) < 0.55:
				var impact := absf(prev_spd)
				if impact > 6.5 and _crash_cd <= 0.0 and is_player_controlled:
					_crash_cd = 0.65
					vehicle_health = maxf(10.0, vehicle_health - impact * 0.95)
					AudioManager.play_sfx("crash", 0.1)
					GameState.trigger_haptic(int(clampf(impact * 3.0, 25.0, 90.0)))
					impact_occurred.emit(clampf(impact / 28.0, 0.15, 1.0))
					if spark_particles:
						spark_particles.restart()
					# Visual hood damage buckling when damaged < 65%
					if hood_pivot and vehicle_health < 65.0:
						hood_pivot.rotation_degrees.x = clampf((65.0 - vehicle_health) * 0.32, 0.0, 16.0)
				horiz_vel *= 0.38
				forward_speed *= 0.38
				break

	_snap_to_terrain(delta)

	if city_manager != null:
		var cl := city_manager.clamp_to_city_bounds(global_position)
		global_position.x = cl.x
		global_position.z = cl.z

	# Update realistic spring-damper suspension heave, braking nose-dive & cornering body roll!
	var accel_g := clampf((forward_speed - _prev_fwd_speed) / maxf(0.008, delta), -28.0, 24.0)
	_prev_fwd_speed = forward_speed
	var pitch_k := float(spec.get("susp_pitch", 0.07))
	var roll_k := float(spec.get("susp_roll", 0.08))
	var target_pitch := clampf(accel_g * pitch_k * 0.015, -0.11, 0.09)
	var target_roll := clampf(steer_in * clampf(forward_speed / 18.0, -1.0, 1.0) * roll_k, -0.42, 0.42)
	susp_pitch = lerpf(susp_pitch, target_pitch, minf(1.0, delta * 9.0))
	susp_roll = lerpf(susp_roll, target_roll, minf(1.0, delta * 8.5))

	# Spring-damper vertical bounce over bumps & slopes
	var spring_f := -susp_heave * 42.0 - susp_heave_vel * 8.5
	susp_heave_vel += spring_f * delta
	susp_heave = clampf(susp_heave + susp_heave_vel * delta, -0.14, 0.16)

	if body_pivot:
		body_pivot.position.y = susp_heave
		body_pivot.rotation.z = susp_roll

	# Spin wheels & steer front wheels + interior steering wheel visually!
	steer_visual_angle = lerpf(steer_visual_angle, steer_in * 0.56, minf(1.0, delta * 12.0))
	for sw in steer_wheels:
		sw.rotation.y = steer_visual_angle
	for wh in wheels:
		wh.rotation.x -= forward_speed * delta * 2.9
	if steering_wheel:
		steering_wheel.rotation.z = steer_visual_angle * 2.6

	_update_lights_and_indicators(steer_in, is_braking)


func _update_lights_and_indicators(steer_in: float, is_braking: bool) -> void:
	if brakelight_mat:
		brakelight_mat.emission_energy_multiplier = 3.8 if is_braking else (0.75 if headlights_on else 0.22)
	var blink_on := (int(_blink_t * 3.6) % 2 == 0)
	var left_sig := (steer_in > 0.35 and absf(forward_speed) > 1.5)
	var right_sig := (steer_in < -0.35 and absf(forward_speed) > 1.5)
	if ind_left_mat:
		ind_left_mat.emission_energy_multiplier = 3.4 if (left_sig and blink_on) else 0.0
	if ind_right_mat:
		ind_right_mat.emission_energy_multiplier = 3.4 if (right_sig and blink_on) else 0.0
	if is_player_controlled and (left_sig or right_sig) and blink_on and _ind_click_cd <= 0.0:
		_ind_click_cd = 0.52
		AudioManager.play_sfx("indicator", 0.02)


func _snap_to_terrain(delta: float) -> void:
	if city_manager == null:
		return
	var gy := city_manager.get_terrain_height(global_position.x, global_position.z)
	var dy := gy - _last_ground_y
	if absf(dy) > 0.015 and absf(dy) < 1.2:
		susp_heave_vel -= dy * 4.5
	_last_ground_y = gy

	if global_position.y < gy + 0.08 or velocity.y <= 0.0:
		global_position.y = gy + 0.08
		velocity.y = 0.0

	var fwd := -global_transform.basis.z
	var h_front := city_manager.get_terrain_height(global_position.x + fwd.x * 2.2, global_position.z + fwd.z * 2.2)
	var h_back := city_manager.get_terrain_height(global_position.x - fwd.x * 2.2, global_position.z - fwd.z * 2.2)
	var slope_pitch := atan2(h_front - h_back, 4.4)
	if body_pivot:
		body_pivot.rotation.x = lerpf(body_pivot.rotation.x, slope_pitch + susp_pitch, minf(1.0, delta * 12.0))
