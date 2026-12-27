class_name ChunkBuilder
extends RefCounted
## Next-Gen PBR ChunkBuilder v2.0:
## - True PBR Albedo + Normal + Roughness + Night Emissive maps across 6 Pakistani
##   architectural facade styles (Residential, Commercial, Bazaar, Islamabad, Colonial, Industrial)
## - Wet-road dynamic specular reflectivity during Monsoon Rain
## - Detailed Pakistani buildings with rooftop parapets, overhead water tanks, compound boundary
##   walls, awnings, and glowing shop signboards
## - Realistic multi-tier foliage (arching palm fronds, 3-lobe neem/banyan crowns, 3-tier pines, bushes)
## - Overhead power lines between utility poles, zebra crosswalks, and real RigidBody3D movable street props!

var city_id: String = "karachi"
var chunk_size: float = 250.0
var terrain_height_fn: Callable

# Shared PBR material cache
var mat_road: StandardMaterial3D
var mat_sidewalk: StandardMaterial3D
var mat_crosswalk: StandardMaterial3D
var mat_terrain: StandardMaterial3D
var mat_park: StandardMaterial3D
var mat_roof: StandardMaterial3D
var mat_parapet: StandardMaterial3D
var mat_water_tank: StandardMaterial3D
var mat_compound_wall: StandardMaterial3D
var mat_awning: StandardMaterial3D
var mat_pole: StandardMaterial3D
var mat_cable: StandardMaterial3D
var mat_lamp_glow: StandardMaterial3D
var mat_sign_atlas: StandardMaterial3D
var mat_trunk: StandardMaterial3D
var mat_leaf_palm: StandardMaterial3D
var mat_leaf_broad: StandardMaterial3D
var mat_leaf_broad_alt: StandardMaterial3D
var mat_leaf_pine: StandardMaterial3D
var mat_tl_red: StandardMaterial3D
var mat_tl_green: StandardMaterial3D
var mat_cone: StandardMaterial3D
var mat_bin: StandardMaterial3D
var mat_crate: StandardMaterial3D
var facade_mats: Array[StandardMaterial3D] = []

# MultiMesh reusable low-poly detail meshes
var _mesh_trunk: CylinderMesh
var _mesh_palm_frond: BoxMesh
var _mesh_broad_lobe: SphereMesh
var _mesh_pine_tier: CylinderMesh
var _mesh_pole: CylinderMesh
var _mesh_lamp: SphereMesh
var _mesh_tank: CylinderMesh
var _mesh_bush: SphereMesh
var _mesh_bollard: CylinderMesh


