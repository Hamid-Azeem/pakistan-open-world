class_name GameHUD
extends CanvasLayer
## Modern mobile Android gaming HUD with multi-touch Virtual Analog Joystick,
## context-sensitive On-Foot & Driving buttons, touch camera orbit, live OSM
## Minimap + Full Map modal, Speedometer, District Banner, and Toast alerts.

signal interact_pressed()
signal vehicle_toggle_pressed()
signal horn_pressed()
signal headlights_pressed()
signal missions_pressed()
signal pause_pressed()
signal switch_char_pressed()
signal fast_travel_requested(world_pos: Vector3)

var player: PlayerController
var city_manager: CityManager
var mission_manager: MissionManager

var _root: Control
var minimap: MinimapControl
var full_map_panel: PanelContainer
var full_map_view: MinimapControl

# Top HUD elements
var lbl_district: Label
var lbl_city_meta: Label
var lbl_money: Label
var bar_health: ProgressBar
var bar_stamina: ProgressBar
var lbl_mission_title: Label
var lbl_mission_obj: Label
var lbl_mission_meta: Label

# Context action buttons
var on_foot_controls: Control
var driving_controls: Control
var btn_interact: Button
var btn_enter_veh: Button
var btn_sprint: Button
var btn_jump: Button

# Driving buttons & gauges
var btn_steer_l: Button
var btn_steer_r: Button
var btn_gas: Button
var btn_brake: Button
var btn_horn: Button
var btn_lights: Button
var btn_exit_veh: Button
var lbl_speed: Label
var lbl_veh_name: Label
var bar_fuel: ProgressBar
var bar_veh_hp: ProgressBar

# Toast banner
var toast_panel: PanelContainer
var lbl_toast_title: Label
var lbl_toast_sub: Label
var _toast_timer: float = 0.0

# Virtual joystick state (supports multi-touch cleanly on Android!)
var _joy_visual: Control
var _joy_center := Vector2(130.0, 560.0)
var _joy_radius := 72.0
var _joy_knob := Vector2.ZERO
var _joy_touch_id: int = -1
var _cam_touch_id: int = -1
var _mouse_orbiting: bool = false

# Driving hold states
var _hold_gas: bool = false
var _hold_rev: bool = false
var _hold_left: bool = false
var _hold_right: bool = false
var _sprint_toggled: bool = false

var _modal_open: bool = false


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = Localization.ui_theme
	_root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_root)

	_build_top_bar()
	_build_minimap()
	_build_touch_controls()
	_build_toast()
	_build_full_map_overlay()

	GameState.money_changed.connect(_on_money_changed)
	GameState.health_changed.connect(_on_health_changed)
	GameState.toast_requested.connect(show_toast)
	GameState.settings_changed.connect(_refresh_control_layout)
	_on_money_changed(GameState.money_pkr)
	_on_health_changed(GameState.health, GameState.stamina)


func setup(p_player: PlayerController, p_city: CityManager, p_missions: MissionManager) -> void:
	player = p_player
	city_manager = p_city
	mission_manager = p_missions
	minimap.city_manager = city_manager
	minimap.mission_manager = mission_manager
	full_map_view.city_manager = city_manager
	full_map_view.mission_manager = mission_manager
	city_manager.district_changed.connect(_on_district_changed)
	mission_manager.mission_updated.connect(_on_mission_updated)
	_refresh_control_layout()


func set_modal_open(open: bool) -> void:
	_modal_open = open
	if open:
		_reset_touch_inputs()


func _reset_touch_inputs() -> void:
	_joy_touch_id = -1
	_cam_touch_id = -1
	_joy_knob = Vector2.ZERO
	_hold_gas = false
	_hold_rev = false
	_hold_left = false
	_hold_right = false
	if player:
		player.touch_move_vec = Vector2.ZERO
		if player.is_driving():
			player.current_vehicle.touch_throttle = 0.0
			player.current_vehicle.touch_steer = 0.0
	if _joy_visual:
		_joy_visual.queue_redraw()


func _build_minimap() -> void:
	minimap = MinimapControl.new()
	minimap.position = Vector2(18, 18)
	minimap.size = Vector2(186, 186)
	minimap.minimap_tapped.connect(toggle_full_map)
	_root.add_child(minimap)

	var hint := Label.new()
	hint.text = "MAP"
	hint.position = Vector2(24, 184)
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	_root.add_child(hint)


