class_name PauseSettingsUI
extends CanvasLayer
## AAA Pause & Settings Suite v2.0:
## - Main Pause: Resume, Offline Save, Switch Muqu/Cuto, Travel Karachi/Islamabad, Garage/Deliver Car
## - Graphics Tab: 5 Presets (Low / Medium / High / Ultra / Extreme) + individual toggles
##   (Shadows, Clouds, Bloom, Fog, MSAA, Render Scale, Street Physics Props)
## - Controls Tab: Left-Handed Layout, Driving Mode, Joystick Sensitivity, Camera Sensitivity,
##   Button Size Scale, Haptic Feedback, and Interactive Drag-to-Reposition HUD Editor!
## - World & Audio Tab: Language (Roman Urdu / Urdu / English), Time of Day, Weather, Audio!

signal resumed()
signal city_switch_requested(target_city: String)
signal return_to_menu_requested()
signal spawn_nearby_vehicle_requested()
signal customize_hud_requested()

var _backdrop: ColorRect
var _main_box: VBoxContainer
var _gfx_box: VBoxContainer
var _ctrl_box: VBoxContainer
var _world_box: VBoxContainer


func _ready() -> void:
	layer = 25
	visible = false

	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.01, 0.04, 0.03, 0.76)
	_backdrop.theme = Localization.ui_theme
	add_child(_backdrop)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5; panel.anchor_right = 0.5
	panel.anchor_top = 0.5; panel.anchor_bottom = 0.5
	panel.offset_left = -310; panel.offset_right = 310
	panel.offset_top = -250; panel.offset_bottom = 250
	_backdrop.add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(root_vb)

	_main_box = VBoxContainer.new(); _main_box.add_theme_constant_override("separation", 8); root_vb.add_child(_main_box)
	_gfx_box = VBoxContainer.new(); _gfx_box.add_theme_constant_override("separation", 7); _gfx_box.visible = false; root_vb.add_child(_gfx_box)
	_ctrl_box = VBoxContainer.new(); _ctrl_box.add_theme_constant_override("separation", 7); _ctrl_box.visible = false; root_vb.add_child(_ctrl_box)
	_world_box = VBoxContainer.new(); _world_box.add_theme_constant_override("separation", 7); _world_box.visible = false; root_vb.add_child(_world_box)

	_build_pause_menu()
	_build_graphics_tab()
	_build_controls_tab()
	_build_world_tab()


func _show_tab(target: VBoxContainer) -> void:
	for b in [_main_box, _gfx_box, _ctrl_box, _world_box]:
		b.visible = (b == target)
	_refresh_labels()


func _build_pause_menu() -> void:
	_add_header(_main_box, "PAKISTAN OPEN WORLD — PAUSED")
	_add_btn(_main_box, "▶ Resume Game", func(): close_pause())
	_add_btn(_main_box, "💾 Save Progress Offline", func():
		GameState.save_game()
		GameState.show_toast("Saved!", Localization.t("saved_toast"), Color(0.28, 0.92, 0.48))
		close_pause()
	)
	_add_btn(_main_box, "👤 Switch Character (Muqu ⇄ Cuto)", func(): GameState.toggle_character(); close_pause())
	_add_btn(_main_box, "✈ Travel Between Cities (Karachi ⇄ Islamabad)", func():
		var target := "islamabad" if GameState.current_city == "karachi" else "karachi"
		close_pause()
		city_switch_requested.emit(target)
	)
	_add_btn(_main_box, "🚗 Deliver Unlocked Vehicle Nearby", func(): close_pause(); spawn_nearby_vehicle_requested.emit())
	_add_btn(_main_box, "🎨 Graphics Quality (Low → Extreme + Custom)", func(): _show_tab(_gfx_box))
	_add_btn(_main_box, "🎮 Multi-Touch Controls & Layout Customizer", func(): _show_tab(_ctrl_box))
	_add_btn(_main_box, "🌦 World, Weather, Language & Audio", func(): _show_tab(_world_box))
	_add_btn(_main_box, "🏠 Main Menu", func(): close_pause(); return_to_menu_requested.emit())


