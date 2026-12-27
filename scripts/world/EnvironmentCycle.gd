class_name EnvironmentCycle
extends Node3D
## Next-Gen Dynamic Pakistani Atmosphere:
## - Physically styled 24h ProceduralSky + ACES Filmic tonemap + subtle HDR Bloom/Glow
## - Dynamic drifting 3D volumetric-style Pakistani cloud deck (tinted by sun/sunset/rain!)
## - Monsoon rain particle sheets + wet-road specular reflectivity signal
## - 5 Graphics Presets (Low / Medium / High / Ultra / Extreme) with live shadow/bloom/fog toggles.

signal night_factor_changed(night_t: float)
signal wetness_changed(wet: float)

var city_id: String = "karachi"
var world_env: WorldEnvironment
var sky_mat: ProceduralSkyMaterial
var sun_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var rain_particles: GPUParticles3D
var cloud_dome: MeshInstance3D
var cloud_mat: ShaderMaterial

var _last_night_emitted: float = -1.0
var _wetness: float = 0.0
var _last_wet_emitted: float = -1.0


func _ready() -> void:
	_setup_sky_and_lights()
	_setup_cloud_deck()
	_setup_rain_particles()
	GameState.settings_changed.connect(apply_graphics_settings)
	apply_city_atmosphere(GameState.current_city)
	apply_graphics_settings()
	update_visuals(0.0)


func _setup_sky_and_lights() -> void:
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_curve = 0.16
	sky_mat.ground_curve = 0.06
	sky_mat.sun_angle_max = 26.0
	sky_mat.sun_curve = 0.12

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.04
	env.tonemap_white = 1.12
	env.glow_enabled = true
	env.glow_intensity = 0.38
	env.glow_strength = 0.85
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 1.05
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 115.0
	env.fog_depth_end = 560.0

	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	# Primary Pakistani Sun / Moon light with crisp cascaded shadows
	sun_light = DirectionalLight3D.new()
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun_light.directional_shadow_max_distance = 180.0
	sun_light.directional_shadow_blend_splits = true
	sun_light.shadow_bias = 0.05
	sun_light.shadow_normal_bias = 1.4
	add_child(sun_light)

	# Soft hemisphere sky-bounce fill light (simulates GI bounce off warm Karachi concrete / lush Islamabad grass!)
	fill_light = DirectionalLight3D.new()
	fill_light.shadow_enabled = false
	fill_light.rotation_degrees = Vector3(55.0, 145.0, 0.0)
	fill_light.light_energy = 0.24
	add_child(fill_light)


func _setup_cloud_deck() -> void:
	# High-altitude drifting layered shader clouds over Karachi & Margalla Hills
	cloud_dome = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2800.0, 2800.0)
	cloud_dome.mesh = pm
	cloud_dome.position = Vector3(0.0, 175.0, 0.0)

	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.98, 0.95);