func init_materials(p_city_id: String, p_chunk_size: float, p_height_fn: Callable) -> void:
	city_id = p_city_id
	chunk_size = p_chunk_size
	terrain_height_fn = p_height_fn

	# PBR Asphalt Road with normal + roughness map (becomes glossy reflective in rain!)
	mat_road = _pbr_mat(
		"res://assets/textures/road_asphalt.png",
		"res://assets/textures/road_asphalt_normal.png",
		"res://assets/textures/road_asphalt_rough.png",
		Color(0.95, 0.95, 0.96), 0.86, 0.05
	)
	mat_road.cull_mode = BaseMaterial3D.CULL_DISABLED

	mat_sidewalk = _pbr_mat(
		"res://assets/textures/sidewalk_tiles.png",
		"res://assets/textures/sidewalk_tiles_normal.png",
		"", Color(0.92, 0.90, 0.86), 0.88, 0.0
	)
	mat_sidewalk.cull_mode = BaseMaterial3D.CULL_DISABLED

	mat_crosswalk = StandardMaterial3D.new()
	mat_crosswalk.albedo_color = Color(0.92, 0.92, 0.88)
	mat_crosswalk.roughness = 0.78
	mat_crosswalk.cull_mode = BaseMaterial3D.CULL_DISABLED

	mat_terrain = _pbr_mat(
		"res://assets/textures/ground_urban.png" if city_id == "karachi" else "res://assets/textures/grass_park.png",
		"res://assets/textures/ground_urban_normal.png" if city_id == "karachi" else "res://assets/textures/grass_park_normal.png",
		"", Color(1, 1, 1), 0.94, 0.0
	)
	mat_terrain.vertex_color_use_as_albedo = true
	mat_terrain.uv1_scale = Vector3(18.0, 18.0, 18.0)

	mat_park = _pbr_mat(
		"res://assets/textures/grass_park.png",
		"res://assets/textures/grass_park_normal.png",
		"", Color(0.94, 1.0, 0.90), 0.92, 0.0
	)
	mat_park.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_park.uv1_scale = Vector3(8.0, 8.0, 8.0)

	mat_roof = StandardMaterial3D.new()
	mat_roof.albedo_color = Color(0.52, 0.50, 0.46) if city_id == "karachi" else Color(0.64, 0.64, 0.62)
	mat_roof.roughness = 0.92

	mat_parapet = StandardMaterial3D.new()
	mat_parapet.albedo_color = Color(0.80, 0.76, 0.68) if city_id == "karachi" else Color(0.88, 0.87, 0.84)
	mat_parapet.roughness = 0.86

	mat_water_tank = StandardMaterial3D.new()
	mat_water_tank.albedo_color = Color(0.22, 0.52, 0.78)  # Iconic Pakistani rooftop water tank!
	mat_water_tank.roughness = 0.45

	mat_compound_wall = StandardMaterial3D.new()
	mat_compound_wall.albedo_color = Color(0.84, 0.80, 0.72) if city_id == "karachi" else Color(0.90, 0.89, 0.85)
	mat_compound_wall.roughness = 0.88

	mat_awning = StandardMaterial3D.new()
	mat_awning.albedo_color = Color(0.10, 0.46, 0.28) if city_id == "islamabad" else Color(0.76, 0.24, 0.20)
	mat_awning.roughness = 0.76

	mat_pole = StandardMaterial3D.new()
	mat_pole.albedo_color = Color(0.22, 0.25, 0.28)
	mat_pole.metallic = 0.55
	mat_pole.roughness = 0.48

	mat_cable = StandardMaterial3D.new()
	mat_cable.albedo_color = Color(0.08, 0.09, 0.10)
	mat_cable.roughness = 0.7

	mat_lamp_glow = StandardMaterial3D.new()
	mat_lamp_glow.albedo_color = Color(1.0, 0.93, 0.76)
	mat_lamp_glow.emission_enabled = true
	mat_lamp_glow.emission = Color(1.0, 0.84, 0.46)
	mat_lamp_glow.emission_energy_multiplier = 0.25

	mat_sign_atlas = _pbr_mat("res://assets/textures/shop_signs_atlas.png", "", "", Color(1, 1, 1), 0.45, 0.05)
	mat_sign_atlas.emission_enabled = true
	if mat_sign_atlas.albedo_texture:
		mat_sign_atlas.emission_texture = mat_sign_atlas.albedo_texture
	mat_sign_atlas.emission_energy_multiplier = 0.38

	mat_trunk = StandardMaterial3D.new()
	mat_trunk.albedo_color = Color(0.32, 0.22, 0.14)
	mat_trunk.roughness = 0.94

	mat_leaf_palm = StandardMaterial3D.new()
	mat_leaf_palm.albedo_color = Color(0.20, 0.48, 0.20)
	mat_leaf_palm.roughness = 0.78

	mat_leaf_broad = StandardMaterial3D.new()
	mat_leaf_broad.albedo_color = Color(0.16, 0.42, 0.17) if city_id == "islamabad" else Color(0.23, 0.44, 0.19)
	mat_leaf_broad.roughness = 0.84

	mat_leaf_broad_alt = StandardMaterial3D.new()
	mat_leaf_broad_alt.albedo_color = Color(0.24, 0.50, 0.20)
	mat_leaf_broad_alt.roughness = 0.82

	mat_leaf_pine = StandardMaterial3D.new()
	mat_leaf_pine.albedo_color = Color(0.11, 0.32, 0.17)
	mat_leaf_pine.roughness = 0.86

	mat_tl_red = _emit_mat(Color(1.0, 0.18, 0.12), 2.4)
	mat_tl_green = _emit_mat(Color(0.12, 0.96, 0.34), 2.4)

	mat_cone = StandardMaterial3D.new()
	mat_cone.albedo_color = Color(0.96, 0.38, 0.08)
	mat_cone.roughness = 0.48

	mat_bin = StandardMaterial3D.new()
	mat_bin.albedo_color = Color(0.16, 0.46, 0.28)
	mat_bin.metallic = 0.4
	mat_bin.roughness = 0.55

	mat_crate = StandardMaterial3D.new()
	mat_crate.albedo_color = Color(0.58, 0.40, 0.22)
	mat_crate.roughness = 0.85

	# 6 Distinct PBR Pakistani Facade Material Families!
	facade_mats.clear()
	var specs := [
		["residential", Color(1.0, 0.98, 0.94), 0.76, 0.05],
		["commercial",  Color(0.92, 0.96, 1.0), 0.40, 0.28],
		["bazaar",      Color(1.0, 0.94, 0.86), 0.78, 0.04],
		["islamabad",   Color(0.98, 0.98, 0.96), 0.72, 0.06],
		["colonial",    Color(0.98, 0.92, 0.82), 0.84, 0.02],
		["industrial",  Color(0.88, 0.90, 0.92), 0.62, 0.35],
	]
	for sp in specs:
		var nm: String = sp[0]
		var fm := _pbr_mat(
			"res://assets/textures/facade_%s.png" % nm,
			"res://assets/textures/facade_%s_normal.png" % nm,
			"res://assets/textures/facade_%s_rough.png" % nm,
			sp[1], float(sp[2]), float(sp[3])
		)
		fm.vertex_color_use_as_albedo = true
		var em_path := "res://assets/textures/facade_%s_emissive.png" % nm
		if ResourceLoader.exists(em_path):
			fm.emission_enabled = true
			fm.emission = Color(1.0, 0.90, 0.70)
			fm.emission_texture = load(em_path)
			fm.emission_energy_multiplier = 0.0
		facade_mats.append(fm)

	# Reusable MultiMesh primitive meshes
	_mesh_trunk = CylinderMesh.new()
	_mesh_trunk.top_radius = 0.18
	_mesh_trunk.bottom_radius = 0.34
	_mesh_trunk.height = 4.6
	_mesh_trunk.radial_segments = 7

	_mesh_palm_frond = BoxMesh.new()
	_mesh_palm_frond.size = Vector3(0.65, 0.12, 3.2)

	_mesh_broad_lobe = SphereMesh.new()
	_mesh_broad_lobe.radius = 2.15
	_mesh_broad_lobe.height = 2.75
	_mesh_broad_lobe.radial_segments = 9
	_mesh_broad_lobe.rings = 5

	_mesh_pine_tier = CylinderMesh.new()
	_mesh_pine_tier.top_radius = 0.12
	_mesh_pine_tier.bottom_radius = 2.2
	_mesh_pine_tier.height = 2.9
	_mesh_pine_tier.radial_segments = 8

	_mesh_pole = CylinderMesh.new()
	_mesh_pole.top_radius = 0.08
	_mesh_pole.bottom_radius = 0.14
	_mesh_pole.height = 7.4
	_mesh_pole.radial_segments = 6

	_mesh_lamp = SphereMesh.new()
	_mesh_lamp.radius = 0.32
	_mesh_lamp.height = 0.42
	_mesh_lamp.radial_segments = 6
	_mesh_lamp.rings = 4

	_mesh_tank = CylinderMesh.new()
	_mesh_tank.top_radius = 0.72
	_mesh_tank.bottom_radius = 0.76
	_mesh_tank.height = 1.55
	_mesh_tank.radial_segments = 8

	_mesh_bush = SphereMesh.new()
	_mesh_bush.radius = 1.05
	_mesh_bush.height = 1.25
	_mesh_bush.radial_segments = 7
	_mesh_bush.rings = 4

	_mesh_bollard = CylinderMesh.new()
	_mesh_bollard.top_radius = 0.12
	_mesh_bollard.bottom_radius = 0.15
	_mesh_bollard.height = 0.95
	_mesh_bollard.radial_segments = 6


