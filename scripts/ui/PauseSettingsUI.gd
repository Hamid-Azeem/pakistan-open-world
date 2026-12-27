class_name PauseSettingsUI
extends CanvasLayer
## Pause menu + Settings modal: Offline Save, Switch Muqu <-> Cuto,
## Travel Karachi <-> Islamabad, Graphics/Language/Controls/Time/Weather settings.

signal resumed()
signal city_switch_requested(target_city: String)
signal return_to_menu_requested()
signal spawn_nearby_vehicle_requested()

var _backdrop: ColorRect
var _main_box: VBoxContainer
var _settings_box: VBoxContainer


func _ready() -> void:
	layer = 25
	visible = false

	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.01, 0.04, 0.03, 0.72)
	_backdrop.theme = Localization.ui_theme
	add_child(_backdrop)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -260
	panel.offset_right = 260
	panel.offset_top = -230
	panel.offset_bottom = 230
	_backdrop.add_child(panel)

	var root_vb := VBoxContainer.new()
	panel.add_child(root_vb)

	_main_box = VBoxContainer.new()
	_main_box.add_theme_constant_override("separation", 8)
	root_vb.add_child(_main_box)

	_settings_box = VBoxContainer.new()
	_settings_box.add_theme_constant_override("separation", 8)
	_settings_box.visible = false
	root_vb.add_child(_settings_box)

	_build_pause_menu()
	_build_settings_menu()


func _build_pause_menu() -> void:
	var title := Label.new()
	title.text = "PAKISTAN OPEN WORLD — PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	_main_box.add_child(title)

	_add_btn(_main_box, "▶ Resume Game", func(): close_pause())
	_add_btn(_main_box, "💾 Save Progress Offline", func():
		GameState.save_game()
		GameState.show_toast("Saved!", Localization.t("saved_toast"), Color(0.28, 0.92, 0.48))
		close_pause()
	)
	_add_btn(_main_box, "👤 Switch Character (Muqu ⇄ Cuto)", func():
		GameState.toggle_character()
		close_pause()
	)
	_add_btn(_main_box, "✈ Travel to Other City (Karachi ⇄ Islamabad)", func():
		var target := "islamabad" if GameState.current_city == "karachi" else "karachi"
		close_pause()
		city_switch_requested.emit(target)
	)
	_add_btn(_main_box, "🚗 Deliver My Car Nearby", func():
		close_pause()
		spawn_nearby_vehicle_requested.emit()
	)
	_add_btn(_main_box, "⚙ Settings (Graphics, Language, Weather, Controls)", func():
		_main_box.visible = false
		_settings_box.visible = true
		_refresh_settings_labels()
	)
	_add_btn(_main_box, "🏠 Main Menu", func():
		close_pause()
		return_to_menu_requested.emit()
	)


func _build_settings_menu() -> void:
	var title := Label.new()
	title.text = "SETTINGS & WORLD ENVIRONMENT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	_settings_box.add_child(title)

	var b_lang := _add_btn(_settings_box, "Language: Roman Urdu", func():
		var cur := str(GameState.settings.get("language", "roman_urdu"))
		var nxt := "urdu" if cur == "roman_urdu" else ("english" if cur == "urdu" else "roman_urdu")
		GameState.apply_setting("language", nxt)
		_refresh_settings_labels()
	)
	b_lang.name = "BtnLang"

	var b_gfx := _add_btn(_settings_box, "Graphics Quality: Medium", func():
		var cur := str(GameState.settings.get("graphics_quality", "medium"))
		var nxt := "high" if cur == "medium" else ("low" if cur == "high" else "medium")
		GameState.apply_setting("graphics_quality", nxt)
		_refresh_settings_labels()
	)
	b_gfx.name = "BtnGfx"

	var b_steer := _add_btn(_settings_box, "Driving Steering: Buttons", func():
		var cur := str(GameState.settings.get("steering_mode", "buttons"))
		GameState.apply_setting("steering_mode", "joystick" if cur == "buttons" else "buttons")
		_refresh_settings_labels()
	)
	b_steer.name = "BtnSteer"

	var time_row := HBoxContainer.new()
	time_row.add_theme_constant_override("separation", 6)
	_settings_box.add_child(time_row)
	for pair in [["Morning", 9.5], ["Noon", 13.0], ["Sunset", 18.0], ["Night", 21.5]]:
		var tb := Button.new()
		tb.text = str(pair[0])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var hr := float(pair[1])
		tb.pressed.connect(func():
			AudioManager.play_sfx("ui_click")
			GameState.time_of_day = hr
		)
		time_row.add_child(tb)

	var w_row := HBoxContainer.new()
	w_row.add_theme_constant_override("separation", 6)
	_settings_box.add_child(w_row)
	for wmode in ["clear", "haze", "rain", "mist"]:
		var wb := Button.new()
		wb.text = wmode.capitalize()
		wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var wm: String = str(wmode)
		wb.pressed.connect(func():
			AudioManager.play_sfx("ui_click")
			GameState.weather_mode = wm
		)
		w_row.add_child(wb)

	var b_vol := _add_btn(_settings_box, "Audio: ON (85%)", func():
		var cur := float(GameState.settings.get("sfx_volume", 0.85))
		var nxt := 0.0 if cur > 0.1 else 0.85
		GameState.apply_setting("sfx_volume", nxt)
		GameState.apply_setting("ambient_volume", 0.0 if nxt == 0.0 else 0.65)
		_refresh_settings_labels()
	)
	b_vol.name = "BtnVol"

	_add_btn(_settings_box, "← Back to Pause Menu", func():
		_settings_box.visible = false
		_main_box.visible = true
	)


func _add_btn(parent: VBoxContainer, txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 40)
	b.pressed.connect(func(): AudioManager.play_sfx("ui_click"); cb.call())
	parent.add_child(b)
	return b


func _refresh_settings_labels() -> void:
	var b_lang: Button = _settings_box.get_node_or_null("BtnLang")
	if b_lang:
		var l := str(GameState.settings.get("language", "roman_urdu"))
		b_lang.text = "Dialogue Language: " + ("Roman Urdu" if l == "roman_urdu" else ("اردو (Urdu)" if l == "urdu" else "English"))
	var b_gfx: Button = _settings_box.get_node_or_null("BtnGfx")
	if b_gfx:
		b_gfx.text = "Graphics Quality: " + str(GameState.settings.get("graphics_quality", "medium")).capitalize()
	var b_steer: Button = _settings_box.get_node_or_null("BtnSteer")
	if b_steer:
		b_steer.text = "Driving Controls: " + str(GameState.settings.get("steering_mode", "buttons")).capitalize()
	var b_vol: Button = _settings_box.get_node_or_null("BtnVol")
	if b_vol:
		var v := float(GameState.settings.get("sfx_volume", 0.85))
		b_vol.text = "Game Audio: " + ("ON (%d%%)" % int(v * 100.0) if v > 0.05 else "MUTED")


func open_pause() -> void:
	visible = true
	_main_box.visible = true
	_settings_box.visible = false
	_refresh_settings_labels()


func close_pause() -> void:
	visible = false
	resumed.emit()