func _build_top_bar() -> void:
	# Center District & Economy Pill
	var top_center := PanelContainer.new()
	top_center.anchor_left = 0.5
	top_center.anchor_right = 0.5
	top_center.offset_left = -225
	top_center.offset_right = 225
	top_center.offset_top = 14
	top_center.offset_bottom = 96
	_root.add_child(top_center)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	top_center.add_child(vb)

	var row1 := HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row1)

	lbl_district = Label.new()
	lbl_district.text = "CLIFTON — KARACHI"
	lbl_district.add_theme_font_size_override("font_size", 16)
	lbl_district.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	row1.add_child(lbl_district)

	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 14)
	vb.add_child(row2)

	lbl_city_meta = Label.new()
	lbl_city_meta.text = "10:30 AM • Clear • Muqu"
	lbl_city_meta.add_theme_font_size_override("font_size", 13)
	row2.add_child(lbl_city_meta)

	lbl_money = Label.new()
	lbl_money.text = "Rs. 2,500"
	lbl_money.add_theme_font_size_override("font_size", 14)
	lbl_money.add_theme_color_override("font_color", Color(0.32, 0.95, 0.52))
	row2.add_child(lbl_money)

	var bars := HBoxContainer.new()
	bars.alignment = BoxContainer.ALIGNMENT_CENTER
	bars.add_theme_constant_override("separation", 8)
	vb.add_child(bars)

	bar_health = ProgressBar.new()
	bar_health.custom_minimum_size = Vector2(150, 10)
	bar_health.show_percentage = false
	bar_health.value = 100.0
	bar_health.modulate = Color(0.24, 0.88, 0.44)
	bars.add_child(bar_health)

	bar_stamina = ProgressBar.new()
	bar_stamina.custom_minimum_size = Vector2(150, 10)
	bar_stamina.show_percentage = false
	bar_stamina.value = 100.0
	bar_stamina.modulate = Color(0.26, 0.78, 0.98)
	bars.add_child(bar_stamina)

	# Top-Right Utility Buttons + Mission Objective Card
	var tr_box := VBoxContainer.new()
	tr_box.anchor_left = 1.0
	tr_box.anchor_right = 1.0
	tr_box.offset_left = -310
	tr_box.offset_right = -16
	tr_box.offset_top = 14
	tr_box.offset_bottom = 190
	tr_box.add_theme_constant_override("separation", 6)
	_root.add_child(tr_box)

	var top_btns := HBoxContainer.new()
	top_btns.alignment = BoxContainer.ALIGNMENT_END
	top_btns.add_theme_constant_override("separation", 6)
	tr_box.add_child(top_btns)

	var b_miss := Button.new()
	b_miss.text = "Missions"
	b_miss.pressed.connect(func(): AudioManager.play_sfx("ui_click"); missions_pressed.emit())
	top_btns.add_child(b_miss)

	var b_sw := Button.new()
	b_sw.text = "Muqu/Cuto"
	b_sw.pressed.connect(func(): AudioManager.play_sfx("ui_click"); switch_char_pressed.emit())
	top_btns.add_child(b_sw)

	var b_pause := Button.new()
	b_pause.text = "☰"
	b_pause.custom_minimum_size = Vector2(46, 36)
	b_pause.pressed.connect(func(): AudioManager.play_sfx("ui_click"); pause_pressed.emit())
	top_btns.add_child(b_pause)

	var mission_card := PanelContainer.new()
	tr_box.add_child(mission_card)
	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 2)
	mission_card.add_child(mvb)

	lbl_mission_title = Label.new()
	lbl_mission_title.text = "Free Roam"
	lbl_mission_title.add_theme_font_size_override("font_size", 14)
	lbl_mission_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32))
	mvb.add_child(lbl_mission_title)

	lbl_mission_obj = Label.new()
	lbl_mission_obj.text = "Explore Karachi & Islamabad!"
	lbl_mission_obj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_mission_obj.add_theme_font_size_override("font_size", 12)
	mvb.add_child(lbl_mission_obj)

	lbl_mission_meta = Label.new()
	lbl_mission_meta.text = ""
	lbl_mission_meta.add_theme_font_size_override("font_size", 12)
	lbl_mission_meta.add_theme_color_override("font_color", Color(0.42, 0.94, 0.62))
	mvb.add_child(lbl_mission_meta)


