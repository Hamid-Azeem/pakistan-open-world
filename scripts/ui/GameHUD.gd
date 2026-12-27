class_name GameHUD
extends CanvasLayer
## AAA Mobile Open-World HUD v2.0 with TRUE MULTI-TOUCH POINTER TRACKING:
## - Independent per-finger touch ID registry (`_active_pointers[finger_id] -> pad_key`)
##   guaranteeing simultaneous Walk/Run + Camera Orbit + Jump, OR Steer + Gas + Brake + Horn + Camera!
## - Safe-area notch margins, Left-Handed / Right-Handed mirroring, customizable button scale,
##   joystick sensitivity, Haptic feedback, and interactive Drag-to-Reposition HUD Editor!
## - Sleek driving telemetry (Speed KM/H, Gear 1-6/R, RPM bar, Fuel, HP, Camera Mode toggle)
## - City Loading Screen overlay, Inventory trigger, Live OSM Minimap & Full Map!

signal interact_pressed()
signal vehicle_toggle_pressed()
signal horn_pressed()
signal headlights_pressed()
signal camera_cycle_pressed()
signal inventory_pressed()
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
var loading_overlay: ColorRect
var lbl_loading_title: Label
var lbl_loading_tip: Label

# Top AAA HUD elements
var lbl_district: Label
var lbl_city_meta: Label
var lbl_money: Label
var bar_health: ProgressBar
var bar_stamina: ProgressBar
var lbl_mission_title: Label
var lbl_mission_obj: Label
var lbl_mission_meta: Label

# Driving telemetry cluster
var dash_panel: PanelContainer
var lbl_veh_name: Label
var lbl_speed: Label
var lbl_gear: Label
var bar_rpm: ProgressBar
var bar_fuel: ProgressBar
var bar_veh_hp: ProgressBar

# Toast banner
var toast_panel: PanelContainer
var lbl_toast_title: Label
var lbl_toast_sub: Label
var _toast_timer: float = 0.0

# Custom HUD layout editor bar
var edit_layout_bar: PanelContainer
var is_editing_layout: bool = false
var _drag_edit_key: String = ""

# TRUE MULTI-TOUCH PAD SYSTEM (drawn in _touch_layer with independent finger ID tracking!)
var _touch_layer: Control
var _pads: Dictionary = {}            # key -> {rect: Rect2, label: String, color: Color, visible: bool, pressed: bool, is_toggle: bool, active: bool}
var _active_pointers: Dictionary = {} # touch_index (int) -> action_key ("joy" | "cam" | pad_key)

# Analog joystick state
var _joy_center := Vector2(138.0, 565.0)
var _joy_radius := 74.0
var _joy_knob := Vector2.ZERO
var _joy_active: bool = false

# Public hold states (also readable/writable by automated tests!)
var _hold_gas: bool = false
var _hold_rev: bool = false
var _hold_left: bool = false
var _hold_right: bool = false
var _sprint_toggled: bool = false
var _mouse_orbiting: bool = false
var _modal_open: bool = false

var _interact_label: String = ""
var _vehicle_label: String = ""
var _cam_badge: String = "3RD"


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = Localization.ui_theme
	_root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_root)

	_build_touch_layer()
	_build_top_bar()
	_build_minimap()
	_build_driving_dash()
	_build_toast()
	_build_full_map_overlay()
	_build_layout_editor_bar()
	_build_loading_overlay()

	GameState.money_changed.connect(_on_money_changed)
	GameState.health_changed.connect(_on_health_changed)
	GameState.toast_requested.connect(show_toast)
	GameState.settings_changed.connect(_rebuild_pad_geometry)
	get_viewport().size_changed.connect(_rebuild_pad_geometry)

	_on_money_changed(GameState.money_pkr)
	_on_health_changed(GameState.health, GameState.stamina)
	_rebuild_pad_geometry()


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
	player.camera_mode_changed.connect(func(lbl: String):
		_cam_badge = "1ST" if lbl.begins_with("1st") else ("HOOD" if lbl.begins_with("Hood") else "3RD")
		_rebuild_pad_geometry()
	)
	_rebuild_pad_geometry()


func set_modal_open(open: bool) -> void:
	_modal_open = open
	if open:
		_reset_all_touches()


