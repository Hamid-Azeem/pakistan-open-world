class_name ChunkBuilder
extends RefCounted
## Builds optimized, mobile-friendly 3D spatial chunks (250m x 250m) from
## bundled offline OSM JSON chunk files using merged ArrayMeshes and MultiMesh
## instancing for stable 30-60 FPS on mid-range Android GPUs.

var city_id: String = "karachi"
var chunk_size: float = 250.0
var terrain_height_fn: Callable

# Shared material library (zero redundant shader compiles across chunks!)
var mat_road: StandardMaterial3D
var mat_sidewalk: StandardMaterial3D
var mat_terrain: StandardMaterial3D
var mat_park: StandardMaterial3D
var mat_roof: StandardMaterial3D
var mat_pole: StandardMaterial3D
var mat_lamp_glow: StandardMaterial3D
var mat_sign_atlas: StandardMaterial3D
var mat_trunk: StandardMaterial3D
var mat_leaf_palm: StandardMaterial3D
var mat_leaf_broad: StandardMaterial3D
var mat_leaf_pine: StandardMaterial3D
var mat_tl_red: StandardMaterial3D
var mat_tl_green: StandardMaterial3D
var facade_mats: Array[StandardMaterial3D] = []

var _mesh_trunk: CylinderMesh
var _mesh_palm_canopy: SphereMesh
var _mesh_broad_canopy: SphereMesh
var _mesh_pine_canopy: CylinderMesh
var _mesh_pole: CylinderMesh
var _mesh_lamp: SphereMesh


