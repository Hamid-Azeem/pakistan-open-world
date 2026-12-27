class_name MinimapControl
extends Control
## Real-time vector OSM Minimap (top-left HUD) + Full-Screen Interactive City Map
## showing real Karachi & Islamabad roads, parks, coastline, landmarks, shops,
## fuel pumps, A* GPS navigation line, and player heading chevron!

signal waypoint_selected(world_pos: Vector3)
signal minimap_tapped()

var city_manager: CityManager
var mission_manager: MissionManager
var player_pos: Vector3 = Vector3.ZERO
var player_yaw: float = 0.0
var is_full_map: bool = false

var _zoom_range: float = 420.0  # meters visible across half-width in minimap mode


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func update_state(p_pos: Vector3, p_yaw: float) -> void:
	player_pos = p_pos
	player_yaw = p_yaw
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not is_full_map:
			minimap_tapped.emit()
		else:
			var world_p := _screen_to_world(event.position)
			waypoint_selected.emit(world_p)
			queue_redraw()
		accept_event()


func _world_to_screen(wx: float, wz: float) -> Vector2:
	var c := size * 0.5
	if is_full_map and city_manager != null:
		var b := city_manager.bounds
		var min_x := float(b.get("min_x", -2000.0))
		var max_x := float(b.get("max_x", 2000.0))
		var min_z := float(b.get("min_z", -2000.0))
		var max_z := float(b.get("max_z", 2000.0))
		var span_x := maxf(100.0, max_x - min_x)
		var span_z := maxf(100.0, max_z - min_z)
		var sc := minf((size.x - 40.0) / span_x, (size.y - 40.0) / span_z)
		var mid_x := (min_x + max_x) * 0.5
		var mid_z := (min_z + max_z) * 0.5
		return Vector2(c.x + (wx - mid_x) * sc, c.y + (wz - mid_z) * sc)
	else:
		var sc := (minf(size.x, size.y) * 0.5) / _zoom_range
		return Vector2(c.x + (wx - player_pos.x) * sc, c.y + (wz - player_pos.z) * sc)


func _screen_to_world(sp: Vector2) -> Vector3:
	if city_manager == null:
		return Vector3.ZERO
	var c := size * 0.5
	var b := city_manager.bounds
	var min_x := float(b.get("min_x", -2000.0))
	var max_x := float(b.get("max_x", 2000.0))
	var min_z := float(b.get("min_z", -2000.0))
	var max_z := float(b.get("max_z", 2000.0))
	var sc := minf((size.x - 40.0) / maxf(100.0, max_x - min_x), (size.y - 40.0) / maxf(100.0, max_z - min_z))
	var mid_x := (min_x + max_x) * 0.5
	var mid_z := (min_z + max_z) * 0.5
	var wx := mid_x + (sp.x - c.x) / sc
	var wz := mid_z + (sp.y - c.y) / sc
	return Vector3(wx, city_manager.get_terrain_height(wx, wz), wz)