func show_loading_screen(city_id: String, show: bool) -> void:
	if loading_overlay == null:
		return
	loading_overlay.visible = show
	if show:
		var cname := "KARACHI (کراچی)" if city_id == "karachi" else "ISLAMABAD (اسلام آباد)"
		lbl_loading_title.text = "LOADING %s..." % cname
		lbl_loading_tip.text = (
			"Tip: Tap CAM anytime to switch to First-Person Interior Dashboard view!"
			if city_id == "karachi"
			else "Tip: Drive up Margalla Road to Daman-e-Koh for panoramic views of Faisal Mosque & Blue Area!"
		)


func start_layout_customization() -> void:
	is_editing_layout = true
	edit_layout_bar.visible = true
	set_modal_open(false)
	_rebuild_pad_geometry()


func _stop_layout_customization() -> void:
	is_editing_layout = false
	_drag_edit_key = ""
	edit_layout_bar.visible = false
	GameState.save_game()
	_rebuild_pad_geometry()


func _reset_all_touches() -> void:
	_active_pointers.clear()
	_joy_active = false
	_joy_knob = Vector2.ZERO
	_hold_gas = false
	_hold_rev = false
	_hold_left = false
	_hold_right = false
	for k in _pads:
		_pads[k]["pressed"] = false
	if player:
		player.touch_move_vec = Vector2.ZERO
		if player.is_driving():
			player.current_vehicle.touch_throttle = 0.0
			player.current_vehicle.touch_steer = 0.0
	if _touch_layer:
		_touch_layer.queue_redraw()


func _safe_pad() -> Vector2:
	var vp := get_viewport().get_visible_rect().size
	var sa := DisplayServer.get_display_safe_area()
	var left_pad := maxf(14.0, float(sa.position.x) * 0.4)
	var top_pad := maxf(12.0, float(sa.position.y) * 0.4)
	if vp.x < 100.0:
		return Vector2(14.0, 12.0)
	return Vector2(minf(46.0, left_pad), minf(34.0, top_pad))


func _build_touch_layer() -> void:
	_touch_layer = Control.new()
	_touch_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_layer.draw.connect(_draw_multi_touch_pads)
	_root.add_child(_touch_layer)


func _build_minimap() -> void:
	minimap = MinimapControl.new()
	minimap.position = Vector2(18, 16)
	minimap.size = Vector2(176, 176)
	minimap.minimap_tapped.connect(toggle_full_map)
	_root.add_child(minimap)

	var hint := Label.new()
	hint.text = "TAP MAP"
	hint.position = Vector2(24, 172)
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	_root.add_child(hint)