func _pbr_mat(alb: String, norm: String, rough_p: String, tint: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = metal
	if alb != "" and ResourceLoader.exists(alb):
		m.albedo_texture = load(alb)
	if norm != "" and ResourceLoader.exists(norm):
		m.normal_enabled = true
		m.normal_texture = load(norm)
		m.normal_scale = 1.15
	if rough_p != "" and ResourceLoader.exists(rough_p):
		m.roughness_texture = load(rough_p)
	return m


func _emit_mat(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m


func set_night_factor(night_t: float) -> void:
	for fm in facade_mats:
		fm.emission_energy_multiplier = night_t * 1.65
	if mat_lamp_glow:
		mat_lamp_glow.emission_energy_multiplier = 0.15 + night_t * 4.0
	if mat_sign_atlas:
		mat_sign_atlas.emission_energy_multiplier = 0.28 + night_t * 1.6


func set_wetness(wet: float) -> void:
	## Makes asphalt & sidewalks visibly glossy & darker when Monsoon Rain falls!
	if mat_road:
		mat_road.roughness = lerpf(0.86, 0.18, wet)
		mat_road.metallic = lerpf(0.05, 0.34, wet)
		mat_road.albedo_color = Color(0.95, 0.95, 0.96).lerp(Color(0.62, 0.65, 0.70), wet)
	if mat_sidewalk:
		mat_sidewalk.roughness = lerpf(0.88, 0.28, wet)


func update_traffic_light_phase(ns_green: bool) -> void:
	if mat_tl_red and mat_tl_green:
		mat_tl_green.emission_energy_multiplier = 3.2 if ns_green else 0.12
		mat_tl_red.emission_energy_multiplier = 0.12 if ns_green else 3.2


func build_chunk(data: Dictionary) -> Node3D:
	var cx: int = int(data.get("cx", 0))
	var cz: int = int(data.get("cz", 0))
	var root := Node3D.new()
	root.name = "Chunk_%d_%d" % [cx, cz]

	root.add_child(_build_terrain_mesh(cx, cz))

	var roads: Array = data.get("r", [])
	if not roads.is_empty():
		root.add_child(_build_roads_mesh(roads))

	var parks: Array = data.get("pk", [])
	if not parks.is_empty():
		root.add_child(_build_parks_mesh(parks))

	var buildings: Array = data.get("b", [])
	if not buildings.is_empty():
		root.add_child(_build_buildings_group(buildings))

	var trees: Array = data.get("t", [])
	if not trees.is_empty():
		root.add_child(_build_detailed_trees(trees))

	var slights: Array = data.get("sl", [])
	if not slights.is_empty():
		root.add_child(_build_streetlights_and_cables(slights))

	var tlights: Array = data.get("tl", [])
	if not tlights.is_empty():
		root.add_child(_build_traffic_lights_and_crosswalks(tlights))

	# Movable RigidBody3D street props (cones, bins, crates) & roadside bollards!
	if bool(GameState.settings.get("detail_props", true)) and not roads.is_empty():
		root.add_child(_build_street_props(cx, cz, roads))

	return root


func _h(x: float, z: float) -> float:
	if terrain_height_fn.is_valid():
		return float(terrain_height_fn.call(x, z))
	return 0.0


func _build_terrain_mesh(cx: int, cz: int) -> MeshInstance3D:
	var steps := 8
	var step_size := chunk_size / float(steps)
	var x0 := float(cx) * chunk_size
	var z0 := float(cz) * chunk_size

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for ix in range(steps):
		for iz in range(steps):
			var px0 := x0 + ix * step_size
			var pz0 := z0 + iz * step_size
			var px1 := px0 + step_size
			var pz1 := pz0 + step_size

			var v00 := Vector3(px0, _h(px0, pz0), pz0)
			var v10 := Vector3(px1, _h(px1, pz0), pz0)
			var v01 := Vector3(px0, _h(px0, pz1), pz1)
			var v11 := Vector3(px1, _h(px1, pz1), pz1)

			var c00 := _terrain_vertex_color(px0, v00.y, pz0)
			var c10 := _terrain_vertex_color(px1, v10.y, pz0)
			var c01 := _terrain_vertex_color(px0, v01.y, pz1)
			var c11 := _terrain_vertex_color(px1, v11.y, pz1)

			var u0 := float(ix) / float(steps)
			var u1 := float(ix + 1) / float(steps)
			var w0 := float(iz) / float(steps)
			var w1 := float(iz + 1) / float(steps)

			st.set_normal(Vector3.UP)
			st.set_color(c00); st.set_uv(Vector2(u0, w0)); st.add_vertex(v00)
			st.set_color(c10); st.set_uv(Vector2(u1, w0)); st.add_vertex(v10)
			st.set_color(c11); st.set_uv(Vector2(u1, w1)); st.add_vertex(v11)

			st.set_color(c00); st.set_uv(Vector2(u0, w0)); st.add_vertex(v00)
			st.set_color(c11); st.set_uv(Vector2(u1, w1)); st.add_vertex(v11)
			st.set_color(c01); st.set_uv(Vector2(u0, w1)); st.add_vertex(v01)

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat_terrain
	return mi


func _terrain_vertex_color(x: float, y: float, z: float) -> Color:
	if city_id == "karachi":
		var coast_z := 1760.0 - 0.35 * x
		if z > coast_z - 170.0:
			return Color(0.92, 0.84, 0.64)
		return Color(0.76, 0.72, 0.66)
	else:
		if y > 18.0:
			return Color(0.32, 0.56, 0.28)
		return Color(0.58, 0.74, 0.50)


func _build_roads_mesh(roads: Array) -> Node3D:
	var holder := Node3D.new()
	var st_road := SurfaceTool.new()
	st_road.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_sw := SurfaceTool.new()
	st_sw.begin(Mesh.PRIMITIVE_TRIANGLES)

	for seg in roads:
		var x1: float = float(seg[0])
		var z1: float = float(seg[1])
		var x2: float = float(seg[2])
		var z2: float = float(seg[3])
		var width: float = float(seg[4])
		var rclass: int = int(seg[5])

		var dx := x2 - x1
		var dz := z2 - z1
		var seg_len := sqrt(dx * dx + dz * dz)
		if seg_len < 1.0:
			continue

		var ux := dx / seg_len
		var uz := dz / seg_len
		var nx := -uz
		var nz := ux

		var ext := width * 0.42
		var ax := x1 - ux * ext
		var az := z1 - uz * ext
		var bx := x2 + ux * ext
		var bz := z2 + uz * ext

		var hw := width * 0.5
		var sw_hw := hw + 2.5
		var y_off := 0.14 + float(4 - mini(rclass, 4)) * 0.025
		var sw_y := y_off - 0.04

		var sub_steps := maxi(1, int(seg_len / 32.0))
		for s in range(sub_steps):
			var t0 := float(s) / float(sub_steps)
			var t1 := float(s + 1) / float(sub_steps)
			var sx0 := lerpf(ax, bx, t0)
			var sz0 := lerpf(az, bz, t0)
			var sx1 := lerpf(ax, bx, t1)
			var sz1 := lerpf(az, bz, t1)

			var v0_y := _h(sx0, sz0) + y_off
			var v1_y := _h(sx1, sz1) + y_off

			var p0l := Vector3(sx0 - nx * hw, v0_y, sz0 - nz * hw)
			var p0r := Vector3(sx0 + nx * hw, v0_y, sz0 + nz * hw)
			var p1l := Vector3(sx1 - nx * hw, v1_y, sz1 - nz * hw)
			var p1r := Vector3(sx1 + nx * hw, v1_y, sz1 + nz * hw)

			var v_tile := (seg_len + ext * 2.0) / 14.0
			var uv0 := t0 * v_tile
			var uv1 := t1 * v_tile

			st_road.set_normal(Vector3.UP)
			st_road.set_uv(Vector2(0, uv0)); st_road.add_vertex(p0l)
			st_road.set_uv(Vector2(1, uv1)); st_road.add_vertex(p1r)
			st_road.set_uv(Vector2(1, uv0)); st_road.add_vertex(p0r)

			st_road.set_uv(Vector2(0, uv0)); st_road.add_vertex(p0l)
			st_road.set_uv(Vector2(0, uv1)); st_road.add_vertex(p1l)
			st_road.set_uv(Vector2(1, uv1)); st_road.add_vertex(p1r)

			var s0l := Vector3(sx0 - nx * sw_hw, _h(sx0, sz0) + sw_y, sz0 - nz * sw_hw)
			var s0r := Vector3(sx0 + nx * sw_hw, _h(sx0, sz0) + sw_y, sz0 + nz * sw_hw)
			var s1l := Vector3(sx1 - nx * sw_hw, _h(sx1, sz1) + sw_y, sz1 - nz * sw_hw)
			var s1r := Vector3(sx1 + nx * sw_hw, _h(sx1, sz1) + sw_y, sz1 + nz * sw_hw)

			st_sw.set_normal(Vector3.UP)
			st_sw.set_uv(Vector2(0, uv0)); st_sw.add_vertex(s0l)
			st_sw.set_uv(Vector2(3, uv1)); st_sw.add_vertex(s1r)
			st_sw.set_uv(Vector2(3, uv0)); st_sw.add_vertex(s0r)

			st_sw.set_uv(Vector2(0, uv0)); st_sw.add_vertex(s0l)
			st_sw.set_uv(Vector2(0, uv1)); st_sw.add_vertex(s1l)
			st_sw.set_uv(Vector2(3, uv1)); st_sw.add_vertex(s1r)

	var mi_road := MeshInstance3D.new()
	mi_road.mesh = st_road.commit()
	mi_road.material_override = mat_road
	holder.add_child(mi_road)

	var mi_sw := MeshInstance3D.new()
	mi_sw.mesh = st_sw.commit()
	mi_sw.material_override = mat_sidewalk
	holder.add_child(mi_sw)

	return holder


func _build_parks_mesh(parks: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pk in parks:
		var px: float = float(pk[0])
		var pz: float = float(pk[1])
		var rx: float = float(pk[2])
		var rz: float = float(pk[3])
		var y := _h(px, pz) + 0.06
		var v0 := Vector3(px - rx, y, pz - rz)
		var v1 := Vector3(px + rx, y, pz - rz)
		var v2 := Vector3(px + rx, y, pz + rz)
		var v3 := Vector3(px - rx, y, pz + rz)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0, 0)); st.add_vertex(v0)
		st.set_uv(Vector2(1, 1)); st.add_vertex(v2)
		st.set_uv(Vector2(1, 0)); st.add_vertex(v1)
		st.set_uv(Vector2(0, 0)); st.add_vertex(v0)
		st.set_uv(Vector2(0, 1)); st.add_vertex(v3)
		st.set_uv(Vector2(1, 1)); st.add_vertex(v2)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat_park
	return mi


func _build_buildings_group(buildings: Array) -> Node3D:
	var holder := Node3D.new()
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	holder.add_child(body)

	var wall_sts: Array[SurfaceTool] = []
	for i in range(6):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		wall_sts.append(s)

	var roof_st := SurfaceTool.new(); roof_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parapet_st := SurfaceTool.new(); parapet_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall_comp_st := SurfaceTool.new(); wall_comp_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var awning_st := SurfaceTool.new(); awning_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sign_st := SurfaceTool.new(); sign_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var has_signs := false
	var has_awnings := false
	var has_comp := false
	var tank_xfs: Array[Transform3D] = []

	var palette_karachi := [
		Color(0.95, 0.89, 0.78), Color(0.88, 0.80, 0.72), Color(0.80, 0.86, 0.90),
		Color(0.93, 0.84, 0.74), Color(0.84, 0.78, 0.73), Color(0.96, 0.93, 0.86),
		Color(0.76, 0.82, 0.85), Color(0.90, 0.82, 0.68),
	]
	var palette_isb := [
		Color(0.96, 0.95, 0.92), Color(0.90, 0.88, 0.84), Color(0.82, 0.88, 0.93),
		Color(0.94, 0.91, 0.85), Color(0.88, 0.87, 0.84), Color(0.98, 0.97, 0.94),
		Color(0.80, 0.86, 0.90), Color(0.92, 0.89, 0.82),
	]

	for b in buildings:
		var bx: float = float(b[0])
		var bz: float = float(b[1])
		var bw: float = float(b[2])
		var bd: float = float(b[3])
		var bh: float = float(b[4])
		var yaw: float = float(b[5])
		var sid: int = int(b[6])
		var cidx: int = int(b[7]) % 8
		var has_shop: int = int(b[8])
		var sign_idx: int = int(b[9])

		var by := _h(bx, bz) - 0.8
		# Pick distinct architectural style per district!
		var mat_idx := 0
		if sid in [5, 13]:
			mat_idx = 1  # Modern glass commercial high-rise (Shahrah-e-Faisal, Blue Area)
		elif sid == 2:
			mat_idx = 4  # Historic Saddar Colonial Sandstone
		elif sid == 9:
			mat_idx = 5  # Port Grand / Harbor Industrial warehouse
		elif sid in [4, 6, 14]:
			mat_idx = 2  # Vibrant Bazaar / Burns Road / G-9
		elif city_id == "islamabad":
			mat_idx = 3  # Clean Islamabad modern sector residences

		var tint: Color = palette_karachi[cidx] if city_id == "karachi" else palette_isb[cidx]
		var basis := Basis(Vector3.UP, yaw)
		var origin := Vector3(bx, by, bz)
		var hw := bw * 0.5
		var hd := bd * 0.5

		# Main 4 PBR building facades
		_add_wall_quad(wall_sts[mat_idx], origin, basis, Vector3(-hw, 0, hd), Vector3(hw, 0, hd), Vector3(hw, bh, hd), Vector3(-hw, bh, hd), Vector3(0, 0, 1), bw / 7.5, bh / 9.2, tint)
		_add_wall_quad(wall_sts[mat_idx], origin, basis, Vector3(hw, 0, -hd), Vector3(-hw, 0, -hd), Vector3(-hw, bh, -hd), Vector3(hw, bh, -hd), Vector3(0, 0, -1), bw / 7.5, bh / 9.2, tint)
		_add_wall_quad(wall_sts[mat_idx], origin, basis, Vector3(hw, 0, hd), Vector3(hw, 0, -hd), Vector3(hw, bh, -hd), Vector3(hw, bh, hd), Vector3(1, 0, 0), bd / 7.5, bh / 9.2, tint)
		_add_wall_quad(wall_sts[mat_idx], origin, basis, Vector3(-hw, 0, -hd), Vector3(-hw, 0, hd), Vector3(-hw, bh, hd), Vector3(-hw, bh, -hd), Vector3(-1, 0, 0), bd / 7.5, bh / 9.2, tint)

		# Roof slab
		_add_top_quad(roof_st, origin, basis, Vector3(-hw, bh, -hd), Vector3(hw, bh, -hd), Vector3(hw, bh, hd), Vector3(-hw, bh, hd))

		# Architectural rooftop parapet crown (1.1m raised rim) + rooftop mumty shed!
		var ph := bh + 1.15
		_add_wall_quad(parapet_st, origin, basis, Vector3(-hw - 0.15, bh - 0.2, hd + 0.15), Vector3(hw + 0.15, bh - 0.2, hd + 0.15), Vector3(hw + 0.15, ph, hd + 0.15), Vector3(-hw - 0.15, ph, hd + 0.15), Vector3(0, 0, 1), 1, 1, Color.WHITE)
		_add_wall_quad(parapet_st, origin, basis, Vector3(hw + 0.15, bh - 0.2, -hd - 0.15), Vector3(-hw - 0.15, bh - 0.2, -hd - 0.15), Vector3(-hw - 0.15, ph, -hd - 0.15), Vector3(hw + 0.15, ph, -hd - 0.15), Vector3(0, 0, -1), 1, 1, Color.WHITE)
		_add_wall_quad(parapet_st, origin, basis, Vector3(hw + 0.15, bh - 0.2, hd + 0.15), Vector3(hw + 0.15, bh - 0.2, -hd - 0.15), Vector3(hw + 0.15, ph, -hd - 0.15), Vector3(hw + 0.15, ph, hd + 0.15), Vector3(1, 0, 0), 1, 1, Color.WHITE)
		_add_wall_quad(parapet_st, origin, basis, Vector3(-hw - 0.15, bh - 0.2, -hd - 0.15), Vector3(-hw - 0.15, bh - 0.2, hd + 0.15), Vector3(-hw - 0.15, ph, hd + 0.15), Vector3(-hw - 0.15, ph, -hd - 0.15), Vector3(-1, 0, 0), 1, 1, Color.WHITE)

		# Iconic Pakistani rooftop overhead water tank on residential/bazaar rooftops!
		if mat_idx in [0, 2, 3, 4] and cidx % 2 == 0:
			var tpos := origin + basis * Vector3(hw * 0.45, bh + 0.85, -hd * 0.35)
			tank_xfs.append(Transform3D(Basis.IDENTITY, tpos))

		# Pakistani residential compound boundary wall around DHA/Clifton/Islamabad houses!
		if sid in [0, 1, 10, 11, 12] and bh < 16.5:
			has_comp = true
			var cw := hw + 2.2
			var cd := hd + 2.2
			var ch_w := 2.35
			_add_wall_quad(wall_comp_st, origin, basis, Vector3(-cw, 0, cd), Vector3(-1.8, 0, cd), Vector3(-1.8, ch_w, cd), Vector3(-cw, ch_w, cd), Vector3(0, 0, 1), 1, 1, Color.WHITE)
			_add_wall_quad(wall_comp_st, origin, basis, Vector3(1.8, 0, cd), Vector3(cw, 0, cd), Vector3(cw, ch_w, cd), Vector3(1.8, ch_w, cd), Vector3(0, 0, 1), 1, 1, Color.WHITE)
			_add_wall_quad(wall_comp_st, origin, basis, Vector3(cw, 0, cd), Vector3(cw, 0, -cd), Vector3(cw, ch_w, -cd), Vector3(cw, ch_w, cd), Vector3(1, 0, 0), 1, 1, Color.WHITE)
			_add_wall_quad(wall_comp_st, origin, basis, Vector3(-cw, 0, -cd), Vector3(-cw, 0, cd), Vector3(-cw, ch_w, cd), Vector3(-cw, ch_w, -cd), Vector3(-1, 0, 0), 1, 1, Color.WHITE)

		# Ground-floor projecting shop canopy awning + colorful Pakistani signboard!
		if has_shop == 1:
			has_awnings = true
			var aw_w := hw * 0.88
			_add_top_quad(awning_st, origin, basis, Vector3(-aw_w, 3.3, hd), Vector3(aw_w, 3.3, hd), Vector3(aw_w, 2.85, hd + 1.9), Vector3(-aw_w, 2.85, hd + 1.9))

			if sign_idx >= 0:
				has_signs = true
				var s_idx := sign_idx % 8
				var scol := s_idx % 4
				var srow := int(s_idx / 4)
				var u0 := float(scol) * 0.25
				var u1 := u0 + 0.25
				var v0 := float(srow) * 0.5
				var v1 := v0 + 0.5
				var sw := minf(bw * 0.72, 7.8) * 0.5
				var p0 := origin + basis * Vector3(-sw, 3.55, hd + 0.22)
				var p1 := origin + basis * Vector3(sw, 3.55, hd + 0.22)
				var p2 := origin + basis * Vector3(sw, 5.25, hd + 0.22)
				var p3 := origin + basis * Vector3(-sw, 5.25, hd + 0.22)
				var nrm := basis * Vector3(0, 0, 1)
				sign_st.set_normal(nrm)
				sign_st.set_uv(Vector2(u0, v1)); sign_st.add_vertex(p0)
				sign_st.set_uv(Vector2(u1, v1)); sign_st.add_vertex(p1)
				sign_st.set_uv(Vector2(u1, v0)); sign_st.add_vertex(p2)
				sign_st.set_uv(Vector2(u0, v1)); sign_st.add_vertex(p0)
				sign_st.set_uv(Vector2(u1, v0)); sign_st.add_vertex(p2)
				sign_st.set_uv(Vector2(u0, v0)); sign_st.add_vertex(p3)

		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(bw, bh, bd)
		cs.shape = box
		cs.transform = Transform3D(basis, Vector3(bx, by + bh * 0.5, bz))
		body.add_child(cs)

	for i in range(6):
		var m := wall_sts[i].commit()
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.material_override = facade_mats[i]
			holder.add_child(mi)

	_commit_mesh(holder, roof_st, mat_roof)
	_commit_mesh(holder, parapet_st, mat_parapet)
	if has_comp:
		_commit_mesh(holder, wall_comp_st, mat_compound_wall)
	if has_awnings:
		_commit_mesh(holder, awning_st, mat_awning)
	if has_signs:
		_commit_mesh(holder, sign_st, mat_sign_atlas)
	_add_mm(holder, _mesh_tank, mat_water_tank, tank_xfs)

	return holder


func _commit_mesh(parent: Node3D, st: SurfaceTool, mat: Material) -> void:
	var m := st.commit()
	if m != null and m.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = mat
		parent.add_child(mi)


func _add_top_quad(st: SurfaceTool, origin: Vector3, basis: Basis, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var wa := origin + basis * a
	var wb := origin + basis * b
	var wc := origin + basis * c
	var wd := origin + basis * d
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(0, 0)); st.add_vertex(wa)
	st.set_uv(Vector2(1, 1)); st.add_vertex(wc)
	st.set_uv(Vector2(1, 0)); st.add_vertex(wb)
	st.set_uv(Vector2(0, 0)); st.add_vertex(wa)
	st.set_uv(Vector2(0, 1)); st.add_vertex(wd)
	st.set_uv(Vector2(1, 1)); st.add_vertex(wc)


func _add_wall_quad(st: SurfaceTool, origin: Vector3, basis: Basis, a: Vector3, b: Vector3, c: Vector3, d: Vector3, local_n: Vector3, u_rep: float, v_rep: float, tint: Color) -> void:
	var n := basis * local_n
	var wa := origin + basis * a
	var wb := origin + basis * b
	var wc := origin + basis * c
	var wd := origin + basis * d
	st.set_normal(n)
	st.set_color(tint)
	st.set_uv(Vector2(0, v_rep)); st.add_vertex(wa)
	st.set_uv(Vector2(u_rep, v_rep)); st.add_vertex(wb)
	st.set_uv(Vector2(u_rep, 0)); st.add_vertex(wc)
	st.set_uv(Vector2(0, v_rep)); st.add_vertex(wa)
	st.set_uv(Vector2(u_rep, 0)); st.add_vertex(wc)
	st.set_uv(Vector2(0, 0)); st.add_vertex(wd)


func _build_detailed_trees(trees: Array) -> Node3D:
	## Realistic multi-cluster foliage (arching palm fronds, 3-lobe broadleaf canopies,
	## 3-tier Margalla pines, and roadside bushes) — NO cartoon lollipop spheres!
	var holder := Node3D.new()
	var trunk_xf: Array[Transform3D] = []
	var palm_frond_xf: Array[Transform3D] = []
	var broad_xf: Array[Transform3D] = []
	var broad_alt_xf: Array[Transform3D] = []
	var pine_xf: Array[Transform3D] = []
	var bush_xf: Array[Transform3D] = []

	for t in trees:
		var tx: float = float(t[0])
		var tz: float = float(t[1])
		var sc: float = float(t[2])
		var ttype: int = int(t[3])
		var ty := _h(tx, tz)

		if ttype == 0:  # Realistic Karachi Coastal Palm with 6 arching frond blades!
			var tb := Basis.IDENTITY.scaled(Vector3(sc * 0.72, sc * 1.75, sc * 0.72))
			trunk_xf.append(Transform3D(tb, Vector3(tx, ty + 3.8 * sc, tz)))
			var crown := Vector3(tx, ty + 7.6 * sc, tz)
			for f in range(6):
				var ang := f * TAU / 6.0 + fmod(tx * 0.13, 1.0)
				var fb := Basis(Vector3.UP, ang) * Basis(Vector3.RIGHT, -0.32)
				fb = fb.scaled(Vector3(sc, sc, sc))
				var fpos := crown + Vector3(sin(ang) * 1.35 * sc, -0.25 * sc, cos(ang) * 1.35 * sc)
				palm_frond_xf.append(Transform3D(fb, fpos))
		elif ttype == 2:  # Realistic 3-Tier Layered Margalla Pine!
			var tb := Basis.IDENTITY.scaled(Vector3(sc * 0.85, sc * 1.1, sc * 0.85))
			trunk_xf.append(Transform3D(tb, Vector3(tx, ty + 2.3 * sc, tz)))
			pine_xf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(sc * 1.15, sc * 1.05, sc * 1.15)), Vector3(tx, ty + 4.3 * sc, tz)))
			pine_xf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(sc * 0.88, sc * 0.98, sc * 0.88)), Vector3(tx, ty + 6.1 * sc, tz)))
			pine_xf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(sc * 0.58, sc * 0.90, sc * 0.58)), Vector3(tx, ty + 7.8 * sc, tz)))
		else:  # Realistic Multi-Lobe Pakistani Neem / Banyan Canopy + Shrub base!
			var tb := Basis.IDENTITY.scaled(Vector3(sc, sc * 0.95, sc))
			trunk_xf.append(Transform3D(tb, Vector3(tx, ty + 2.1 * sc, tz)))
			broad_xf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(sc * 1.15, sc * 0.95, sc * 1.15)), Vector3(tx, ty + 5.2 * sc, tz)))
			broad_alt_xf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(sc * 0.88, sc * 0.80, sc * 0.88)), Vector3(tx + 1.2 * sc, ty + 4.6 * sc, tz + 0.8 * sc)))
			broad_xf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(sc * 0.85, sc * 0.78, sc * 0.85)), Vector3(tx - 1.1 * sc, ty + 4.8 * sc, tz - 0.9 * sc)))

		# Natural ground shrub beside ~40% of trees to break up flat terrain!
		if int(abs(tx + tz)) % 3 == 0:
			var bs := sc * 0.72
			bush_xf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(bs * 1.3, bs * 0.7, bs * 1.3)), Vector3(tx + 1.8, ty + 0.4, tz - 1.4)))

	_add_mm(holder, _mesh_trunk, mat_trunk, trunk_xf)
	_add_mm(holder, _mesh_palm_frond, mat_leaf_palm, palm_frond_xf)
	_add_mm(holder, _mesh_broad_lobe, mat_leaf_broad, broad_xf)
	_add_mm(holder, _mesh_broad_lobe, mat_leaf_broad_alt, broad_alt_xf)
	_add_mm(holder, _mesh_pine_tier, mat_leaf_pine, pine_xf)
	_add_mm(holder, _mesh_bush, mat_leaf_broad_alt, bush_xf)
	return holder


