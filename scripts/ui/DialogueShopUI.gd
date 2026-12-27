class_name DialogueShopUI
extends CanvasLayer
## Interactive AAA Modals v2.0:
## - NPC Conversations (Roman Urdu / Urdu / English + personality & replies)
## - Pakistani Restaurants & Chai Dhabas (Eat now OR Pack into Inventory!)
## - PSO Petrol Stations & Auto Care (Refuel, Repair, Buy Emergency Fuel Can / Repair Kit)
## - Shopping Malls & Boutiques (Customizable Outfits for Muqu & Cuto)
## - Pakistani Motors Showroom (All 16 Vehicles incl. Bedford Truck & Rescue 1122!)
## - Player Inventory Bag (Consume food/chai or repair/refuel vehicle anywhere!)
## - Mission Board + Taxi & Food Delivery Job Launcher!

signal modal_closed()
signal spawn_vehicle_requested(veh_id: String)
signal mission_selected(mission: Dictionary)
signal taxi_job_requested()
signal delivery_job_requested()
signal inventory_item_used(item_id: String)

var _backdrop: ColorRect
var _panel: PanelContainer
var _title_lbl: Label
var _subtitle_lbl: Label
var _content_box: VBoxContainer
var _footer_box: HBoxContainer
var _current_npc_data: Dictionary = {}


func _ready() -> void:
	layer = 20
	visible = false

	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.01, 0.04, 0.03, 0.66)
	_backdrop.theme = Localization.ui_theme
	add_child(_backdrop)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5; _panel.anchor_right = 0.5
	_panel.anchor_top = 0.5; _panel.anchor_bottom = 0.5
	_panel.offset_left = -350; _panel.offset_right = 350
	_panel.offset_top = -245; _panel.offset_bottom = 245
	_backdrop.add_child(_panel)

	var main_vb := VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 10)
	_panel.add_child(main_vb)

	var hdr := HBoxContainer.new()
	main_vb.add_child(hdr)

	var tbox := VBoxContainer.new()
	tbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(tbox)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	tbox.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.add_theme_font_size_override("font_size", 13)
	_subtitle_lbl.add_theme_color_override("font_color", Color(0.76, 0.90, 0.82))
	tbox.add_child(_subtitle_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(44, 38)
	close_btn.pressed.connect(close_modal)
	hdr.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_vb.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_content_box)

	_footer_box = HBoxContainer.new()
	_footer_box.alignment = BoxContainer.ALIGNMENT_END
	_footer_box.add_theme_constant_override("separation", 8)
	main_vb.add_child(_footer_box)


func _clear_modal(title: String, subtitle: String) -> void:
	_title_lbl.text = title
	_subtitle_lbl.text = subtitle
	for c in _content_box.get_children():
		c.queue_free()
	for c in _footer_box.get_children():
		c.queue_free()
	visible = true


func close_modal() -> void:
	AudioManager.play_sfx("ui_click")
	visible = false
	modal_closed.emit()


func open_inventory() -> void:
	var cname := "Muqu" if GameState.current_character == "muqu" else "Cuto"
	_clear_modal("%s's Inventory Bag" % cname, "PKR Balance: Rs. %d • Health: %d%% • Stamina: %d%%" % [GameState.money_pkr, int(GameState.health), int(GameState.stamina)])
	var any_items := false
	for item_id in GameState.INVENTORY_META:
		var qty := int(GameState.inventory.get(item_id, 0))
		if qty <= 0:
			continue
		any_items = true
		var meta: Dictionary = GameState.INVENTORY_META[item_id]
		var row := HBoxContainer.new()
		_content_box.add_child(row)
		var lbl := Label.new()
		lbl.text = "%s (x%d)\n%s" % [str(meta["name"]), qty, str(meta["desc"])]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 14)
		row.add_child(lbl)
		var b := Button.new()
		b.text = "Use"
		var iid: String = str(item_id)
		b.pressed.connect(func():
			inventory_item_used.emit(iid)
			open_inventory()
		)
		row.add_child(b)

	if not any_items:
		var empty := Label.new()
		empty.text = "Your bag is empty! Visit Pakistani restaurants or PSO petrol pumps to stock up on Biryani, Chai, Fuel Cans, and Repair Kits."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_content_box.add_child(empty)


