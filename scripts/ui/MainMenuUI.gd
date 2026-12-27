class_name MainMenuUI
extends Node3D
## Live 3D Showcase Main Menu for Pakistan Open World — Karachi & Islamabad.
## Displays live 3D rotating Muqu/Cuto character + iconic Pakistani vehicle +
## landmark silhouette backdrop while selecting City, Character, and Outfit.

var selected_city: String = "karachi"
var selected_char: String = "muqu"

var _stage_pivot: Node3D
var _char_rig: CharacterRig
var _vehicle_holder: Node3D
var _landmark_holder: Node3D
var _btn_karachi: Button
var _btn_islamabad: Button
var _btn_muqu: Button
var _btn_cuto: Button
var _btn_outfit: Button
var _lbl_city_desc: Label
var _lbl_char_desc: Label
var _spin_t: float = 0.0


func _ready() -> void:
	# Support automated playtest / screenshot harness CLI args
	var args := OS.get_cmdline_user_args()
	if args.has("--autotest") or args.has("--capture-shots"):
		if args.has("--capture-shots"):
			_build_3d_stage()
			_build_ui()
			_refresh_preview()
			_run_menu_shot_and_enter_world()
			return
		get_tree().call_deferred("change_scene_to_file", "res://scenes/main/WorldGame.tscn")
		return

	selected_city = GameState.current_city
	selected_char = GameState.current_character

	_build_3d_stage()
	_build_ui()
	_refresh_preview()


func _run_menu_shot_and_enter_world() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	if img != null:
		DirAccess.make_dir_recursive_absolute("res://docs/screenshots")
		img.save_png("res://docs/screenshots/01_main_menu.png")
	get_tree().change_scene_to_file("res://scenes/main/WorldGame.tscn")


func _build_3d_stage() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var smat := ProceduralSkyMaterial.new()
	smat.sky_top_color = Color(0.10, 0.24, 0.38)
	smat.sky_horizon_color = Color(0.95, 0.56, 0.30)
	smat.ground_horizon_color = Color(0.28, 0.22, 0.18)
	smat.ground_bottom_color = Color(0.06, 0.10, 0.09)
	sky.sky_material = smat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, -32, 0)
	sun.light_color = Color(1.0, 0.88, 0.72)
	sun.light_energy = 1.4
	add_child(sun)

	var cam := Camera3D.new()
	cam.position = Vector3(-1.4, 2.0, 6.2)
	cam.fov = 52.0
	cam.current = true
	add_child(cam)
	cam.look_at(Vector3(1.1, 1.25, 0.0), Vector3.UP)

	# Ground terrace
	var floor_mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 12.0
	cyl.bottom_radius = 13.0
	cyl.height = 0.6
	floor_mi.mesh = cyl
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.14, 0.18, 0.17)
	fmat.roughness = 0.7
	floor_mi.material_override = fmat
	floor_mi.position = Vector3(1.6, -0.3, 0.0)
	add_child(floor_mi)

	_stage_pivot = Node3D.new()
	_stage_pivot.position = Vector3(2.2, 0.0, 0.0)
	add_child(_stage_pivot)

	_char_rig = CharacterRig.new()
	_char_rig.position = Vector3(-0.75, 0.0, 1.35)
	_char_rig.rotation_degrees.y = 162.0
	_stage_pivot.add_child(_char_rig)

	_vehicle_holder = Node3D.new()
	_vehicle_holder.position = Vector3(1.55, 0.0, -0.45)
	_vehicle_holder.rotation_degrees.y = 148.0
	_stage_pivot.add_child(_vehicle_holder)

	_landmark_holder = Node3D.new()
	_landmark_holder.position = Vector3(6.8, -1.2, -26.0)
	_landmark_holder.scale = Vector3(0.42, 0.42, 0.42)
	add_child(_landmark_holder)