func _build_streetlights_and_cables(slights: Array) -> Node3D:
	## Streetlights + authentic Pakistani overhead power utility cables strung between poles!
	var holder := Node3D.new()
	var pole_xf: Array[Transform3D] = []
	var lamp_xf: Array[Transform3D] = []
	var tops: Array[Vector3] = []

	for sl in slights:
		var sx: float = float(sl[0])
		var sz: float = float(sl[1])
		var sy := _h(sx, sz)
		pole_xf.append(Transform3D(Basis.IDENTITY, Vector3(sx, sy + 3.7, sz)))
		lamp_xf.append(Transform3D(Basis.IDENTITY, Vector3(sx, sy + 7.45, sz)))
		tops.append(Vector3(sx, sy + 7.1, sz))

	_add_mm(holder, _mesh_pole, mat_pole, pole_xf)
	_add_mm(holder, _mesh_lamp, mat_lamp_glow, lamp_xf)

	# String overhead utility cables between adjacent poles within 75m!
	if tops.size() >= 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var added := false
		for i in range(tops.size() - 1):
			var a := tops[i]
			var b := tops[i + 1]
			var d := a.distance_to(b)
			if d > 8.0 and d < 78.0:
				added = true
				var mid := (a + b) * 0.5 - Vector3(0, clampf(d * 0.032, 0.3, 1.6), 0)
				_add_cable_seg(st, a, mid)
				_add_cable_seg(st, mid, b)
		if added:
			_commit_mesh(holder, st, mat_cable)
	return holder