func _build_graphics_tab() -> void:
	_add_header(_gfx_box, "GRAPHICS PRESETS & CUSTOM TUNING")

	var row_p := HBoxContainer.new()
	row_p.add_theme_constant_override("separation", 5)
	_gfx_box.add_child(row_p)
	for preset in ["low", "medium", "high", "ultra", "extreme"]:
		var pb := Button.new()
		pb.text = str(preset).capitalize()
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pname: String = str(preset)
		pb.pressed.connect(func():
			AudioManager.play_sfx("ui_click")
			GameState.apply_graphics_preset(pname)
			_refresh_labels()
		)
		row_p.add_child(pb)

	_add_btn(_gfx_box, "Preset: High", func(): pass).name = "LblPreset"
	_add_btn(_gfx_box, "Dynamic Shadows: ON", func():
		GameState.apply_setting("shadows_enabled", not bool(GameState.settings.get("shadows_enabled", true)))
		_refresh_labels()
	).name = "BtnShadows"
	_add_btn(_gfx_box, "3D Dynamic Clouds: ON", func():
		GameState.apply_setting("clouds_enabled", not bool(GameState.settings.get("clouds_enabled", true)))
		_refresh_labels()
	).name = "BtnClouds"
	_add_btn(_gfx_box, "HDR Bloom & ACES Glow: ON", func():
		GameState.apply_setting("bloom_enabled", not bool(GameState.settings.get("bloom_enabled", true)))
		_refresh_labels()
	).name = "BtnBloom"
	_add_btn(_gfx_box, "Anti-Aliasing MSAA: 2x", func():
		var cur := int(GameState.settings.get("msaa_level", 1))
		GameState.apply_setting("msaa_level", (cur + 1) % 3)
		_refresh_labels()
	).name = "BtnMsaa"
	_add_btn(_gfx_box, "Render Resolution Scale: 100%", func():
		var cur := float(GameState.settings.get("render_scale", 1.0))
		var nxt := 0.75 if cur >= 0.99 else (0.88 if cur < 0.80 else 1.0)
		GameState.apply_setting("render_scale", nxt)
		_refresh_labels()
	).name = "BtnScale"
	_add_btn(_gfx_box, "← Back to Pause", func(): _show_tab(_main_box))


func _build_controls_tab() -> void:
	_add_header(_ctrl_box, "MULTI-TOUCH CONTROLS & CUSTOMIZATION")

	_add_btn(_ctrl_box, "✋ Drag & Reposition HUD Buttons Live", func():
		visible = false
		customize_hud_requested.emit()
	)
	_add_btn(_ctrl_box, "Handedness: Right-Handed", func():
		GameState.apply_setting("left_handed", not bool(GameState.settings.get("left_handed", false)))
		_refresh_labels()
	).name = "BtnHand"
	_add_btn(_ctrl_box, "Driving Steering: Buttons", func():
		var cur := str(GameState.settings.get("steering_mode", "buttons"))
		GameState.apply_setting("steering_mode", "joystick" if cur == "buttons" else "buttons")
		_refresh_labels()
	).name = "BtnSteer"
	_add_btn(_ctrl_box, "Button Size Scale: 100%", func():
		var cur := float(GameState.settings.get("button_scale", 1.0))
		var nxt := 0.85 if cur > 1.25 else snappedf(cur + 0.15, 0.05)
		GameState.apply_setting("button_scale", nxt)
		_refresh_labels()
	).name = "BtnSize"
	_add_btn(_ctrl_box, "Joystick Sensitivity: 1.0x", func():
		var cur := float(GameState.settings.get("joystick_sensitivity", 1.0))
		var nxt := 0.7 if cur > 1.55 else snappedf(cur + 0.3, 0.1)
		GameState.apply_setting("joystick_sensitivity", nxt)
		_refresh_labels()
	).name = "BtnJoySens"
	_add_btn(_ctrl_box, "Camera Sensitivity: 1.0x", func():
		var cur := float(GameState.settings.get("camera_sensitivity", 1.0))
		var nxt := 0.6 if cur > 1.55 else snappedf(cur + 0.3, 0.1)
		GameState.apply_setting("camera_sensitivity", nxt)
		_refresh_labels()
	).name = "BtnCamSens"
	_add_btn(_ctrl_box, "Haptic Vibration Feedback: ON", func():
		GameState.apply_setting("haptics_enabled", not bool(GameState.settings.get("haptics_enabled", true)))
		_refresh_labels()
	).name = "BtnHaptics"
	_add_btn(_ctrl_box, "← Back to Pause", func(): _show_tab(_main_box))