func _build_touch_controls() -> void:
	# Left Virtual Analog Joystick Visual
	_joy_visual = Control.new()
	_joy_visual.anchor_top = 1.0
	_joy_visual.anchor_bottom = 1.0
	_joy_visual.offset_left = 30
	_joy_visual.offset_top = -220
	_joy_visual.offset_right = 230
	_joy_visual.offset_bottom = -20
	_joy_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_visual.draw.connect(_draw_joystick)
	_root.add_child(_joy_visual)

	# On-foot action cluster (bottom-right)
	on_foot_controls = Control.new()
	on_foot_controls.set_anchors_preset(Control.PRESET_FULL_RECT)
	on_foot_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(on_foot_controls)

	btn_jump = _make_action_btn("JUMP", Vector2(-110, -110), Vector2(88, 72))
	btn_jump.pressed.connect(func(): if player: player.trigger_jump())
	on_foot_controls.add_child(btn_jump)

	btn_sprint = _make_action_btn("RUN", Vector2(-210, -104), Vector2(86, 62))
	btn_sprint.toggle_mode = true
	btn_sprint.toggled.connect(func(on): _sprint_toggled = on; if player: player.touch_sprint = on)
	on_foot_controls.add_child(btn_sprint)

	btn_interact = _make_action_btn("TALK / USE", Vector2(-235, -190), Vector2(212, 56))
	btn_interact.visible = false
	btn_interact.pressed.connect(func(): AudioManager.play_sfx("ui_click"); interact_pressed.emit())
	on_foot_controls.add_child(btn_interact)

	btn_enter_veh = _make_action_btn("ENTER VEHICLE", Vector2(-235, -256), Vector2(212, 56))
	btn_enter_veh.visible = false
	btn_enter_veh.pressed.connect(func(): AudioManager.play_sfx("ui_click"); vehicle_toggle_pressed.emit())
	on_foot_controls.add_child(btn_enter_veh)

	# Driving controls cluster (hidden until seated in a vehicle!)
	driving_controls = Control.new()
	driving_controls.set_anchors_preset(Control.PRESET_FULL_RECT)
	driving_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	driving_controls.visible = false
	_root.add_child(driving_controls)

	# Left/Right Steering buttons (bottom-left)
	btn_steer_l = Button.new()
	btn_steer_l.text = "◀"
	btn_steer_l.anchor_top = 1.0
	btn_steer_l.anchor_bottom = 1.0
	btn_steer_l.offset_left = 28
	btn_steer_l.offset_top = -126
	btn_steer_l.offset_right = 122
	btn_steer_l.offset_bottom = -32
	btn_steer_l.add_theme_font_size_override("font_size", 28)
	btn_steer_l.button_down.connect(func(): _hold_left = true)
	btn_steer_l.button_up.connect(func(): _hold_left = false)
	driving_controls.add_child(btn_steer_l)

	btn_steer_r = Button.new()
	btn_steer_r.text = "▶"
	btn_steer_r.anchor_top = 1.0
	btn_steer_r.anchor_bottom = 1.0
	btn_steer_r.offset_left = 138
	btn_steer_r.offset_top = -126
	btn_steer_r.offset_right = 232
	btn_steer_r.offset_bottom = -32
	btn_steer_r.add_theme_font_size_override("font_size", 28)
	btn_steer_r.button_down.connect(func(): _hold_right = true)
	btn_steer_r.button_up.connect(func(): _hold_right = false)
	driving_controls.add_child(btn_steer_r)

	# Gas & Brake/Reverse (bottom-right)
	btn_gas = _make_action_btn("GAS", Vector2(-114, -152), Vector2(92, 120))
	btn_gas.button_down.connect(func(): _hold_gas = true)
	btn_gas.button_up.connect(func(): _hold_gas = false)
	driving_controls.add_child(btn_gas)

	btn_brake = _make_action_btn("BRAKE\nREV", Vector2(-218, -124), Vector2(92, 92))
	btn_brake.button_down.connect(func(): _hold_rev = true)
	btn_brake.button_up.connect(func(): _hold_rev = false)
	driving_controls.add_child(btn_brake)

	btn_horn = _make_action_btn("HORN", Vector2(-318, -104), Vector2(88, 66))
	btn_horn.pressed.connect(func(): horn_pressed.emit())
	driving_controls.add_child(btn_horn)

	btn_lights = _make_action_btn("LIGHTS", Vector2(-218, -190), Vector2(92, 52))
	btn_lights.pressed.connect(func(): headlights_pressed.emit())
	driving_controls.add_child(btn_lights)

	btn_exit_veh = _make_action_btn("EXIT", Vector2(-114, -214), Vector2(92, 52))
	btn_exit_veh.pressed.connect(func(): AudioManager.play_sfx("ui_click"); vehicle_toggle_pressed.emit())
	driving_controls.add_child(btn_exit_veh)

	# Vehicle Speedometer & Fuel/HP Panel (bottom-center)
	var dash := PanelContainer.new()
	dash.anchor_left = 0.5
	dash.anchor_right = 0.5
	dash.anchor_top = 1.0
	dash.anchor_bottom = 1.0
	dash.offset_left = -145
	dash.offset_right = 145
	dash.offset_top = -104
	dash.offset_bottom = -16
	driving_controls.add_child(dash)

	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 3)
	dash.add_child(dvb)

	var dr1 := HBoxContainer.new()
	dr1.alignment = BoxContainer.ALIGNMENT_CENTER
	dr1.add_theme_constant_override("separation", 12)
	dvb.add_child(dr1)

	lbl_veh_name = Label.new()
	lbl_veh_name.text = "Toyota Corolla"
	lbl_veh_name.add_theme_font_size_override("font_size", 14)
	lbl_veh_name.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	dr1.add_child(lbl_veh_name)

	lbl_speed = Label.new()
	lbl_speed.text = "0 KM/H"
	lbl_speed.add_theme_font_size_override("font_size", 17)
	lbl_speed.add_theme_color_override("font_color", Color(0.28, 0.96, 0.86))
	dr1.add_child(lbl_speed)

	var dr2 := HBoxContainer.new()
	dr2.alignment = BoxContainer.ALIGNMENT_CENTER
	dr2.add_theme_constant_override("separation", 8)
	dvb.add_child(dr2)

	var fl := Label.new()
	fl.text = "FUEL"
	fl.add_theme_font_size_override("font_size", 11)
	dr2.add_child(fl)

	bar_fuel = ProgressBar.new()
	bar_fuel.custom_minimum_size = Vector2(92, 11)
	bar_fuel.show_percentage = false
	bar_fuel.value = 100.0
	bar_fuel.modulate = Color(0.98, 0.72, 0.16)
	dr2.add_child(bar_fuel)

	var hl := Label.new()
	hl.text = "HP"
	hl.add_theme_font_size_override("font_size", 11)
	dr2.add_child(hl)

	bar_veh_hp = ProgressBar.new()
	bar_veh_hp.custom_minimum_size = Vector2(78, 11)
	bar_veh_hp.show_percentage = false
	bar_veh_hp.value = 100.0
	bar_veh_hp.modulate = Color(0.24, 0.90, 0.44)
	dr2.add_child(bar_veh_hp)