func _add_cable_seg(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var w := Vector3(0, 0.06, 0)
	st.set_normal(Vector3.UP)
	st.add_vertex(a - w); st.add_vertex(b + w); st.add_vertex(a + w)
	st.add_vertex(a - w); st.add_vertex(b - w); st.add_vertex(b + w)


func _build_traffic_lights_and_crosswalks(tlights: Array) -> Node3D:
	var holder := Node3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.45, 1.45, 0.38)
	var bulb := SphereMesh.new()
	bulb.radius = 0.14
	bulb.height = 0.28
	bulb.radial_segments = 6

	var cw_st := SurfaceTool.new()
	cw_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for tl in tlights:
		var tx: float = float(tl[0])
		var tz: float = float(tl[1])
		var ty := _h(tx, tz)
		var g := Node3D.new()
		g.position = Vector3(tx, ty, tz)
		holder.add_child(g)

		var pole := MeshInstance3D.new()
		pole.mesh = _mesh_pole
		pole.material_override = mat_pole
		pole.position = Vector3(0, 3.1, 0)
		pole.scale = Vector3(0.9, 0.85, 0.9)
		g.add_child(pole)

		var head := MeshInstance3D.new()
		head.mesh = box_mesh
		head.material_override = mat_pole
		head.position = Vector3(0, 5.9, 0)
		g.add_child(head)

		var r_bulb := MeshInstance3D.new()
		r_bulb.mesh = bulb; r_bulb.material_override = mat_tl_red; r_bulb.position = Vector3(0, 6.22, 0.22)
		g.add_child(r_bulb)

		var g_bulb := MeshInstance3D.new()
		g_bulb.mesh = bulb; g_bulb.material_override = mat_tl_green; g_bulb.position = Vector3(0, 5.58, 0.22)
		g.add_child(g_bulb)

		# Paint crisp zebra pedestrian crosswalk stripes across nearby road!
		var cy := ty + 0.26
		for s in range(-3, 4):
			var sx := tx - 7.5 + float(s) * 1.45
			var sz := tz - 7.5
			_add_top_quad(cw_st, Vector3(sx, cy, sz), Basis.IDENTITY, Vector3(-0.32, 0, -1.7), Vector3(0.32, 0, -1.7), Vector3(0.32, 0, 1.7), Vector3(-0.32, 0, 1.7))

	_commit_mesh(holder, cw_st, mat_crosswalk)
	return holder