func _draw() -> void:
	# Dark emerald radar backdrop
	var bg_col := Color(0.05, 0.11, 0.09, 0.92) if not is_full_map else Color(0.04, 0.09, 0.08, 0.96)
	draw_rect(Rect2(Vector2.ZERO, size), bg_col, true)

	if city_manager == null or city_manager.manifest.is_empty():
		return

	var manifest := city_manager.manifest

	# Karachi Arabian Sea ocean backdrop tint on south edge (clean convex quad, zero triangulation errors!)
	if city_manager.city_id == "karachi":
		var p_left := _world_to_screen(float(city_manager.bounds.get("min_x", -2000.0)), 1760.0 - 0.35 * float(city_manager.bounds.get("min_x", -2000.0)))
		var p_right := _world_to_screen(float(city_manager.bounds.get("max_x", 2000.0)), 1760.0 - 0.35 * float(city_manager.bounds.get("max_x", 2000.0)))
		if minf(p_left.y, p_right.y) < size.y:
			var t_y1 := clampf(p_left.y, -40.0, size.y + 40.0)
			var t_y2 := clampf(p_right.y, -40.0, size.y + 40.0)
			var bot := maxf(size.y + 40.0, maxf(t_y1, t_y2) + 20.0)
			var sea_poly := PackedVector2Array([
				Vector2(-20.0, t_y1),
				Vector2(size.x + 20.0, t_y2),
				Vector2(size.x + 20.0, bot),
				Vector2(-20.0, bot),
			])
			draw_colored_polygon(sea_poly, Color(0.06, 0.26, 0.40, 0.85))
	else:
		# Islamabad northern Margalla Hills deep emerald mountain band
		var m_line := _world_to_screen(0.0, -780.0)
		if m_line.y > 0.0:
			draw_rect(Rect2(Vector2(0.0, 0.0), Vector2(size.x, minf(size.y, m_line.y))), Color(0.08, 0.24, 0.14, 0.82), true)

	# Draw OSM green parks
	for pk in manifest.get("minimap_parks", []):
		var sc_p := _world_to_screen(float(pk[0]), float(pk[1]))
		if sc_p.x < -30 or sc_p.x > size.x + 30 or sc_p.y < -30 or sc_p.y > size.y + 30:
			continue
		draw_circle(sc_p, 4.5 if not is_full_map else 6.0, Color(0.14, 0.44, 0.22, 0.65))

	# Draw REAL OpenStreetMap road network!
	var roads: Array = manifest.get("minimap_roads", [])
	for r in roads:
		var a := _world_to_screen(float(r[0]), float(r[1]))
		var b := _world_to_screen(float(r[2]), float(r[3]))
		# Fast screen-rect cull
		if maxf(a.x, b.x) < 0.0 or minf(a.x, b.x) > size.x or maxf(a.y, b.y) < 0.0 or minf(a.y, b.y) > size.y:
			continue
		var rclass: int = int(r[4])
		var col := Color(0.55, 0.60, 0.58, 0.65)
		var w := 1.2
		if rclass == 0:
			col = Color(0.95, 0.78, 0.34, 0.92)
			w = 3.0 if not is_full_map else 2.6
		elif rclass == 1:
			col = Color(0.86, 0.86, 0.80, 0.88)
			w = 2.2 if not is_full_map else 1.9
		elif rclass == 2:
			col = Color(0.68, 0.72, 0.70, 0.76)
			w = 1.6 if not is_full_map else 1.3
		draw_line(a, b, col, w)

	# Draw active A* GPS Navigation Route in glowing gold!
	if mission_manager != null and mission_manager.gps_route.size() >= 2:
		var pts := PackedVector2Array()
		for gp in mission_manager.gps_route:
			pts.append(_world_to_screen(gp.x, gp.y))
		draw_polyline(pts, Color(1.0, 0.86, 0.20, 0.98), 4.0 if not is_full_map else 3.5, true)

	# Draw Activity Pins (Petrol = Green, Restaurant = Orange, Mall = Pink, Showroom = Cyan)
	for act in manifest.get("activities", []):
		var sp := _world_to_screen(float(act["x"]), float(act["z"]))
		if sp.x < 4 or sp.x > size.x - 4 or sp.y < 4 or sp.y > size.y - 4:
			continue
		var atype := str(act.get("type", ""))
		var c := Color(0.98, 0.56, 0.16)
		if atype == "petrol":
			c = Color(0.20, 0.92, 0.38)
		elif atype == "mall":
			c = Color(0.90, 0.38, 0.82)
		elif atype == "showroom":
			c = Color(0.24, 0.80, 0.98)
		elif atype == "park":
			continue
		draw_circle(sp, 3.2 if not is_full_map else 4.2, c)

	# Draw Landmarks + District labels on Full Map
	var font := get_theme_default_font()
	var disc: Array = GameState.discovered_landmarks.get(city_manager.city_id, [])
	for lm in manifest.get("landmarks", []):
		var sp := _world_to_screen(float(lm["x"]), float(lm["z"]))
		if sp.x < 2 or sp.x > size.x - 2 or sp.y < 2 or sp.y > size.y - 2:
			continue
		var found := disc.has(str(lm["id"]))
		var col := Color(0.24, 0.94, 0.48) if found else Color(1.0, 0.84, 0.24)
		draw_circle(sp, 4.5 if not is_full_map else 6.0, col)
		draw_arc(sp, 6.5 if not is_full_map else 8.0, 0.0, TAU, 12, Color(1, 1, 1, 0.7), 1.2)
		if is_full_map and font != null:
			draw_string(font, sp + Vector2(9, 4), str(lm["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.96, 0.82))

	if is_full_map and font != null:
		for d in manifest.get("districts", []):
			var dp := _world_to_screen(float(d["x"]), float(d["z"]))
			draw_string(font, dp + Vector2(-28, -10), str(d["name"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.68, 0.92, 0.78, 0.85))

	# Active mission target pulsing marker
	if mission_manager != null and mission_manager.has_target_pos:
		var tp := _world_to_screen(mission_manager.current_target_pos.x, mission_manager.current_target_pos.z)
		tp.x = clampf(tp.x, 8.0, size.x - 8.0)
		tp.y = clampf(tp.y, 8.0, size.y - 8.0)
		draw_circle(tp, 7.0, Color(1.0, 0.28, 0.22, 0.95))
		draw_arc(tp, 10.5, 0.0, TAU, 16, Color(1.0, 0.86, 0.25), 2.2)

	# Player Directional Chevron Arrow!
	var pp := _world_to_screen(player_pos.x, player_pos.z)
	var fwd := Vector2(-sin(player_yaw), -cos(player_yaw)).normalized()
	var right := Vector2(-fwd.y, fwd.x)
	var tri := PackedVector2Array([
		pp + fwd * 9.5,
		pp - fwd * 6.5 + right * 6.0,
		pp - fwd * 6.5 - right * 6.0,
	])
	draw_colored_polygon(tri, Color(0.18, 0.96, 0.98))
	draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(0.02, 0.14, 0.14), 1.6)

	# Sleek gold radar frame border
	draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color(0.90, 0.76, 0.30, 0.85), false, 2.5)
	if not is_full_map and font != null:
		draw_string(font, Vector2(size.x - 16, 15), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.86, 0.32))