uniform vec3 cloud_shadow : source_color = vec3(0.62, 0.68, 0.78);
uniform float coverage : hint_range(0.0, 1.0) = 0.48;
uniform float density_alpha : hint_range(0.0, 1.0) = 0.72;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
	           mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.06;
		a *= 0.5;
	}
	return v;
}
void fragment() {
	vec2 uv = UV * 9.0 + vec2(TIME * 0.012, TIME * 0.006);
	float n = fbm(uv);
	float n2 = fbm(uv + vec2(0.18, 0.14));
	float edge_fade = clamp(1.0 - length(UV - vec2(0.5)) * 2.05, 0.0, 1.0);
	float c = smoothstep(1.0 - coverage, 1.0 - coverage + 0.34, n);
	float shade = clamp((n - n2) * 2.8 + 0.62, 0.0, 1.0);
	ALBEDO = mix(cloud_shadow, cloud_lit, shade);
	ALPHA = c * edge_fade * density_alpha;
}
"""
	cloud_mat = ShaderMaterial.new()
	cloud_mat.shader = sh
	cloud_dome.material_override = cloud_mat
	add_child(cloud_dome)


func _setup_rain_particles() -> void:
	rain_particles = GPUParticles3D.new()
	rain_particles.amount = 650
	rain_particles.lifetime = 0.85
	rain_particles.emitting = false
	rain_particles.visibility_aabb = AABB(Vector3(-42, -20, -42), Vector3(84, 42, 84))

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(32.0, 2.0, 32.0)
	pmat.direction = Vector3(0.16, -1.0, 0.08)
	pmat.spread = 3.5
	pmat.initial_velocity_min = 26.0
	pmat.initial_velocity_max = 34.0
	pmat.gravity = Vector3(0, -16.0, 0)
	rain_particles.process_material = pmat

	var streak := BoxMesh.new()
	streak.size = Vector3(0.032, 1.15, 0.032)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.80, 0.88, 0.98, 0.48)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak.material = smat
	rain_particles.draw_pass_1 = streak
	add_child(rain_particles)


func apply_graphics_settings() -> void:
	GameState.apply_viewport_graphics()
	if sun_light:
		sun_light.shadow_enabled = bool(GameState.settings.get("shadows_enabled", true))
		sun_light.directional_shadow_max_distance = GameState.get_shadow_distance()
		var q := str(GameState.settings.get("graphics_quality", "high"))
		sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q == "medium" else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	if world_env and world_env.environment:
		world_env.environment.glow_enabled = bool(GameState.settings.get("bloom_enabled", true))
		world_env.environment.fog_enabled = bool(GameState.settings.get("fog_enabled", true))
	if cloud_dome:
		cloud_dome.visible = bool(GameState.settings.get("clouds_enabled", true))


func apply_city_atmosphere(p_city_id: String) -> void:
	city_id = p_city_id
	if fill_light:
		fill_light.light_color = Color(0.96, 0.84, 0.70) if city_id == "karachi" else Color(0.76, 0.90, 0.80)
	apply_graphics_settings()
	update_visuals(0.0)


func follow_position(pos: Vector3) -> void:
	if rain_particles:
		rain_particles.global_position = pos + Vector3(0.0, 24.0, 0.0)
	if cloud_dome:
		cloud_dome.global_position = Vector3(pos.x, maxf(165.0, pos.y + 150.0), pos.z)


func _process(delta: float) -> void:
	if bool(GameState.settings.get("day_cycle_enabled", true)):
		GameState.time_of_day = fmod(GameState.time_of_day + delta * 0.022, 24.0)
	update_visuals(delta)


func get_night_factor() -> float:
	var h := GameState.time_of_day
	if h >= 6.8 and h <= 17.2:
		return 0.0
	elif h > 17.2 and h < 19.6:
		return (h - 17.2) / 2.4
	elif h >= 4.8 and h < 6.8:
		return 1.0 - (h - 4.8) / 2.0
	return 1.0


func update_visuals(delta: float) -> void:
	if sky_mat == null or sun_light == null:
		return

	var h := GameState.time_of_day
	var night_t := get_night_factor()
	var weather := GameState.weather_mode
	var is_rain := (weather == "rain")
	var is_haze := (weather == "haze" or weather == "mist")

	# Smooth wet-road accumulation during Monsoon Rain!
	var target_wet := 1.0 if is_rain else 0.0
	_wetness = move_toward(_wetness, target_wet, delta * (0.25 if is_rain else 0.08))
	if absf(_wetness - _last_wet_emitted) > 0.04:
		_last_wet_emitted = _wetness
		wetness_changed.emit(_wetness)

	var sun_angle := ((h - 6.0) / 12.0) * PI
	var pitch_deg := -sin(sun_angle) * 66.0
	if night_t > 0.65:
		pitch_deg = -38.0
	sun_light.rotation_degrees = Vector3(clampf(pitch_deg, -80.0, -11.0), -34.0 + h * 7.8, 0.0)

	var day_top := Color(0.18, 0.50, 0.86) if city_id == "islamabad" else Color(0.24, 0.54, 0.84)
	var day_hor := Color(0.68, 0.84, 0.94) if city_id == "islamabad" else Color(0.88, 0.84, 0.74)
	var sunset_top := Color(0.22, 0.20, 0.44)
	var sunset_hor := Color(0.98, 0.48, 0.24)
	var night_top := Color(0.025, 0.045, 0.11)
	var night_hor := Color(0.07, 0.11, 0.19)

	var golden := 0.0
	if h >= 16.6 and h <= 19.6:
		golden = 1.0 - absf(h - 18.1) / 1.5
	elif h >= 5.2 and h <= 7.6:
		golden = 1.0 - absf(h - 6.4) / 1.2
	golden = clampf(golden, 0.0, 1.0)

	var top_col := day_top.lerp(night_top, night_t).lerp(sunset_top, golden * 0.78)
	var hor_col := day_hor.lerp(night_hor, night_t).lerp(sunset_hor, golden * 0.88)

	if is_rain:
		top_col = top_col.lerp(Color(0.22, 0.26, 0.32), 0.65)
		hor_col = hor_col.lerp(Color(0.38, 0.42, 0.46), 0.70)
	elif is_haze:
		hor_col = hor_col.lerp(Color(0.86, 0.82, 0.72) if city_id == "karachi" else Color(0.76, 0.84, 0.88), 0.45)

	sky_mat.sky_top_color = top_col
	sky_mat.sky_horizon_color = hor_col
	sky_mat.ground_horizon_color = hor_col * 0.84
	sky_mat.ground_bottom_color = Color(0.16, 0.18, 0.16).lerp(Color(0.03, 0.04, 0.06), night_t)

	var light_col := Color(1.0, 0.96, 0.88).lerp(Color(1.0, 0.64, 0.36), golden * 0.84).lerp(Color(0.40, 0.54, 0.82), night_t)
	sun_light.light_color = light_col
	var base_energy := lerpf(1.42, 0.28, night_t)
	if is_rain:
		base_energy *= 0.62
	sun_light.light_energy = base_energy

	if fill_light:
		fill_light.light_energy = lerpf(0.26, 0.09, night_t)

	if cloud_mat:
		var clit := Color(1.0, 0.98, 0.95).lerp(Color(1.0, 0.66, 0.42), golden * 0.85).lerp(Color(0.14, 0.18, 0.28), night_t)
		var csh := Color(0.58, 0.64, 0.74).lerp(Color(0.48, 0.34, 0.42), golden * 0.7).lerp(Color(0.05, 0.07, 0.12), night_t)
		if is_rain:
			clit = clit.lerp(Color(0.36, 0.40, 0.46), 0.75)
			csh = csh.lerp(Color(0.18, 0.20, 0.25), 0.8)
		cloud_mat.set_shader_parameter("cloud_lit", clit)
		cloud_mat.set_shader_parameter("cloud_shadow", csh)
		cloud_mat.set_shader_parameter("coverage", 0.82 if is_rain else (0.58 if is_haze else 0.46))
		cloud_mat.set_shader_parameter("density_alpha", 0.88 if is_rain else 0.70)

	if world_env and world_env.environment:
		var env := world_env.environment
		env.ambient_light_energy = lerpf(0.76, 0.30, night_t)
		env.fog_light_color = hor_col
		env.fog_depth_begin = 55.0 if (is_rain or is_haze) else 145.0
		env.fog_depth_end = 280.0 if is_rain else (370.0 if is_haze else 640.0)

	if rain_particles:
		rain_particles.emitting = is_rain
	AudioManager.set_rain_active(is_rain)

	if absf(night_t - _last_night_emitted) > 0.03:
		_last_night_emitted = night_t
		night_factor_changed.emit(night_t)