func _make_action_btn(label: String, br_offset: Vector2, sz: Vector2) -> Button:
	var b := Button.new()
	b.text = label
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = br_offset.x
	b.offset_top = br_offset.y
	b.offset_right = br_offset.x + sz.x
	b.offset_bottom = br_offset.y + sz.y
	return b


func _build_toast() -> void:
	toast_panel = PanelContainer.new()
	toast_panel.anchor_left = 0.5
	toast_panel.anchor_right = 0.5
	toast_panel.offset_left = -250
	toast_panel.offset_right = 250
	toast_panel.offset_top = 116
	toast_panel.offset_bottom = 178
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(toast_panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	toast_panel.add_child(vb)

	lbl_toast_title = Label.new()
	lbl_toast_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_toast_title.add_theme_font_size_override("font_size", 16)
	vb.add_child(lbl_toast_title)

	lbl_toast_sub = Label.new()
	lbl_toast_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_toast_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_toast_sub.add_theme_font_size_override("font_size", 13)
	vb.add_child(lbl_toast_sub)


func _build_full_map_overlay() -> void:
	full_map_panel = PanelContainer.new()
	full_map_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	full_map_panel.offset_left = 48
	full_map_panel.offset_top = 34
	full_map_panel.offset_right = -48
	full_map_panel.offset_bottom = -34
	full_map_panel.visible = false
	_root.add_child(full_map_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	full_map_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	var title := Label.new()
	title.text = "CITY MAP — Tap anywhere to set GPS Waypoint • Yellow=Landmarks  Green=Fuel  Orange=Food"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	hdr.add_child(title)

	var close_b := Button.new()
	close_b.text = "Close Map"
	close_b.pressed.connect(toggle_full_map)
	hdr.add_child(close_b)

	full_map_view = MinimapControl.new()
	full_map_view.is_full_map = true
	full_map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	full_map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	full_map_view.waypoint_selected.connect(func(wp: Vector3):
		if mission_manager:
			mission_manager.set_custom_waypoint(wp)
	)
	vb.add_child(full_map_view)

	# Quick Fast-Travel strip to major city landmarks!
	var ft_row := HBoxContainer.new()
	ft_row.name = "FastTravelRow"
	ft_row.add_theme_constant_override("separation", 6)
	vb.add_child(ft_row)


func toggle_full_map() -> void:
	full_map_panel.visible = not full_map_panel.visible
	set_modal_open(full_map_panel.visible)
	if full_map_panel.visible and city_manager != null:
		full_map_view.update_state(player.get_active_position(), player.get_active_yaw())
		_populate_fast_travel_buttons()


func _populate_fast_travel_buttons() -> void:
	var row := full_map_panel.find_child("FastTravelRow", true, false)
	if row == null or city_manager == null:
		return
	for c in row.get_children():
		c.queue_free()
	var lbl := Label.new()
	lbl.text = "Fast Travel:"
	lbl.add_theme_font_size_override("font_size", 13)
	row.add_child(lbl)
	var lms: Array = city_manager.manifest.get("landmarks", [])
	for i in range(mini(6, lms.size())):
		var lm: Dictionary = lms[i]
		var b := Button.new()
		b.text = str(lm["name"]).split("(")[0].strip_edges()
		b.add_theme_font_size_override("font_size", 12)
		var dest := Vector3(float(lm["x"]) + 18.0, city_manager.get_terrain_height(float(lm["x"]) + 18.0, float(lm["z"]) + 18.0) + 0.5, float(lm["z"]) + 18.0)
		b.pressed.connect(func():
			toggle_full_map()
			fast_travel_requested.emit(dest)
		)
		row.add_child(b)


func _refresh_control_layout() -> void:
	var use_joy_drive := (str(GameState.settings.get("steering_mode", "buttons")) == "joystick")
	if player and player.is_driving():
		on_foot_controls.visible = false
		driving_controls.visible = true
		btn_steer_l.visible = not use_joy_drive
		btn_steer_r.visible = not use_joy_drive
		_joy_visual.visible = use_joy_drive
	else:
		on_foot_controls.visible = true
		driving_controls.visible = false
		_joy_visual.visible = true


func show_toast(title: String, subtitle: String = "", color: Color = Color(1.0, 0.86, 0.30)) -> void:
	lbl_toast_title.text = title
	lbl_toast_title.add_theme_color_override("font_color", color)
	lbl_toast_sub.text = subtitle
	toast_panel.visible = true
	_toast_timer = 4.2


func _on_money_changed(amount: int) -> void:
	lbl_money.text = "Rs. %d" % amount


func _on_health_changed(h: float, st: float) -> void:
	bar_health.value = h
	bar_stamina.value = st


func _on_district_changed(dname: String, urdu: String) -> void:
	var city_lbl := "KARACHI" if GameState.current_city == "karachi" else "ISLAMABAD"
	if urdu != "":
		lbl_district.text = "%s • %s (%s)" % [dname.to_upper(), urdu, city_lbl]
	else:
		lbl_district.text = "%s — %s" % [dname.to_upper(), city_lbl]


func _on_mission_updated(info: Dictionary) -> void:
	lbl_mission_title.text = str(info.get("title", "Free Roam"))
	lbl_mission_obj.text = str(info.get("objective", ""))
	var parts: Array[String] = []
	var d := int(info.get("distance", -1))
	if d >= 0:
		parts.append("%dm away" % d)
	var tm := float(info.get("timer", -1.0))
	if tm >= 0.0:
		parts.append("Time: %02d:%02d" % [int(tm / 60.0), int(tm) % 60])
	var rew := int(info.get("reward", 0))
	if rew > 0:
		parts.append("Reward Rs.%d" % rew)
	lbl_mission_meta.text = "  •  ".join(parts)


func set_context_prompts(interact_text: String, vehicle_text: String) -> void:
	if player and player.is_driving():
		btn_interact.visible = false
		btn_enter_veh.visible = false
		return
	btn_interact.visible = (interact_text != "")
	if interact_text != "":
		btn_interact.text = interact_text
	btn_enter_veh.visible = (vehicle_text != "")
	if vehicle_text != "":
		btn_enter_veh.text = vehicle_text


func _draw_joystick() -> void:
	var c := _joy_visual.size * 0.5
	_joy_visual.draw_circle(c, _joy_radius, Color(0.06, 0.14, 0.11, 0.50))
	_joy_visual.draw_arc(c, _joy_radius, 0.0, TAU, 32, Color(0.92, 0.78, 0.34, 0.78), 2.5)
	_joy_visual.draw_circle(c + _joy_knob, 28.0, Color(0.14, 0.56, 0.36, 0.86))
	_joy_visual.draw_arc(c + _joy_knob, 28.0, 0.0, TAU, 24, Color(1.0, 0.90, 0.48, 0.95), 2.0)


func _input(event: InputEvent) -> void:
	if _modal_open or player == null:
		return

	var vp_size := get_viewport().get_visible_rect().size
	var joy_rect := Rect2(0.0, vp_size.y * 0.45, vp_size.x * 0.38, vp_size.y * 0.55)

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _joy_visual.visible and joy_rect.has_point(st.position) and _joy_touch_id == -1:
				_joy_touch_id = st.index
				_joy_center = _joy_visual.global_position + _joy_visual.size * 0.5
				_update_joystick(st.position)
			elif st.position.x > vp_size.x * 0.35 and st.position.y > 110.0 and st.position.y < vp_size.y - 160.0 and _cam_touch_id == -1:
				_cam_touch_id = st.index
		else:
			if st.index == _joy_touch_id:
				_joy_touch_id = -1
				_joy_knob = Vector2.ZERO
				player.touch_move_vec = Vector2.ZERO
				_joy_visual.queue_redraw()
			elif st.index == _cam_touch_id:
				_cam_touch_id = -1

	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _joy_touch_id:
			_update_joystick(sd.position)
		elif sd.index == _cam_touch_id:
			player.add_camera_orbit(sd.relative)

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_mouse_orbiting = mb.pressed
	elif event is InputEventMouseMotion and _mouse_orbiting:
		player.add_camera_orbit((event as InputEventMouseMotion).relative)


func _update_joystick(screen_pos: Vector2) -> void:
	var delta := screen_pos - _joy_center
	if delta.length() > _joy_radius:
		delta = delta.normalized() * _joy_radius
	_joy_knob = delta
	var norm := delta / _joy_radius
	player.touch_move_vec = norm
	_joy_visual.queue_redraw()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_panel.visible = false

	if player == null:
		return

	_refresh_control_layout()

	# Update HUD clock, weather & active character name
	var hr := int(GameState.time_of_day)
	var mn := int((GameState.time_of_day - float(hr)) * 60.0)
	var ampm := "AM" if hr < 12 else "PM"
	var hr12 := hr % 12
	if hr12 == 0:
		hr12 = 12
	var cname := "Muqu" if GameState.current_character == "muqu" else "Cuto"
	lbl_city_meta.text = "%02d:%02d %s • %s • %s" % [hr12, mn, ampm, GameState.weather_mode.capitalize(), cname]

	# Feed driving touch inputs & update speedometer
	if player.is_driving():
		var v := player.current_vehicle
		var th := 0.0
		if _hold_gas:
			th += 1.0
		if _hold_rev:
			th -= 1.0
		v.touch_throttle = th
		if str(GameState.settings.get("steering_mode", "buttons")) == "joystick":
			v.touch_steer = clampf(_joy_knob.x / _joy_radius, -1.0, 1.0)
		else:
			var st := 0.0
			if _hold_right:
				st += 1.0
			if _hold_left:
				st -= 1.0
			v.touch_steer = st

		lbl_veh_name.text = v.get_display_name()
		lbl_speed.text = "%d KM/H" % v.get_speed_kmh()
		bar_fuel.value = v.fuel
		bar_veh_hp.value = v.vehicle_health

	# Update minimap
	minimap.update_state(player.get_active_position(), player.get_active_yaw())
	if full_map_panel.visible:
		full_map_view.update_state(player.get_active_position(), player.get_active_yaw())