func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = Localization.ui_theme
	canvas.add_child(root)

	# Left Glass Selection Drawer (clean, mobile-friendly, leaves right half open for 3D showcase!)
	var panel := PanelContainer.new()
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 26
	panel.offset_top = 22
	panel.offset_right = 560
	panel.offset_bottom = -22
	root.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "PAKISTAN OPEN WORLD"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
	vb.add_child(title)

	var urdu_sub := Label.new()
	urdu_sub.text = "کراچی اور اسلام آباد • Karachi & Islamabad (100% Offline)"
	urdu_sub.add_theme_font_size_override("font_size", 14)
	urdu_sub.add_theme_color_override("font_color", Color(0.68, 0.94, 0.78))
	vb.add_child(urdu_sub)

	# City Selector
	var c_lbl := Label.new()
	c_lbl.text = "1. Select City (شہر منتخب کریں)"
	c_lbl.add_theme_font_size_override("font_size", 15)
	c_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	vb.add_child(c_lbl)

	var c_row := HBoxContainer.new()
	c_row.add_theme_constant_override("separation", 10)
	vb.add_child(c_row)

	_btn_karachi = Button.new()
	_btn_karachi.text = "🌊 KARACHI (کراچی)"
	_btn_karachi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_karachi.custom_minimum_size = Vector2(0, 46)
	_btn_karachi.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		selected_city = "karachi"
		_refresh_preview()
	)
	c_row.add_child(_btn_karachi)

	_btn_islamabad = Button.new()
	_btn_islamabad.text = "⛰ ISLAMABAD (اسلام آباد)"
	_btn_islamabad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_islamabad.custom_minimum_size = Vector2(0, 46)
	_btn_islamabad.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		selected_city = "islamabad"
		_refresh_preview()
	)
	c_row.add_child(_btn_islamabad)

	_lbl_city_desc = Label.new()
	_lbl_city_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_city_desc.add_theme_font_size_override("font_size", 12)
	vb.add_child(_lbl_city_desc)

	# Character Selector
	var ch_lbl := Label.new()
	ch_lbl.text = "2. Select Playable Character (کردار منتخب کریں)"
	ch_lbl.add_theme_font_size_override("font_size", 15)
	ch_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	vb.add_child(ch_lbl)

	var ch_row := HBoxContainer.new()
	ch_row.add_theme_constant_override("separation", 10)
	vb.add_child(ch_row)

	_btn_muqu = Button.new()
	_btn_muqu.text = "👨 MUQU (Male)"
	_btn_muqu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_muqu.custom_minimum_size = Vector2(0, 46)
	_btn_muqu.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		selected_char = "muqu"
		_refresh_preview()
	)
	ch_row.add_child(_btn_muqu)

	_btn_cuto = Button.new()
	_btn_cuto.text = "👩 CUTO (Female)"
	_btn_cuto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_cuto.custom_minimum_size = Vector2(0, 46)
	_btn_cuto.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		selected_char = "cuto"
		_refresh_preview()
	)
	ch_row.add_child(_btn_cuto)

	_lbl_char_desc = Label.new()
	_lbl_char_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_char_desc.add_theme_font_size_override("font_size", 12)
	vb.add_child(_lbl_char_desc)

	_btn_outfit = Button.new()
	_btn_outfit.text = "👕 Cycle Starter Outfit"
	_btn_outfit.custom_minimum_size = Vector2(0, 40)
	_btn_outfit.pressed.connect(_cycle_outfit)
	vb.add_child(_btn_outfit)

	# Spacer
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp)

	# Continue Saved Game button (if local offline save exists)
	if GameState.has_save_file():
		var b_cont := Button.new()
		b_cont.text = "▶ CONTINUE SAVED GAME (%s • %s • Rs.%d)" % [
			GameState.current_city.capitalize(),
			GameState.current_character.capitalize(),
			GameState.money_pkr,
		]
		b_cont.custom_minimum_size = Vector2(0, 50)
		b_cont.pressed.connect(func():
			AudioManager.play_sfx("mission_start")
			get_tree().change_scene_to_file("res://scenes/main/WorldGame.tscn")
		)
		vb.add_child(b_cont)

	# Start Exploring button (uses chosen City & Muqu/Cuto!)
	var b_play := Button.new()
	b_play.text = "🚀 PLAY SELECTED CITY & CHARACTER"
	b_play.custom_minimum_size = Vector2(0, 54)
	b_play.add_theme_font_size_override("font_size", 18)
	b_play.pressed.connect(func():
		AudioManager.play_sfx("mission_start")
		GameState.current_city = selected_city
		GameState.current_character = selected_char
		GameState.save_game()
		get_tree().change_scene_to_file("res://scenes/main/WorldGame.tscn")
	)
	vb.add_child(b_play)

	var foot := Label.new()
	foot.text = "Real OpenStreetMap Data • 14 Pakistani Vehicles • Offline Save • Roman Urdu / اردو / EN"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_font_size_override("font_size", 11)
	foot.add_theme_color_override("font_color", Color(0.74, 0.84, 0.78))
	vb.add_child(foot)