func open_npc_dialogue(npc_info: Dictionary) -> void:
	_current_npc_data = npc_info
	var npc_name := str(npc_info.get("name", "Local"))
	var role := str(npc_info.get("role", "civilian")).capitalize()
	var pers := str(npc_info.get("personality", "friendly")).capitalize()
	_clear_modal(npc_name, "Pakistani Local • %s (%s) • Lang: %s" % [role, pers, GameState.settings["language"]])

	var raw: Dictionary = npc_info.get("raw", {})
	var quote := Label.new()
	quote.text = "\"%s\"" % Localization.pick_text(raw)
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote.add_theme_font_size_override("font_size", 18)
	quote.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90))
	_content_box.add_child(quote)

	if raw.has("urdu") and str(GameState.settings["language"]) != "urdu":
		var u_lbl := Label.new()
		u_lbl.text = str(raw["urdu"])
		u_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		u_lbl.add_theme_font_size_override("font_size", 18)
		u_lbl.add_theme_color_override("font_color", Color(0.74, 0.95, 0.80))
		_content_box.add_child(u_lbl)

	var b1 := Button.new()
	b1.text = "Walaikum Assalam! Shehar ka kya haal hai? (Ask Local Tip)"
	b1.pressed.connect(func():
		var tip := DialogueData.get_ambient(GameState.current_city)
		quote.text = "\"%s\"" % Localization.pick_text(tip)
		AudioManager.play_sfx("interact")
	)
	_content_box.add_child(b1)

	var b2 := Button.new()
	b2.text = "Kahin jana hai? Main drop kar doon? (Start Taxi Ride)"
	b2.pressed.connect(func(): close_modal(); taxi_job_requested.emit())
	_content_box.add_child(b2)

	var b_lang := Button.new()
	b_lang.text = "Switch Language (Roman Urdu / اردو / English)"
	b_lang.pressed.connect(func():
		var cur := str(GameState.settings.get("language", "roman_urdu"))
		var nxt := "urdu" if cur == "roman_urdu" else ("english" if cur == "urdu" else "roman_urdu")
		GameState.apply_setting("language", nxt)
		open_npc_dialogue(_current_npc_data)
	)
	_footer_box.add_child(b_lang)

	var b_bye := Button.new()
	b_bye.text = "Allah Hafiz"
	b_bye.pressed.connect(close_modal)
	_footer_box.add_child(b_bye)


func open_restaurant(act: Dictionary) -> void:
	_clear_modal(str(act.get("name", "Pakistani Dhaba")), "Khush Amdeed! Eat here OR Pack into Bag • Balance: Rs. %d" % GameState.money_pkr)
	for iid in ["biryani", "quetta_chai", "bun_kabab", "karahi", "lassi"]:
		var meta: Dictionary = GameState.INVENTORY_META[iid]
		var pr := int(meta["price"])
		var row := HBoxContainer.new()
		_content_box.add_child(row)
		var l := Label.new()
		l.text = "%s — Rs.%d\n%s" % [str(meta["name"]), pr, str(meta["desc"])]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_font_size_override("font_size", 13)
		row.add_child(l)
		var b_eat := Button.new()
		b_eat.text = "Eat Now"
		var item_key: String = str(iid)
		b_eat.pressed.connect(func():
			if GameState.spend_money(pr):
				GameState.modify_health(float(meta["hp"]))
				GameState.modify_stamina(float(meta["stam"]))
				GameState.stats["meals_eaten"] = int(GameState.stats.get("meals_eaten", 0)) + 1
				GameState.show_toast("Mazaydaar!", "Enjoyed %s!" % str(meta["name"]), Color(0.28, 0.90, 0.46))
				GameState.save_game()
				open_restaurant(act)
		)
		row.add_child(b_eat)
		var b_pack := Button.new()
		b_pack.text = "Pack"
		b_pack.pressed.connect(func():
			if GameState.spend_money(pr):
				GameState.add_inventory_item(item_key, 1)
				GameState.show_toast("Packed in Bag!", "%s added to Inventory" % str(meta["name"]), Color(0.32, 0.86, 0.96))
				GameState.save_game()
				open_restaurant(act)
		)
		row.add_child(b_pack)

	var deliv := Button.new()
	deliv.text = "Take Tez Food Delivery Job (+Rs. 950)"
	deliv.pressed.connect(func(): close_modal(); delivery_job_requested.emit())
	_footer_box.add_child(deliv)