func _build_top_bar() -> void:
	var top_center := PanelContainer.new()
	top_center.anchor_left = 0.5; top_center.anchor_right = 0.5
	top_center.offset_left = -220; top_center.offset_right = 220
	top_center.offset_top = 12; top_center.offset_bottom = 90
	_root.add_child(top_center)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	top_center.add_child(vb)

	lbl_district = Label.new()
	lbl_district.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_district.text = "CLIFTON • KARACHI"
	lbl_district.add_theme_font_size_override("font_size", 15)
	lbl_district.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	vb.add_child(lbl_district)

	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 12)
	vb.add_child(row2)

	lbl_city_meta = Label.new()
	lbl_city_meta.text = "10:30 AM • Clear • Muqu"
	lbl_city_meta.add_theme_font_size_override("font_size", 12)
	row2.add_child(lbl_city_meta)

	lbl_money = Label.new()
	lbl_money.text = "Rs. 3,500"
	lbl_money.add_theme_font_size_override("font_size", 13)
	lbl_money.add_theme_color_override("font_color", Color(0.32, 0.96, 0.54))
	row2.add_child(lbl_money)

	var bars := HBoxContainer.new()
	bars.alignment = BoxContainer.ALIGNMENT_CENTER
	bars.add_theme_constant_override("separation", 8)
	vb.add_child(bars)

	bar_health = ProgressBar.new()
	bar_health.custom_minimum_size = Vector2(148, 9); bar_health.show_percentage = false
	bar_health.value = 100.0; bar_health.modulate = Color(0.24, 0.90, 0.46)
	bars.add_child(bar_health)

	bar_stamina = ProgressBar.new()
	bar_stamina.custom_minimum_size = Vector2(148, 9); bar_stamina.show_percentage = false
	bar_stamina.value = 100.0; bar_stamina.modulate = Color(0.26, 0.78, 0.98)
	bars.add_child(bar_stamina)

	# Top-Right Compact Utility Ribbon + Mission Card
	var tr_box := VBoxContainer.new()
	tr_box.anchor_left = 1.0; tr_box.anchor_right = 1.0
	tr_box.offset_left = -335; tr_box.offset_right = -16
	tr_box.offset_top = 12; tr_box.offset_bottom = 185
	tr_box.add_theme_constant_override("separation", 6)
	_root.add_child(tr_box)

	var top_btns := HBoxContainer.new()
	top_btns.alignment = BoxContainer.ALIGNMENT_END
	top_btns.add_theme_constant_override("separation", 5)
	tr_box.add_child(top_btns)

	for pair in [
		["Bag", func(): inventory_pressed.emit()],
		["Missions", func(): missions_pressed.emit()],
		["Muqu/Cuto", func(): switch_char_pressed.emit()],
		["☰", func(): pause_pressed.emit()],
	]:
		var b := Button.new()
		b.text = str(pair[0])
		b.add_theme_font_size_override("font_size", 13)
		var cb: Callable = pair[1]
		b.pressed.connect(func(): AudioManager.play_sfx("ui_click"); GameState.trigger_haptic(12); cb.call())
		top_btns.add_child(b)

	var mission_card := PanelContainer.new()
	tr_box.add_child(mission_card)
	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 2)
	mission_card.add_child(mvb)

	lbl_mission_title = Label.new()
	lbl_mission_title.text = "Free Roam"
	lbl_mission_title.add_theme_font_size_override("font_size", 13)
	lbl_mission_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32))
	mvb.add_child(lbl_mission_title)

	lbl_mission_obj = Label.new()
	lbl_mission_obj.text = "Explore Karachi & Islamabad!"
	lbl_mission_obj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_mission_obj.add_theme_font_size_override("font_size", 11)
	mvb.add_child(lbl_mission_obj)

	lbl_mission_meta = Label.new()
	lbl_mission_meta.add_theme_font_size_override("font_size", 11)
	lbl_mission_meta.add_theme_color_override("font_color", Color(0.42, 0.94, 0.62))
	mvb.add_child(lbl_mission_meta)


func _build_driving_dash() -> void:
	dash_panel = PanelContainer.new()
	dash_panel.anchor_left = 0.5; dash_panel.anchor_right = 0.5
	dash_panel.anchor_top = 1.0; dash_panel.anchor_bottom = 1.0
	dash_panel.offset_left = -168; dash_panel.offset_right = 168
	dash_panel.offset_top = -114; dash_panel.offset_bottom = -14
	dash_panel.visible = false
	dash_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dash_panel)

	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 3)
	dash_panel.add_child(dvb)

	var dr1 := HBoxContainer.new()
	dr1.alignment = BoxContainer.ALIGNMENT_CENTER
	dr1.add_theme_constant_override("separation", 10)
	dvb.add_child(dr1)

	lbl_veh_name = Label.new()
	lbl_veh_name.text = "Toyota Corolla"
	lbl_veh_name.add_theme_font_size_override("font_size", 13)
	lbl_veh_name.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	dr1.add_child(lbl_veh_name)

	lbl_speed = Label.new()
	lbl_speed.text = "0 KM/H"
	lbl_speed.add_theme_font_size_override("font_size", 18)
	lbl_speed.add_theme_color_override("font_color", Color(0.28, 0.96, 0.86))
	dr1.add_child(lbl_speed)

	lbl_gear = Label.new()
	lbl_gear.text = "[G1]"
	lbl_gear.add_theme_font_size_override("font_size", 14)
	lbl_gear.add_theme_color_override("font_color", Color(1.0, 0.72, 0.24))
	dr1.add_child(lbl_gear)

	bar_rpm = ProgressBar.new()
	bar_rpm.custom_minimum_size = Vector2(280, 8); bar_rpm.show_percentage = false
	bar_rpm.value = 15.0; bar_rpm.modulate = Color(0.98, 0.42, 0.16)
	dvb.add_child(bar_rpm)

	var dr2 := HBoxContainer.new()
	dr2.alignment = BoxContainer.ALIGNMENT_CENTER
	dr2.add_theme_constant_override("separation", 8)
	dvb.add_child(dr2)

	var fl := Label.new(); fl.text = "FUEL"; fl.add_theme_font_size_override("font_size", 10); dr2.add_child(fl)
	bar_fuel = ProgressBar.new(); bar_fuel.custom_minimum_size = Vector2(96, 9); bar_fuel.show_percentage = false
	bar_fuel.value = 100.0; bar_fuel.modulate = Color(0.98, 0.72, 0.16); dr2.add_child(bar_fuel)

	var hl := Label.new(); hl.text = "HP"; hl.add_theme_font_size_override("font_size", 10); dr2.add_child(hl)
	bar_veh_hp = ProgressBar.new(); bar_veh_hp.custom_minimum_size = Vector2(86, 9); bar_veh_hp.show_percentage = false
	bar_veh_hp.value = 100.0; bar_veh_hp.modulate = Color(0.24, 0.90, 0.44); dr2.add_child(bar_veh_hp)