func init_materials(p_city_id: String, p_chunk_size: float, p_height_fn: Callable) -> void:
	city_id = p_city_id
	chunk_size = p_chunk_size
	terrain_height_fn = p_height_fn

	mat_road = _tex_mat("res://assets/textures/road_asphalt.png", Color(0.92, 0.92, 0.94), 0.84)
	mat_road.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_sidewalk = _tex_mat("res://assets/textures/sidewalk_tiles.png", Color(0.88, 0.85, 0.80), 0.90)
	mat_sidewalk.cull_mode = BaseMaterial3D.CULL_DISABLED

	mat_terrain = StandardMaterial3D.new()
	mat_terrain.vertex_color_use_as_albedo = true
	mat_terrain.roughness = 0.94
	if ResourceLoader.exists("res://assets/textures/ground_urban.png"):
		mat_terrain.albedo_texture = load("res://assets/textures/ground_urban.png")
		mat_terrain.uv1_scale = Vector3(14.0, 14.0, 14.0)

	mat_park = _tex_mat("res://assets/textures/grass_park.png", Color(0.95, 1.0, 0.92), 0.92)
	mat_park.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_park.uv1_scale = Vector3(6.0, 6.0, 6.0)

	mat_roof = StandardMaterial3D.new()
	mat_roof.albedo_color = Color(0.56, 0.54, 0.50) if city_id == "karachi" else Color(0.68, 0.68, 0.66)
	mat_roof.roughness = 0.92

	mat_pole = StandardMaterial3D.new()
	mat_pole.albedo_color = Color(0.24, 0.27, 0.30)
	mat_pole.metallic = 0.45
	mat_pole.roughness = 0.55

	mat_lamp_glow = StandardMaterial3D.new()
	mat_lamp_glow.albedo_color = Color(1.0, 0.92, 0.72)
	mat_lamp_glow.emission_enabled = true
	mat_lamp_glow.emission = Color(1.0, 0.84, 0.48)
	mat_lamp_glow.emission_energy_multiplier = 0.2

	mat_sign_atlas = _tex_mat("res://assets/textures/shop_signs_atlas.png", Color(1, 1, 1), 0.5)
	mat_sign_atlas.emission_enabled = true
	if mat_sign_atlas.albedo_texture:
		mat_sign_atlas.emission_texture = mat_sign_atlas.albedo_texture
	mat_sign_atlas.emission_energy_multiplier = 0.35

	mat_trunk = StandardMaterial3D.new()
	mat_trunk.albedo_color = Color(0.36, 0.25, 0.16)
	mat_trunk.roughness = 0.92

	mat_leaf_palm = StandardMaterial3D.new()
	mat_leaf_palm.albedo_color = Color(0.22, 0.50, 0.22)
	mat_leaf_palm.roughness = 0.84

	mat_leaf_broad = StandardMaterial3D.new()
	mat_leaf_broad.albedo_color = Color(0.18, 0.44, 0.19) if city_id == "islamabad" else Color(0.25, 0.45, 0.20)
	mat_leaf_broad.roughness = 0.86

	mat_leaf_pine = StandardMaterial3D.new()
	mat_leaf_pine.albedo_color = Color(0.12, 0.34, 0.18)
	mat_leaf_pine.roughness = 0.88

	mat_tl_red = StandardMaterial3D.new()
	mat_tl_red.albedo_color = Color(1.0, 0.2, 0.15)
	mat_tl_red.emission_enabled = true
	mat_tl_red.emission = Color(1.0, 0.18, 0.12)
	mat_tl_red.emission_energy_multiplier = 2.2

	mat_tl_green = StandardMaterial3D.new()
	mat_tl_green.albedo_color = Color(0.15, 0.95, 0.35)
	mat_tl_green.emission_enabled = true
	mat_tl_green.emission = Color(0.12, 0.98, 0.35)
	mat_tl_green.emission_energy_multiplier = 2.2

	# 4 facade material groups with automatic night-glow emissive windows!
	facade_mats.clear()
	var specs := [
		["residential", Color(1.0, 0.98, 0.94)],
		["commercial", Color(0.92, 0.96, 1.0)],
		["bazaar", Color(1.0, 0.94, 0.86)],
		["islamabad", Color(0.98, 0.98, 0.96)],
	]
	for sp in specs:
		var fm := _tex_mat("res://assets/textures/facade_%s.png" % sp[0], sp[1], 0.72)
		fm.vertex_color_use_as_albedo = true
		var em_path := "res://assets/textures/facade_%s_emissive.png" % sp[0]
		if ResourceLoader.exists(em_path):
			fm.emission_enabled = true
			fm.emission = Color(1.0, 0.92, 0.74)
			fm.emission_texture = load(em_path)
			fm.emission_energy_multiplier = 0.0
		facade_mats.append(fm)

	# Shared low-poly tree & pole primitive meshes for MultiMesh
	_mesh_trunk = CylinderMesh.new()
	_mesh_trunk.top_radius = 0.22
	_mesh_trunk.bottom_radius = 0.36
	_mesh_trunk.height = 4.6
	_mesh_trunk.radial_segments = 6

	_mesh_palm_canopy = SphereMesh.new()
	_mesh_palm_canopy.radius = 2.4
	_mesh_palm_canopy.height = 1.6
	_mesh_palm_canopy.radial_segments = 8
	_mesh_palm_canopy.rings = 4

	_mesh_broad_canopy = SphereMesh.new()
	_mesh_broad_canopy.radius = 2.9
	_mesh_broad_canopy.height = 4.2
	_mesh_broad_canopy.radial_segments = 8
	_mesh_broad_canopy.rings = 5

	_mesh_pine_canopy = CylinderMesh.new()
	_mesh_pine_canopy.top_radius = 0.15
	_mesh_pine_canopy.bottom_radius = 2.4
	_mesh_pine_canopy.height = 6.2
	_mesh_pine_canopy.radial_segments = 7

	_mesh_pole = CylinderMesh.new()
	_mesh_pole.top_radius = 0.09
	_mesh_pole.bottom_radius = 0.14
	_mesh_pole.height = 7.0
	_mesh_pole.radial_segments = 6

	_mesh_lamp = SphereMesh.new()
	_mesh_lamp.radius = 0.34
	_mesh_lamp.height = 0.5
	_mesh_lamp.radial_segments = 6
	_mesh_lamp.rings = 4