func open_petrol_station(act: Dictionary, vehicle: VehicleController) -> void:
	var sub := "PSO PakFuel & Auto Care • Balance: Rs. %d" % GameState.money_pkr
	if vehicle != null:
		sub += " • %s (Fuel: %d%% | HP: %d%%)" % [vehicle.get_display_name(), int(vehicle.fuel), int(vehicle.vehicle_health)]
	_clear_modal(str(act.get("name", "Petrol Station")), sub)

	if vehicle != null:
		var b_full := Button.new()
		b_full.text = "⛽ Full Tank Petrol Refuel — Rs. 300"
		b_full.pressed.connect(func():
			if GameState.spend_money(300):
				vehicle.refuel_full()
				GameState.stats["refuels"] = int(GameState.stats.get("refuels", 0)) + 1
				GameState.show_toast("Tank Full!", "Fuel 100% — Safe travels!", Color(0.24, 0.92, 0.46))
				GameState.save_game()
				open_petrol_station(act, vehicle)
		)
		_content_box.add_child(b_full)

		var b_rep := Button.new()
		b_rep.text = "🔧 Complete Mechanic Repair & Dent Fix — Rs. 400"
		b_rep.pressed.connect(func():
			if GameState.spend_money(400):
				vehicle.repair_full()
				GameState.show_toast("Vehicle Repaired!", "%s restored to 100%%!" % vehicle.get_display_name(), Color(0.26, 0.86, 0.98))
				GameState.save_game()
				open_petrol_station(act, vehicle)
		)
		_content_box.add_child(b_rep)

	var b_can := Button.new()
	b_can.text = "🛢 Buy Emergency Petrol Can (for Bag) — Rs. 320"
	b_can.pressed.connect(func():
		if GameState.spend_money(320):
			GameState.add_inventory_item("fuel_can", 1)
			GameState.show_toast("Item Purchased", "Emergency Petrol Can added to Inventory!", Color(0.32, 0.90, 0.56))
			open_petrol_station(act, vehicle)
	)
	_content_box.add_child(b_can)

	var b_kit := Button.new()
	b_kit.text = "🧰 Buy Mechanic Repair Kit (for Bag) — Rs. 450"
	b_kit.pressed.connect(func():
		if GameState.spend_money(450):
			GameState.add_inventory_item("repair_kit", 1)
			GameState.show_toast("Item Purchased", "Mechanic Repair Kit added to Inventory!", Color(0.32, 0.90, 0.56))
			open_petrol_station(act, vehicle)
	)
	_content_box.add_child(b_kit)


func open_boutique(act: Dictionary) -> void:
	var cid := GameState.current_character
	var cname := "Muqu" if cid == "muqu" else "Cuto"
	_clear_modal(str(act.get("name", "Pakistani Boutique")), "Customize %s's Outfits • Balance: Rs. %d" % [cname, GameState.money_pkr])
	var outfits: Array = CharacterRig.OUTFIT_CATALOG.get(cid, [])
	var eq := GameState.get_equipped_outfit(cid)
	for o in outfits:
		var oid := str(o["id"])
		var unlocked := GameState.is_outfit_unlocked(cid, oid)
		var price := int(o.get("price", 0))
		var row := HBoxContainer.new()
		_content_box.add_child(row)
		var l := Label.new()
		l.text = str(o["name"]) + ("  [EQUIPPED]" if eq == oid else "")
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var b := Button.new()
		if eq == oid:
			b.text = "Wearing"; b.disabled = true
		elif unlocked:
			b.text = "Wear"
			b.pressed.connect(func():
				GameState.equip_outfit(cid, oid)
				GameState.show_toast("Outfit Equipped!", str(o["name"]), Color(0.95, 0.82, 0.32))
				open_boutique(act)
			)
		else:
			b.text = "Buy Rs.%d" % price
			b.pressed.connect(func():
				if GameState.spend_money(price):
					GameState.unlock_outfit(cid, oid)
					GameState.show_toast("New Outfit Unlocked!", str(o["name"]), Color(0.32, 0.94, 0.56))
					open_boutique(act)
			)
		row.add_child(b)


