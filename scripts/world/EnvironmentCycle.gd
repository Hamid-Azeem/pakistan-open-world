class_name EnvironmentCycle
extends Node3D
## Dynamic 24-hour Pakistani day/night sky, sun/moon lighting, city-specific
## atmospheric identity (warm Karachi coast vs crisp Islamabad Margalla air),
## and lightweight mobile weather system (Clear, Warm Haze, Monsoon Rain, Mist).

signal night_factor_changed(night_t: float)

var city_id: String = "karachi"
var world_env: WorldEnvironment
var sky_mat: ProceduralSkyMaterial
var sun_light: DirectionalLight3D
var rain_particles: GPUParticles3D

var _last_night_emitted: float = -1.0


func _ready() -> void:
	_setup_sky_and_light()
	_setup_rain_particles()
	apply_city_atmosphere(GameState.current_city)
	update_visuals()


func _setup_sky_and_light() -> void:
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_curve = 0.22
	sky_mat.ground_curve = 0.08
	sky_mat.sun_angle_max = 28.0

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 110.0
	env.fog_depth_end = 560.0

	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.shadow_enabled = (GameState.settings.get("graphics_quality", "medium") != "low")
	sun_light.directional_shadow_max_distance = 135.0
	sun_light.shadow_bias = 0.06
	add_child(sun_light)


func _setup_rain_particles() -> void:
	rain_particles = GPUParticles3D.new()
	rain_particles.amount = 360
	rain_particles.lifetime = 0.85
	rain_particles.emitting = false
	rain_particles.visibility_aabb = AABB(Vector3(-35, -18, -35), Vector3(70, 36, 70))

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(26.0, 2.0, 26.0)
	pmat.direction = Vector3(0.12, -1.0, 0.05)
	pmat.spread = 4.0
	pmat.initial_velocity_min = 24.0
	pmat.initial_velocity_max = 30.0
	pmat.gravity = Vector3(0, -14.0, 0)
	rain_particles.process_material = pmat

	var streak := BoxMesh.new()
	streak.size = Vector3(0.035, 0.95, 0.035)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.76, 0.86, 0.96, 0.45)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak.material = smat
	rain_particles.draw_pass_1 = streak
	add_child(rain_particles)


func apply_city_atmosphere(p_city_id: String) -> void:
	city_id = p_city_id
	if sun_light:
		sun_light.shadow_enabled = (GameState.settings.get("graphics_quality", "medium") != "low")
	update_visuals()


func follow_position(pos: Vector3) -> void:
	if rain_particles:
		rain_particles.global_position = pos + Vector3(0.0, 22.0, 0.0)


func _process(delta: float) -> void:
	if bool(GameState.settings.get("day_cycle_enabled", true)):
		# 1 full game day = 16 real minutes (~0.025 hours/sec)
		GameState.time_of_day = fmod(GameState.time_of_day + delta * 0.025, 24.0)
	update_visuals()


func get_night_factor() -> float:
	var h := GameState.time_of_day
	if h >= 7.0 and h <= 17.2:
		return 0.0
	elif h > 17.2 and h < 19.6:
		return (h - 17.2) / 2.4
	elif h >= 4.8 and h < 7.0:
		return 1.0 - (h - 4.8) / 2.2
	return 1.0


func update_visuals() -> void:
	if sky_mat == null or sun_light == null:
		return

	var h := GameState.time_of_day
	var night_t := get_night_factor()
	var weather := GameState.weather_mode

	# Sun elevation angle (rises at 6:00, zenith at 12:30, sets at 18:30)
	var sun_angle := ((h - 6.0) / 12.0) * PI
	var pitch_deg := -sin(sun_angle) * 68.0
	if night_t > 0.65:
		pitch_deg = -36.0  # Soft moonlight angle
	sun_light.rotation_degrees = Vector3(clampf(pitch_deg, -82.0, -10.0), -35.0 + h * 7.5, 0.0)

	# City-specific color palette
	var day_top := Color(0.24, 0.56, 0.88) if city_id == "islamabad" else Color(0.32, 0.60, 0.86)
	var day_hor := Color(0.68, 0.85, 0.94) if city_id == "islamabad" else Color(0.86, 0.84, 0.76)
	var sunset_top := Color(0.28, 0.24, 0.48)
	var sunset_hor := Color(0.98, 0.52, 0.28)
	var night_top := Color(0.03, 0.05, 0.12)
	var night_hor := Color(0.08, 0.12, 0.20)

	# Compute sunset/sunrise golden warmth
	var golden := 0.0
	if h >= 16.8 and h <= 19.5:
		golden = 1.0 - absf(h - 18.15) / 1.35
	elif h >= 5.2 and h <= 7.5:
		golden = 1.0 - absf(h - 6.35) / 1.15
	golden = clampf(golden, 0.0, 1.0)

	var top_col := day_top.lerp(night_top, night_t).lerp(sunset_top, golden * 0.75)
	var hor_col := day_hor.lerp(night_hor, night_t).lerp(sunset_hor, golden * 0.85)

	# Weather tints
	var is_rain := (weather == "rain")
	var is_haze := (weather == "haze" or weather == "mist")
	if is_rain:
		top_col = top_col.lerp(Color(0.26, 0.30, 0.36), 0.62)
		hor_col = hor_col.lerp(Color(0.42, 0.46, 0.50), 0.68)
	elif is_haze:
		hor_col = hor_col.lerp(Color(0.84, 0.82, 0.74) if city_id == "karachi" else Color(0.76, 0.84, 0.88), 0.45)

	sky_mat.sky_top_color = top_col
	sky_mat.sky_horizon_color = hor_col
	sky_mat.ground_horizon_color = hor_col * 0.85
	sky_mat.ground_bottom_color = Color(0.18, 0.20, 0.18).lerp(Color(0.04, 0.05, 0.07), night_t)

	var light_col := Color(1.0, 0.97, 0.90).lerp(Color(1.0, 0.68, 0.42), golden * 0.8).lerp(Color(0.42, 0.54, 0.78), night_t)
	sun_light.light_color = light_col
	var base_energy := lerpf(1.32, 0.26, night_t)
	if is_rain:
		base_energy *= 0.65
	sun_light.light_energy = base_energy

	if world_env and world_env.environment:
		var env := world_env.environment
		env.ambient_light_energy = lerpf(0.75, 0.28, night_t)
		env.fog_light_color = hor_col
		env.fog_depth_begin = 60.0 if (is_rain or is_haze) else 135.0
		env.fog_depth_end = 310.0 if is_rain else (390.0 if is_haze else 620.0)

	if rain_particles:
		rain_particles.emitting = is_rain
	AudioManager.set_rain_active(is_rain)

	if absf(night_t - _last_night_emitted) > 0.03:
		_last_night_emitted = night_t
		night_factor_changed.emit(night_t)