func _tex_mat(path: String, tint: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = rough
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
	return m


func set_night_factor(night_t: float) -> void:
	for fm in facade_mats:
		fm.emission_energy_multiplier = night_t * 1.45
	if mat_lamp_glow:
		mat_lamp_glow.emission_energy_multiplier = 0.15 + night_t * 3.4
	if mat_sign_atlas:
		mat_sign_atlas.emission_energy_multiplier = 0.25 + night_t * 1.35


func update_traffic_light_phase(ns_green: bool) -> void:
	if mat_tl_red and mat_tl_green:
		mat_tl_green.emission_energy_multiplier = 2.8 if ns_green else 0.12
		mat_tl_red.emission_energy_multiplier = 0.12 if ns_green else 2.8


func build_chunk(data: Dictionary) -> Node3D:
	var cx: int = int(data.get("cx", 0))
	var cz: int = int(data.get("cz", 0))
	var root := Node3D.new()
	root.name = "Chunk_%d_%d" % [cx, cz]

	# 1. Chunk ground terrain mesh (with smooth vertex-colored biome transitions)
	root.add_child(_build_terrain_mesh(cx, cz))

	# 2. Merged OSM Roads + Sidewalks
	var roads: Array = data.get("r", [])
	if not roads.is_empty():
		root.add_child(_build_roads_mesh(roads))

	# 3. Park green patches
	var parks: Array = data.get("pk", [])
	if not parks.is_empty():
		root.add_child(_build_parks_mesh(parks))

	# 4. Merged Buildings + Collision + Pakistani Shop Signboards
	var buildings: Array = data.get("b", [])
	if not buildings.is_empty():
		root.add_child(_build_buildings_group(buildings))

	# 5. Instanced Trees (MultiMesh — ultra-fast on mobile!)
	var trees: Array = data.get("t", [])
	if not trees.is_empty():
		root.add_child(_build_trees_multimesh(trees))

	# 6. Streetlights & Traffic Lights
	var slights: Array = data.get("sl", [])
	if not slights.is_empty():
		root.add_child(_build_streetlights(slights))

	var tlights: Array = data.get("tl", [])
	if not tlights.is_empty():
		root.add_child(_build_traffic_lights(tlights))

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

			# Triangle 1
			st.set_normal(Vector3.UP)
			st.set_color(c00); st.set_uv(Vector2(u0, w0)); st.add_vertex(v00)
			st.set_color(c10); st.set_uv(Vector2(u1, w0)); st.add_vertex(v10)
			st.set_color(c11); st.set_uv(Vector2(u1, w1)); st.add_vertex(v11)
			# Triangle 2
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
			# Golden sandy Clifton / Sea View beachfront
			return Color(0.88, 0.80, 0.60)
		return Color(0.68, 0.65, 0.59)
	else:
		# Islamabad: lush emerald green Margalla hills & verdant city sectors!
		if y > 18.0:
			return Color(0.28, 0.50, 0.25)
		return Color(0.46, 0.62, 0.40)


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

		# Slight extension at endpoints cleanly seals intersection corners
		var ext := width * 0.42
		var ax := x1 - ux * ext
		var az := z1 - uz * ext
		var bx := x2 + ux * ext
		var bz := z2 + uz * ext

		var hw := width * 0.5
		var sw_hw := hw + 2.2
		# Layer major highways slightly higher to avoid Z-fighting at crossings
		var y_off := 0.14 + float(4 - mini(rclass, 4)) * 0.025
		var sw_y := y_off - 0.045

		var sub_steps := maxi(1, int(seg_len / 35.0))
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

			# Sidewalk strip underneath & extending out on both sides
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
		st.set_uv(Vector2(1, 0)); st.add_vertex(v1)
		st.set_uv(Vector2(1, 1)); st.add_vertex(v2)
		st.set_uv(Vector2(0, 0)); st.add_vertex(v0)
		st.set_uv(Vector2(1, 1)); st.add_vertex(v2)
		st.set_uv(Vector2(0, 1)); st.add_vertex(v3)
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
	for i in range(4):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		wall_sts.append(s)

	var roof_st := SurfaceTool.new()
	roof_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var sign_st := SurfaceTool.new()
	sign_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_signs := false

	var palette_karachi := [
		Color(0.95, 0.90, 0.80), Color(0.88, 0.82, 0.74), Color(0.82, 0.88, 0.92),
		Color(0.94, 0.85, 0.76), Color(0.84, 0.80, 0.76), Color(0.96, 0.94, 0.88),
		Color(0.78, 0.84, 0.86), Color(0.90, 0.84, 0.70),
	]
	var palette_isb := [
		Color(0.96, 0.96, 0.94), Color(0.90, 0.89, 0.85), Color(0.84, 0.90, 0.94),
		Color(0.94, 0.92, 0.86), Color(0.88, 0.88, 0.86), Color(0.98, 0.97, 0.94),
		Color(0.80, 0.86, 0.90), Color(0.92, 0.90, 0.84),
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

		var by := _h(bx, bz) - 0.6  # Slight foundation embed on slopes
		var mat_idx := 0
		if sid in [5, 13]:
			mat_idx = 1  # Commercial glass tower
		elif sid in [2, 4, 6, 14]:
			mat_idx = 2  # Bazaar / Food street
		elif city_id == "islamabad":
			mat_idx = 3  # Clean Islamabad modern villa/sector facade

		var tint: Color = palette_karachi[cidx] if city_id == "karachi" else palette_isb[cidx]
		var basis := Basis(Vector3.UP, yaw)
		var origin := Vector3(bx, by, bz)
		var hw := bw * 0.5
		var hd := bd * 0.5

		# Add 4 textured walls
		_add_wall_quad(wall_sts[mat_idx], origin, basis, Vector3(-hw, 0, hd), Vector3(hw, 0, hd), Vector3(hw, bh, hd), Vector3(-hw, bh, hd), Vector3(0, 0, 1), bw / 7.5, bh / 9.5, tint)
		_add_wall_quad(wall_sts[mat_idx], origin, basis, Vector3(hw, 0, -hd), Vector3(-hw, 0, -hd), Vector3(-hw, bh, -hd), Vector3(hw, bh, -hd), Vector3(0, 0, -1), bw / 7.5, bh / 9.5, tint)
		_add_wall_quad(wall_sts[mat_idx], origin, basis, Vector3(hw, 0, hd), Vector3(hw, 0, -hd), Vector3(hw, bh, -hd), Vector3(hw, bh, hd), Vector3(1, 0, 0), bd / 7.5, bh / 9.5, tint)
		_add_wall_quad(wall_sts[mat_idx], origin, basis, Vector3(-hw, 0, -hd), Vector3(-hw, 0, hd), Vector3(-hw, bh, hd), Vector3(-hw, bh, -hd), Vector3(-1, 0, 0), bd / 7.5, bh / 9.5, tint)

		# Flat Pakistani roof slab + parapet feel
		var r0 := origin + basis * Vector3(-hw, bh, -hd)
		var r1 := origin + basis * Vector3(hw, bh, -hd)
		var r2 := origin + basis * Vector3(hw, bh, hd)
		var r3 := origin + basis * Vector3(-hw, bh, hd)
		roof_st.set_normal(Vector3.UP)
		roof_st.set_uv(Vector2(0, 0)); roof_st.add_vertex(r0)
		roof_st.set_uv(Vector2(1, 0)); roof_st.add_vertex(r1)
		roof_st.set_uv(Vector2(1, 1)); roof_st.add_vertex(r2)
		roof_st.set_uv(Vector2(0, 0)); roof_st.add_vertex(r0)
		roof_st.set_uv(Vector2(1, 1)); roof_st.add_vertex(r2)
		roof_st.set_uv(Vector2(0, 1)); roof_st.add_vertex(r3)

		# Colorful Pakistani shopfront signboard on commercial/bazaar buildings!
		if has_shop == 1 and sign_idx >= 0:
			has_signs = true
			var s_idx := sign_idx % 8
			var scol := s_idx % 4
			var srow := int(s_idx / 4)
			var u0 := float(scol) * 0.25
			var u1 := u0 + 0.25
			var v0 := float(srow) * 0.5
			var v1 := v0 + 0.5
			var sw := minf(bw * 0.72, 7.6) * 0.5
			var sy0 := 3.4
			var sy1 := 5.1
			var sz := hd + 0.18
			var p0 := origin + basis * Vector3(-sw, sy0, sz)
			var p1 := origin + basis * Vector3(sw, sy0, sz)
			var p2 := origin + basis * Vector3(sw, sy1, sz)
			var p3 := origin + basis * Vector3(-sw, sy1, sz)
			var nrm := basis * Vector3(0, 0, 1)
			sign_st.set_normal(nrm)
			sign_st.set_uv(Vector2(u0, v1)); sign_st.add_vertex(p0)
			sign_st.set_uv(Vector2(u1, v1)); sign_st.add_vertex(p1)
			sign_st.set_uv(Vector2(u1, v0)); sign_st.add_vertex(p2)
			sign_st.set_uv(Vector2(u0, v1)); sign_st.add_vertex(p0)
			sign_st.set_uv(Vector2(u1, v0)); sign_st.add_vertex(p2)
			sign_st.set_uv(Vector2(u0, v0)); sign_st.add_vertex(p3)

		# Box collider
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(bw, bh, bd)
		cs.shape = box
		cs.transform = Transform3D(basis, Vector3(bx, by + bh * 0.5, bz))
		body.add_child(cs)

	for i in range(4):
		var m := wall_sts[i].commit()
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.material_override = facade_mats[i]
			holder.add_child(mi)

	var rm := roof_st.commit()
	if rm != null and rm.get_surface_count() > 0:
		var rmi := MeshInstance3D.new()
		rmi.mesh = rm
		rmi.material_override = mat_roof
		holder.add_child(rmi)

	if has_signs:
		var sm := sign_st.commit()
		if sm != null and sm.get_surface_count() > 0:
			var smi := MeshInstance3D.new()
			smi.mesh = sm
			smi.material_override = mat_sign_atlas
			holder.add_child(smi)

	return holder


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


func _build_trees_multimesh(trees: Array) -> Node3D:
	var holder := Node3D.new()
	var trunk_xf: Array[Transform3D] = []
	var palm_xf: Array[Transform3D] = []
	var broad_xf: Array[Transform3D] = []
	var pine_xf: Array[Transform3D] = []

	for t in trees:
		var tx: float = float(t[0])
		var tz: float = float(t[1])
		var sc: float = float(t[2])
		var ttype: int = int(t[3])
		var ty := _h(tx, tz)

		if ttype == 0:  # Tall coastal Karachi Palm
			var tb := Basis.IDENTITY.scaled(Vector3(sc * 0.85, sc * 1.65, sc * 0.85))
			trunk_xf.append(Transform3D(tb, Vector3(tx, ty + 3.6 * sc, tz)))
			var cb := Basis.IDENTITY.scaled(Vector3(sc * 1.2, sc * 0.9, sc * 1.2))
			palm_xf.append(Transform3D(cb, Vector3(tx, ty + 7.4 * sc, tz)))
		elif ttype == 2:  # Islamabad Margalla Pine
			var tb := Basis.IDENTITY.scaled(Vector3(sc * 0.9, sc * 1.0, sc * 0.9))
			trunk_xf.append(Transform3D(tb, Vector3(tx, ty + 2.2 * sc, tz)))
			var cb := Basis.IDENTITY.scaled(Vector3(sc, sc * 1.2, sc))
			pine_xf.append(Transform3D(cb, Vector3(tx, ty + 5.8 * sc, tz)))
		else:  # Neem / Banyan broadleaf
			var tb := Basis.IDENTITY.scaled(Vector3(sc, sc * 0.9, sc))
			trunk_xf.append(Transform3D(tb, Vector3(tx, ty + 2.0 * sc, tz)))
			var cb := Basis.IDENTITY.scaled(Vector3(sc, sc, sc))
			broad_xf.append(Transform3D(cb, Vector3(tx, ty + 5.1 * sc, tz)))

	_add_mm(holder, _mesh_trunk, mat_trunk, trunk_xf)
	_add_mm(holder, _mesh_palm_canopy, mat_leaf_palm, palm_xf)
	_add_mm(holder, _mesh_broad_canopy, mat_leaf_broad, broad_xf)
	_add_mm(holder, _mesh_pine_canopy, mat_leaf_pine, pine_xf)
	return holder


func _build_streetlights(slights: Array) -> Node3D:
	var holder := Node3D.new()
	var pole_xf: Array[Transform3D] = []
	var lamp_xf: Array[Transform3D] = []
	for sl in slights:
		var sx: float = float(sl[0])
		var sz: float = float(sl[1])
		var sy := _h(sx, sz)
		pole_xf.append(Transform3D(Basis.IDENTITY, Vector3(sx, sy + 3.5, sz)))
		lamp_xf.append(Transform3D(Basis.IDENTITY, Vector3(sx, sy + 7.1, sz)))
	_add_mm(holder, _mesh_pole, mat_pole, pole_xf)
	_add_mm(holder, _mesh_lamp, mat_lamp_glow, lamp_xf)
	return holder


func _build_traffic_lights(tlights: Array) -> Node3D:
	var holder := Node3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.42, 1.35, 0.36)
	var bulb := SphereMesh.new()
	bulb.radius = 0.14
	bulb.height = 0.28
	bulb.radial_segments = 6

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
		pole.position = Vector3(0, 3.0, 0)
		pole.scale = Vector3(0.85, 0.85, 0.85)
		g.add_child(pole)

		var head := MeshInstance3D.new()
		head.mesh = box_mesh
		head.material_override = mat_pole
		head.position = Vector3(0, 5.8, 0)
		g.add_child(head)

		var r_bulb := MeshInstance3D.new()
		r_bulb.mesh = bulb
		r_bulb.material_override = mat_tl_red
		r_bulb.position = Vector3(0, 6.1, 0.2)
		g.add_child(r_bulb)

		var g_bulb := MeshInstance3D.new()
		g_bulb.mesh = bulb
		g_bulb.material_override = mat_tl_green
		g_bulb.position = Vector3(0, 5.5, 0.2)
		g.add_child(g_bulb)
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