func _build_street_props(cx: int, cz: int, roads: Array) -> Node3D:
	## Spawns roadside bollards (MultiMesh) + real RigidBody3D movable physical street
	## props (traffic cones, municipal garbage bins, market wooden crates)!
	var holder := Node3D.new()
	var bollard_xfs: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = (cx * 73856093) ^ (cz * 19349663)

	var phys_count := 0
	for i in range(0, roads.size(), maxi(1, int(roads.size() / 6))):
		var seg: Array = roads[i]
		var x1 := float(seg[0]); var z1 := float(seg[1])
		var x2 := float(seg[2]); var z2 := float(seg[3])
		var width := float(seg[4])
		var dx := x2 - x1; var dz := z2 - z1
		var slen := sqrt(dx * dx + dz * dz)
		if slen < 18.0:
			continue
		var nx := -dz / slen
		var nz := dx / slen
		var mx := (x1 + x2) * 0.5 + nx * (width * 0.5 + 1.55)
		var mz := (z1 + z2) * 0.5 + nz * (width * 0.5 + 1.55)
		var my := _h(mx, mz)

		# Static roadside concrete bollard
		bollard_xfs.append(Transform3D(Basis.IDENTITY, Vector3(mx, my + 0.48, mz)))

		# Real RigidBody3D movable prop (players & cars can physically hit & knock them flying!)
		if phys_count < 4:
			phys_count += 1
			var rb := RigidBody3D.new()
			rb.collision_layer = 16
			rb.collision_mask = 1 | 2 | 4 | 16
			rb.linear_damp = 0.65
			rb.angular_damp = 0.85
			rb.sleeping = true
			var ptype := phys_count % 3
			var mi := MeshInstance3D.new()
			var cs := CollisionShape3D.new()
			if ptype == 0:
				# Orange Pakistani road cone
				rb.mass = 4.0
				var cm := CylinderMesh.new()
				cm.top_radius = 0.06; cm.bottom_radius = 0.28; cm.height = 0.78; cm.radial_segments = 8
				mi.mesh = cm; mi.material_override = mat_cone
				var bs := BoxShape3D.new(); bs.size = Vector3(0.45, 0.78, 0.45)
				cs.shape = bs
				rb.position = Vector3(mx + nx * 0.8, my + 0.42, mz + nz * 0.8)
			elif ptype == 1:
				# Green municipal street garbage bin
				rb.mass = 18.0
				var bm := CylinderMesh.new()
				bm.top_radius = 0.34; bm.bottom_radius = 0.28; bm.height = 0.96; bm.radial_segments = 8
				mi.mesh = bm; mi.material_override = mat_bin
				var bs := BoxShape3D.new(); bs.size = Vector3(0.62, 0.96, 0.62)
				cs.shape = bs
				rb.position = Vector3(mx + nx * 1.1, my + 0.52, mz + nz * 1.1)
			else:
				# Wooden bazaar mango/fruit crate
				rb.mass = 12.0
				var cr := BoxMesh.new(); cr.size = Vector3(0.76, 0.58, 0.76)
				mi.mesh = cr; mi.material_override = mat_crate
				var bs := BoxShape3D.new(); bs.size = Vector3(0.76, 0.58, 0.76)
				cs.shape = bs
				rb.position = Vector3(mx + nx * 1.0, my + 0.34, mz + nz * 1.0)
			rb.add_child(mi)
			rb.add_child(cs)
			holder.add_child(rb)

	_add_mm(holder, _mesh_bollard, mat_pole, bollard_xfs)
	return holder


func _add_mm(parent: Node3D, mesh: Mesh, mat: Material, xforms: Array[Transform3D]) -> void:
	if xforms.is_empty():
		return
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
	mmi.multimesh = mm
	mmi.material_override = mat
	parent.add_child(mmi)