func open_showroom(act: Dictionary) -> void:
	_clear_modal(str(act.get("name", "Pakistani Motors Showroom")), "All 16 Mechanically Distinct Pakistani Vehicles • Balance: Rs. %d" % GameState.money_pkr)
	for vid in VehicleCatalog.ORDERED_IDS:
		var sp := VehicleCatalog.get_spec(vid)
		var owned := GameState.vehicles_unlocked.has(vid) or int(sp["price"]) == 0
		var row := HBoxContainer.new()
		_content_box.add_child(row)
		var l := Label.new()
		var kmh := int(float(sp["top_speed"]) * 3.6)
		l.text = "%s (%s)\n%d km/h • %d-Speed • %d kg" % [str(sp["name"]), str(sp["urdu"]), kmh, int(sp["gears"]), int(sp["mass"])]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_font_size_override("font_size", 13)
		row.add_child(l)
		var b := Button.new()
		if owned:
			b.text = "Drive Now"
			b.pressed.connect(func(): close_modal(); spawn_vehicle_requested.emit(vid))
		else:
			var pr := int(sp["price"])
			b.text = "Buy Rs.%d" % pr
			b.pressed.connect(func():
				if GameState.spend_money(pr):
					GameState.unlock_vehicle(vid)
					close_modal()
					spawn_vehicle_requested.emit(vid)
			)
		row.add_child(b)


func open_mission_board(city_id: String, active_id: String) -> void:
	var cname := "Karachi" if city_id == "karachi" else "Islamabad"
	var found_lm: int = GameState.discovered_landmarks.get(city_id, []).size()
	var found_st: int = GameState.collected_stars.get(city_id, []).size()
	_clear_modal("%s Mission Board" % cname, "Landmarks: %d/10 • Heritage Stars: %d/10 • Completed: %d" % [found_lm, found_st, GameState.completed_missions.size()])

	var jobs_row := HBoxContainer.new()
	jobs_row.add_theme_constant_override("separation", 10)
	_content_box.add_child(jobs_row)

	var b_taxi := Button.new()
	b_taxi.text = "🚕 Start Taxi / Rickshaw Job"
	b_taxi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_taxi.pressed.connect(func(): close_modal(); taxi_job_requested.emit())
	jobs_row.add_child(b_taxi)

	var b_del := Button.new()
	b_del.text = "🍛 Start Tez Food Delivery"
	b_del.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_del.pressed.connect(func(): close_modal(); delivery_job_requested.emit())
	jobs_row.add_child(b_del)

	for m in MissionData.get_missions_for_city(city_id):
		var mid := str(m["id"])
		var done := GameState.completed_missions.has(mid)
		var is_act := (active_id == mid)
		var card := PanelContainer.new()
		_content_box.add_child(card)
		var hb := HBoxContainer.new()
		card.add_child(hb)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(vb)

		var tl := Label.new()
		tl.text = "[%s] %s — Rs. %d %s" % [str(m["category"]), str(m["title"]), int(m["reward_pkr"]), "✓ DONE" if done else ("(ACTIVE)" if is_act else "")]
		tl.add_theme_font_size_override("font_size", 14)
		tl.add_theme_color_override("font_color", Color(0.36, 0.94, 0.56) if done else Color(1.0, 0.88, 0.36))
		vb.add_child(tl)

		var dl := Label.new()
		dl.text = str(m["desc"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 12)
		vb.add_child(dl)

		var sb := Button.new()
		sb.text = "Replay" if done else ("Active" if is_act else "Start")
		sb.disabled = is_act
		var m_copy: Dictionary = m
		sb.pressed.connect(func(): close_modal(); mission_selected.emit(m_copy))
		hb.add_child(sb)