func _build_world_tab() -> void:
	_add_header(_world_box, "WORLD, WEATHER, LANGUAGE & AUDIO")

	_add_btn(_world_box, "Dialogue Language: Roman Urdu", func():
		var cur := str(GameState.settings.get("language", "roman_urdu"))
		var nxt := "urdu" if cur == "roman_urdu" else ("english" if cur == "urdu" else "roman_urdu")
		GameState.apply_setting("language", nxt)
		_refresh_labels()
	).name = "BtnLang"

	var time_row := HBoxContainer.new()
	time_row.add_theme_constant_override("separation", 6)
	_world_box.add_child(time_row)
	for pair in [["Dawn", 6.5], ["Noon", 12.5], ["Sunset", 17.8], ["Night", 21.5]]:
		var tb := Button.new()
		tb.text = str(pair[0])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var hr: float = float(pair[1])
		tb.pressed.connect(func(): AudioManager.play_sfx("ui_click"); GameState.time_of_day = hr)
		time_row.add_child(tb)

	var w_row := HBoxContainer.new()
	w_row.add_theme_constant_override("separation", 6)
	_world_box.add_child(w_row)
	for wmode in ["clear", "haze", "rain", "mist"]:
		var wb := Button.new()
		wb.text = str(wmode).capitalize()
		wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var wm: String = str(wmode)
		wb.pressed.connect(func(): AudioManager.play_sfx("ui_click"); GameState.weather_mode = wm)
		w_row.add_child(wb)

	_add_btn(_world_box, "Game Audio: ON (85%)", func():
		var cur := float(GameState.settings.get("sfx_volume", 0.85))
		var nxt := 0.0 if cur > 0.1 else 0.85
		GameState.apply_setting("sfx_volume", nxt)
		GameState.apply_setting("ambient_volume", 0.0 if nxt == 0.0 else 0.65)
		_refresh_labels()
	).name = "BtnVol"

	_add_btn(_world_box, "← Back to Pause", func(): _show_tab(_main_box))


func _add_header(parent: VBoxContainer, txt: String) -> void:
	var title := Label.new()
	title.text = txt
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	parent.add_child(title)


func _add_btn(parent: VBoxContainer, txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 38)
	b.pressed.connect(func(): AudioManager.play_sfx("ui_click"); GameState.trigger_haptic(12); cb.call())
	parent.add_child(b)
	return b


func _set_btn(box: VBoxContainer, node_name: String, txt: String) -> void:
	var b: Button = box.get_node_or_null(node_name)
	if b:
		b.text = txt


func _refresh_labels() -> void:
	var s := GameState.settings
	_set_btn(_gfx_box, "LblPreset", "Active Preset: %s (View Radius %d chunks)" % [str(s.get("graphics_quality", "high")).to_upper(), GameState.get_chunk_radius()])
	_set_btn(_gfx_box, "BtnShadows", "Dynamic Shadows: %s" % ("ON" if bool(s.get("shadows_enabled", true)) else "OFF"))
	_set_btn(_gfx_box, "BtnClouds", "3D Dynamic Clouds: %s" % ("ON" if bool(s.get("clouds_enabled", true)) else "OFF"))
	_set_btn(_gfx_box, "BtnBloom", "HDR Bloom & ACES Glow: %s" % ("ON" if bool(s.get("bloom_enabled", true)) else "OFF"))
	var ms := int(s.get("msaa_level", 1))
	_set_btn(_gfx_box, "BtnMsaa", "Anti-Aliasing MSAA: %s" % ("OFF" if ms == 0 else ("2x" if ms == 1 else "4x")))
	_set_btn(_gfx_box, "BtnScale", "Render Resolution Scale: %d%%" % int(round(float(s.get("render_scale", 1.0)) * 100.0)))

	_set_btn(_ctrl_box, "BtnHand", "Layout: %s" % ("Left-Handed" if bool(s.get("left_handed", false)) else "Right-Handed"))
	_set_btn(_ctrl_box, "BtnSteer", "Driving Steering: %s" % str(s.get("steering_mode", "buttons")).capitalize())
	_set_btn(_ctrl_box, "BtnSize", "Button Size Scale: %d%%" % int(round(float(s.get("button_scale", 1.0)) * 100.0)))
	_set_btn(_ctrl_box, "BtnJoySens", "Joystick Sensitivity: %.1fx" % float(s.get("joystick_sensitivity", 1.0)))
	_set_btn(_ctrl_box, "BtnCamSens", "Camera Sensitivity: %.1fx" % float(s.get("camera_sensitivity", 1.0)))
	_set_btn(_ctrl_box, "BtnHaptics", "Haptic Vibration Feedback: %s" % ("ON" if bool(s.get("haptics_enabled", true)) else "OFF"))

	var l := str(s.get("language", "roman_urdu"))
	_set_btn(_world_box, "BtnLang", "Dialogue Language: %s" % ("Roman Urdu" if l == "roman_urdu" else ("اردو (Urdu)" if l == "urdu" else "English")))
	var v := float(s.get("sfx_volume", 0.85))
	_set_btn(_world_box, "BtnVol", "Game Audio: %s" % ("ON (%d%%)" % int(v * 100.0) if v > 0.05 else "MUTED"))


func open_pause() -> void:
	visible = true
	_show_tab(_main_box)


func close_pause() -> void:
	visible = false
	resumed.emit()