func _cycle_outfit() -> void:
	AudioManager.play_sfx("ui_click")
	var unlocked: Array = GameState.outfits_unlocked.get(selected_char, [])
	if unlocked.is_empty():
		return
	var cur := GameState.get_equipped_outfit(selected_char)
	var idx := unlocked.find(cur)
	var nxt := str(unlocked[(idx + 1) % unlocked.size()])
	GameState.equip_outfit(selected_char, nxt)
	_refresh_preview()


func _refresh_preview() -> void:
	# Highlight active buttons
	_btn_karachi.modulate = Color(1.15, 1.15, 0.75) if selected_city == "karachi" else Color(0.75, 0.80, 0.78)
	_btn_islamabad.modulate = Color(1.15, 1.15, 0.75) if selected_city == "islamabad" else Color(0.75, 0.80, 0.78)
	_btn_muqu.modulate = Color(1.15, 1.15, 0.75) if selected_char == "muqu" else Color(0.75, 0.80, 0.78)
	_btn_cuto.modulate = Color(1.15, 1.15, 0.75) if selected_char == "cuto" else Color(0.75, 0.80, 0.78)

	if selected_city == "karachi":
		_lbl_city_desc.text = "Clifton • DHA • Saddar • Gulshan-e-Iqbal • Bahadurabad • Shahrah-e-Faisal • Burns Road • Mazar-e-Quaid • Sea View • Port Grand"
	else:
		_lbl_city_desc.text = "Sectors F-6 to F-11 • Blue Area • G-9 to G-11 • Faisal Mosque • Daman-e-Koh (Margalla Hills) • Pakistan Monument • Centaurus Mall • Constitution Ave"

	var oid := GameState.get_equipped_outfit(selected_char)
	if selected_char == "muqu":
		_lbl_char_desc.text = "Muqu — Modern Pakistani explorer. Quick on foot, ready for street races, biryani runs & city missions. Outfit: %s" % oid
	else:
		_lbl_char_desc.text = "Cuto — Culturally styled modern Pakistani adventurer. Explore landmarks, drive across sectors & complete storylines. Outfit: %s" % oid

	# Update live 3D Character Rig!
	if _char_rig:
		_char_rig.build_character(selected_char, oid)
		_char_rig.trigger_interact_wave()

	# Update live 3D Showcase Vehicle!
	if _vehicle_holder:
		for c in _vehicle_holder.get_children():
			c.queue_free()
		var vid := "rickshaw" if selected_city == "karachi" else "toyota_fortuner"
		var sp := VehicleCatalog.get_spec(vid)
		var col: Color = sp["colors"][0]
		var built := VehicleMeshBuilder.build_vehicle_mesh(sp, col)
		_vehicle_holder.add_child(built["visual_root"])

	# Update live 3D Background Landmark!
	if _landmark_holder:
		for c in _landmark_holder.get_children():
			c.queue_free()
		var dummy_lm := {
			"id": "menu_bg",
			"name": "Mazar-e-Quaid" if selected_city == "karachi" else "Faisal Mosque",
			"urdu": "مزارِ قائد" if selected_city == "karachi" else "فیصل مسجد",
			"type": "mazar_e_quaid" if selected_city == "karachi" else "faisal_mosque",
			"x": 0.0, "y": 0.0, "z": 0.0, "yaw": 0.0,
		}
		_landmark_holder.add_child(LandmarkBuilder.build_landmark(dummy_lm))


func _process(delta: float) -> void:
	_spin_t += delta
	if _char_rig:
		_char_rig.update_animation(delta, 0.0, false, false, "")
	if _stage_pivot:
		_stage_pivot.rotation.y = sin(_spin_t * 0.45) * 0.25