func _build_toast() -> void:
	toast_panel = PanelContainer.new()
	toast_panel.anchor_left = 0.5; toast_panel.anchor_right = 0.5
	toast_panel.offset_left = -250; toast_panel.offset_right = 250
	toast_panel.offset_top = 102; toast_panel.offset_bottom = 162
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(toast_panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	toast_panel.add_child(vb)

	lbl_toast_title = Label.new()
	lbl_toast_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_toast_title.add_theme_font_size_override("font_size", 15)
	vb.add_child(lbl_toast_title)

	lbl_toast_sub = Label.new()
	lbl_toast_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_toast_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_toast_sub.add_theme_font_size_override("font_size", 12)
	vb.add_child(lbl_toast_sub)


func _build_full_map_overlay() -> void:
	full_map_panel = PanelContainer.new()
	full_map_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	full_map_panel.offset_left = 42; full_map_panel.offset_top = 28
	full_map_panel.offset_right = -42; full_map_panel.offset_bottom = -28
	full_map_panel.visible = false
	_root.add_child(full_map_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	full_map_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	var title := Label.new()
	title.text = "INTERACTIVE CITY MAP — Tap anywhere to set A* GPS Route • Yellow=Landmarks  Green=Fuel  Orange=Food"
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

	var ft_row := HBoxContainer.new()
	ft_row.name = "FastTravelRow"
	ft_row.add_theme_constant_override("separation", 6)
	vb.add_child(ft_row)


func _build_layout_editor_bar() -> void:
	edit_layout_bar = PanelContainer.new()
	edit_layout_bar.anchor_left = 0.5; edit_layout_bar.anchor_right = 0.5
	edit_layout_bar.offset_left = -260; edit_layout_bar.offset_right = 260
	edit_layout_bar.offset_top = 104; edit_layout_bar.offset_bottom = 160
	edit_layout_bar.visible = false
	_root.add_child(edit_layout_bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	edit_layout_bar.add_child(hb)

	var lbl := Label.new()
	lbl.text = "DRAG ANY BUTTON PAD TO REPOSITION"
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
	hb.add_child(lbl)

	var b_rst := Button.new()
	b_rst.text = "Reset"
	b_rst.pressed.connect(func():
		GameState.settings["custom_button_offsets"] = {}
		_rebuild_pad_geometry()
	)
	hb.add_child(b_rst)

	var b_done := Button.new()
	b_done.text = "Save Layout"
	b_done.pressed.connect(_stop_layout_customization)
	hb.add_child(b_done)


func _build_loading_overlay() -> void:
	loading_overlay = ColorRect.new()
	loading_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading_overlay.color = Color(0.03, 0.08, 0.06, 0.96)
	loading_overlay.visible = false
	_root.add_child(loading_overlay)

	var vb := VBoxContainer.new()
	vb.anchor_left = 0.5; vb.anchor_right = 0.5; vb.anchor_top = 0.5; vb.anchor_bottom = 0.5
	vb.offset_left = -300; vb.offset_right = 300; vb.offset_top = -60; vb.offset_bottom = 60
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	loading_overlay.add_child(vb)

	lbl_loading_title = Label.new()
	lbl_loading_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_loading_title.add_theme_font_size_override("font_size", 26)
	lbl_loading_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
	vb.add_child(lbl_loading_title)

	lbl_loading_tip = Label.new()
	lbl_loading_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_loading_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_loading_tip.add_theme_font_size_override("font_size", 14)
	vb.add_child(lbl_loading_tip)


func _rebuild_pad_geometry() -> void:
	var vp := get_viewport().get_visible_rect().size
	if vp.x < 100.0:
		vp = Vector2(1280.0, 720.0)
	var sp := _safe_pad()
	var sc := clampf(float(GameState.settings.get("button_scale", 1.0)), 0.8, 1.35)
	var left_hand := bool(GameState.settings.get("left_handed", false))
	var driving := (player != null and player.is_driving())
	var use_joy_drive := (str(GameState.settings.get("steering_mode", "buttons")) == "joystick")
	var custom: Dictionary = GameState.settings.get("custom_button_offsets", {})

	_joy_radius = 70.0 * sc
	var joy_x := (vp.x - sp.x - 115.0 * sc) if left_hand else (sp.x + 115.0 * sc)
	_joy_center = Vector2(joy_x, vp.y - sp.y - 110.0 * sc)

	# Helper to anchor a pad on the action side (Right for right-handed, Left for left-handed!)
	var make_rect := func(key: String, from_action_edge_x: float, from_bot_y: float, w: float, h: float, on_move_side: bool = false) -> Rect2:
		var sw := w * sc
		var sh := h * sc
		var use_left := (left_hand and not on_move_side) or (not left_hand and on_move_side)
		var x := (sp.x + from_action_edge_x * sc) if use_left else (vp.x - sp.x - from_action_edge_x * sc - sw)
		var y := vp.y - sp.y - from_bot_y * sc - sh
		if custom.has(key) and custom[key] is Array and custom[key].size() == 2:
			x += float(custom[key][0])
			y += float(custom[key][1])
		return Rect2(x, y, sw, sh)

	_pads = {
		"jump": {"rect": make_rect.call("jump", 18.0, 22.0, 86.0, 72.0), "label": "JUMP", "color": Color(0.08, 0.42, 0.26), "visible": not driving},
		"sprint": {"rect": make_rect.call("sprint", 116.0, 22.0, 84.0, 62.0), "label": "RUN", "color": Color(0.10, 0.36, 0.48), "visible": not driving, "active": _sprint_toggled},
		"cam": {"rect": make_rect.call("cam", 212.0, 22.0, 74.0, 54.0), "label": "CAM\n" + _cam_badge, "color": Color(0.18, 0.28, 0.38), "visible": true},
		"interact": {"rect": make_rect.call("interact", 18.0, 108.0, 206.0, 52.0), "label": _interact_label, "color": Color(0.76, 0.46, 0.10), "visible": (_interact_label != "" or is_editing_layout)},
		"enter_veh": {"rect": make_rect.call("enter_veh", 18.0, 170.0, 206.0, 52.0), "label": _vehicle_label, "color": Color(0.12, 0.50, 0.34), "visible": (not driving and (_vehicle_label != "" or is_editing_layout))},

		# Driving multi-touch pads
		"steer_l": {"rect": make_rect.call("steer_l", 18.0, 26.0, 94.0, 88.0, true), "label": "◀", "color": Color(0.08, 0.38, 0.24), "visible": driving and not use_joy_drive},
		"steer_r": {"rect": make_rect.call("steer_r", 124.0, 26.0, 94.0, 88.0, true), "label": "▶", "color": Color(0.08, 0.38, 0.24), "visible": driving and not use_joy_drive},
		"gas": {"rect": make_rect.call("gas", 18.0, 22.0, 92.0, 118.0), "label": "GAS", "color": Color(0.08, 0.48, 0.26), "visible": driving},
		"brake": {"rect": make_rect.call("brake", 120.0, 22.0, 88.0, 88.0), "label": "BRAKE\nREV", "color": Color(0.62, 0.16, 0.16), "visible": driving},
		"horn": {"rect": make_rect.call("horn", 218.0, 86.0, 74.0, 56.0), "label": "HORN", "color": Color(0.68, 0.48, 0.10), "visible": driving},
		"lights": {"rect": make_rect.call("lights", 120.0, 120.0, 88.0, 48.0), "label": "LIGHTS", "color": Color(0.18, 0.34, 0.52), "visible": driving},
		"exit_veh": {"rect": make_rect.call("exit_veh", 18.0, 150.0, 92.0, 48.0), "label": "EXIT", "color": Color(0.46, 0.18, 0.18), "visible": driving},
	}
	if dash_panel:
		dash_panel.visible = driving
	if _touch_layer:
		_touch_layer.queue_redraw()


func _draw_multi_touch_pads() -> void:
	var font := Localization.ui_theme.default_font
	var driving := (player != null and player.is_driving())
	var use_joy_drive := (str(GameState.settings.get("steering_mode", "buttons")) == "joystick")

	# Draw Virtual Analog Joystick when on foot (or driving in joystick mode)
	if not driving or use_joy_drive:
		_touch_layer.draw_circle(_joy_center, _joy_radius, Color(0.04, 0.10, 0.08, 0.52))
		_touch_layer.draw_arc(_joy_center, _joy_radius, 0.0, TAU, 36, Color(0.92, 0.78, 0.34, 0.85 if _joy_active else 0.65), 2.5)
		var knob_r := _joy_radius * 0.40
		_touch_layer.draw_circle(_joy_center + _joy_knob, knob_r, Color(0.14, 0.58, 0.36, 0.90))
		_touch_layer.draw_arc(_joy_center + _joy_knob, knob_r, 0.0, TAU, 24, Color(1.0, 0.92, 0.52, 0.95), 2.2)

	# Draw each independent multi-touch button pad!
	for k in _pads:
		var p: Dictionary = _pads[k]
		if not bool(p.get("visible", false)):
			continue
		var r: Rect2 = p["rect"]
		var is_down := bool(p.get("pressed", false)) or bool(p.get("active", false))
		var base_c: Color = p["color"]
		var bg := base_c.lightened(0.22) if is_down else base_c
		bg.a = 0.88 if is_down else 0.72
		_touch_layer.draw_rect(r, bg, true)
		var border_col := Color(1.0, 0.94, 0.55) if (is_down or is_editing_layout) else Color(0.90, 0.76, 0.32, 0.82)
		_touch_layer.draw_rect(r, border_col, false, 2.5 if is_down else 1.8)
		if font != null:
			var lbl := str(p["label"])
			if lbl == "" and is_editing_layout:
				lbl = k.to_upper()
			var lines := lbl.split("\n")
			var fsz := 24 if (k == "steer_l" or k == "steer_r") else (13 if lines.size() > 1 or lbl.length() > 12 else 15)
			var total_h := float(lines.size()) * float(fsz + 2)
			for li in range(lines.size()):
				var ty := r.position.y + (r.size.y - total_h) * 0.5 + float(li + 1) * float(fsz + 2) - 3.0
				_touch_layer.draw_string(font, Vector2(r.position.x + 4.0, ty), lines[li], HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8.0, fsz, Color(0.98, 0.97, 0.92))


func _hit_pad(pos: Vector2) -> String:
	for k in _pads:
		var p: Dictionary = _pads[k]
		if bool(p.get("visible", false)) and (p["rect"] as Rect2).has_point(pos):
			return k
	return ""


func _trigger_pad_down(key: String) -> void:
	if _pads.has(key):
		_pads[key]["pressed"] = true
	GameState.trigger_haptic(14)
	match key:
		"jump":
			if player:
				player.trigger_jump()
		"sprint":
			_sprint_toggled = not _sprint_toggled
			_pads["sprint"]["active"] = _sprint_toggled
			if player:
				player.touch_sprint = _sprint_toggled
		"cam":
			AudioManager.play_sfx("ui_click")
			camera_cycle_pressed.emit()
		"interact":
			AudioManager.play_sfx("ui_click")
			interact_pressed.emit()
		"enter_veh", "exit_veh":
			AudioManager.play_sfx("ui_click")
			vehicle_toggle_pressed.emit()
		"gas":
			_hold_gas = true
		"brake":
			_hold_rev = true
		"steer_l":
			_hold_left = true
		"steer_r":
			_hold_right = true
		"horn":
			horn_pressed.emit()
		"lights":
			AudioManager.play_sfx("ui_click")
			headlights_pressed.emit()
	_touch_layer.queue_redraw()


func _trigger_pad_up(key: String) -> void:
	if _pads.has(key):
		_pads[key]["pressed"] = false
	match key:
		"gas":
			_hold_gas = false
		"brake":
			_hold_rev = false
		"steer_l":
			_hold_left = false
		"steer_r":
			_hold_right = false
	_touch_layer.queue_redraw()


func _input(event: InputEvent) -> void:
	if _modal_open or player == null:
		return

	# Layout Customization Drag Mode!
	if is_editing_layout:
		if event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if st.pressed:
				_drag_edit_key = _hit_pad(st.position)
			else:
				_drag_edit_key = ""
		elif event is InputEventScreenDrag and _drag_edit_key != "":
			var sd := event as InputEventScreenDrag
			var custom: Dictionary = GameState.settings.get("custom_button_offsets", {})
			var cur: Array = custom.get(_drag_edit_key, [0.0, 0.0])
			custom[_drag_edit_key] = [float(cur[0]) + sd.relative.x, float(cur[1]) + sd.relative.y]
			GameState.settings["custom_button_offsets"] = custom
			_rebuild_pad_geometry()
		return

	var vp := get_viewport().get_visible_rect().size
	var driving := player.is_driving()
	var use_joy_drive := (str(GameState.settings.get("steering_mode", "buttons")) == "joystick")
	var joy_enabled := (not driving or use_joy_drive)

	# TRUE INDEPENDENT MULTI-TOUCH POINTER ROUTING (tracks every finger ID separately!)
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		var tid := st.index
		if st.pressed:
			# 1. Check multi-touch action pads first!
			var hit_k := _hit_pad(st.position)
			if hit_k != "":
				_active_pointers[tid] = hit_k
				_trigger_pad_down(hit_k)
				return
			# 2. Check Analog Joystick zone (only if no other finger owns the joystick!)
			if joy_enabled and not _joy_active and st.position.distance_to(_joy_center) <= _joy_radius * 1.65:
				_active_pointers[tid] = "joy"
				_joy_active = true
				_update_joystick(st.position)
				return
			# 3. Otherwise allow free 360-degree camera orbit anywhere in play area (below top HUD bar!)
			if st.position.y > 105.0 and not _active_pointers.values().has("cam"):
				# Avoid stealing taps on minimap top-left
				if not (st.position.x < 205.0 and st.position.y < 205.0):
					_active_pointers[tid] = "cam"
		else:
			if _active_pointers.has(tid):
				var owner := str(_active_pointers[tid])
				_active_pointers.erase(tid)
				if owner == "joy":
					_joy_active = false
					_joy_knob = Vector2.ZERO
					player.touch_move_vec = Vector2.ZERO
					_touch_layer.queue_redraw()
				elif owner == "cam":
					pass
				else:
					_trigger_pad_up(owner)

	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		var tid := sd.index
		if _active_pointers.has(tid):
			var owner := str(_active_pointers[tid])
			if owner == "joy":
				_update_joystick(sd.position)
			elif owner == "cam":
				player.add_camera_orbit(sd.relative)

	# Desktop mouse fallback for playtesting on PC/Linux (ignore Android touch-emulated mouse!)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_mouse_orbiting = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			var hit_k := _hit_pad(mb.position)
			if mb.pressed and hit_k != "":
				_active_pointers[-99] = hit_k
				_trigger_pad_down(hit_k)
			elif not mb.pressed and _active_pointers.has(-99):
				var ok := str(_active_pointers[-99])
				_active_pointers.erase(-99)
				_trigger_pad_up(ok)
	elif event is InputEventMouseMotion and _mouse_orbiting:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		player.add_camera_orbit(mm.relative)


func _update_joystick(screen_pos: Vector2) -> void:
	var sens := clampf(float(GameState.settings.get("joystick_sensitivity", 1.0)), 0.5, 2.0)
	var delta := screen_pos - _joy_center
	if delta.length() > _joy_radius:
		delta = delta.normalized() * _joy_radius
	_joy_knob = delta
	var norm := (delta / _joy_radius) * sens
	if norm.length() > 1.0:
		norm = norm.normalized()
	player.touch_move_vec = norm
	_touch_layer.queue_redraw()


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
	lbl.add_theme_font_size_override("font_size", 12)
	row.add_child(lbl)
	var lms: Array = city_manager.manifest.get("landmarks", [])
	for i in range(mini(6, lms.size())):
		var lm: Dictionary = lms[i]
		var b := Button.new()
		b.text = str(lm["name"]).split("(")[0].strip_edges()
		b.add_theme_font_size_override("font_size", 11)
		var dest := Vector3(float(lm["x"]) + 18.0, city_manager.get_terrain_height(float(lm["x"]) + 18.0, float(lm["z"]) + 18.0) + 0.5, float(lm["z"]) + 18.0)
		b.pressed.connect(func():
			toggle_full_map()
			fast_travel_requested.emit(dest)
		)
		row.add_child(b)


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
	lbl_district.text = "%s • %s (%s)" % [dname.to_upper(), urdu, city_lbl] if urdu != "" else "%s — %s" % [dname.to_upper(), city_lbl]


func _on_mission_updated(info: Dictionary) -> void:
	lbl_mission_title.text = str(info.get("title", "Free Roam"))
	lbl_mission_obj.text = str(info.get("objective", ""))
	var parts: Array[String] = []
	var d := int(info.get("distance", -1))
	if d >= 0:
		parts.append("%dm away" % d)
	var tm := float(info.get("timer", -1.0))
	if tm >= 0.0:
		parts.append("Time %02d:%02d" % [int(tm / 60.0), int(tm) % 60])
	var rew := int(info.get("reward", 0))
	if rew > 0:
		parts.append("Rs.%d" % rew)
	lbl_mission_meta.text = "  •  ".join(parts)


func set_context_prompts(interact_text: String, vehicle_text: String) -> void:
	if interact_text != _interact_label or vehicle_text != _vehicle_label:
		_interact_label = interact_text
		_vehicle_label = vehicle_text
		_rebuild_pad_geometry()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_panel.visible = false

	if player == null:
		return

	var hr := int(GameState.time_of_day)
	var mn := int((GameState.time_of_day - float(hr)) * 60.0)
	var ampm := "AM" if hr < 12 else "PM"
	var hr12 := hr % 12
	if hr12 == 0:
		hr12 = 12
	var cname := "Muqu" if GameState.current_character == "muqu" else "Cuto"
	lbl_city_meta.text = "%02d:%02d %s • %s • %s" % [hr12, mn, ampm, GameState.weather_mode.capitalize(), cname]

	if player.is_driving():
		if not dash_panel.visible:
			_rebuild_pad_geometry()
		var v := player.current_vehicle
		var th := (1.0 if _hold_gas else 0.0) - (1.0 if _hold_rev else 0.0)
		v.touch_throttle = th
		if str(GameState.settings.get("steering_mode", "buttons")) == "joystick":
			v.touch_steer = clampf(_joy_knob.x / maxf(1.0, _joy_radius), -1.0, 1.0)
		else:
			v.touch_steer = (1.0 if _hold_right else 0.0) - (1.0 if _hold_left else 0.0)

		lbl_veh_name.text = v.get_display_name()
		lbl_speed.text = "%d KM/H" % v.get_speed_kmh()
		lbl_gear.text = "[%s]" % v.get_gear_label()
		bar_rpm.value = clampf((v.engine_rpm / 6800.0) * 100.0, 8.0, 100.0)
		bar_fuel.value = v.fuel
		bar_veh_hp.value = v.vehicle_health
	elif dash_panel.visible:
		_rebuild_pad_geometry()

	minimap.update_state(player.get_active_position(), player.get_active_yaw())
	if full_map_panel.visible:
		full_map_view.update_state(player.get_active_position(), player.get_active_yaw())
