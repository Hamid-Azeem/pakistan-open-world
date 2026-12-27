class_name RandomEventManager
extends Node3D
## Dynamic Open-World Pakistani Random Street Events!
## Spawns spontaneous nearby events while exploring:
## 1. Stranded Motorist ("Bhai, petrol khatam ho gaya!" — assist for +Rs. 600)
## 2. Speed Camera Challenge (blast through the cyan street gate > 65 KM/H for +Rs. 700!)
## 3. Urgent Chai / Express Parcel Drop (reach glowing spot before timer for +Rs. 550!)

var city_manager: CityManager
var active_event: Dictionary = {}
var _event_node: Node3D
var _cooldown: float = 35.0
var _event_timer: float = 0.0


func _ready() -> void:
	_event_node = Node3D.new()
	_event_node.visible = false
	add_child(_event_node)

	var pillar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0; cm.bottom_radius = 2.0; cm.height = 38.0; cm.radial_segments = 12
	pillar.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.86, 0.98, 0.36)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.18, 0.88, 1.0)
	mat.emission_energy_multiplier = 2.2
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pillar.material_override = mat
	pillar.position = Vector3(0, 19.0, 0)
	_event_node.add_child(pillar)


func setup_for_city(p_city_manager: CityManager) -> void:
	city_manager = p_city_manager
	active_event.clear()
	_event_node.visible = false
	_cooldown = 32.0


func update_events(delta: float, player_pos: Vector3, player: PlayerController) -> void:
	if city_manager == null or city_manager.graph_nodes.is_empty():
		return

	if active_event.is_empty():
		_cooldown -= delta
		if _cooldown <= 0.0:
			_spawn_random_event(player_pos)
		return

	_event_timer -= delta
	if _event_timer <= 0.0:
		active_event.clear()
		_event_node.visible = false
		_cooldown = 55.0
		return

	var epos: Vector3 = active_event["pos"]
	var dist := Vector2(player_pos.x - epos.x, player_pos.z - epos.z).length()
	var etype := str(active_event["type"])

	if etype == "speed_trap" and dist < 24.0:
		if player.is_driving() and player.current_vehicle.get_speed_kmh() >= 65:
			_complete_event("Speed Trap Cleared at %d KM/H!" % player.current_vehicle.get_speed_kmh())
	elif etype == "stranded" and dist < 14.0:
		_complete_event("Motorist says: 'Bohat shukriya bhai/baji! Allah aapko khush rakhe!'")
	elif etype == "rush_drop" and dist < 18.0:
		_complete_event("Express Chai & Parcel delivered right on time!")


func _spawn_random_event(player_pos: Vector3) -> void:
	var nodes: Array = city_manager.graph_nodes
	var chosen := Vector3.ZERO
	var found := false
	for _i in range(40):
		var np: Array = nodes[randi() % nodes.size()]
		var p := Vector3(float(np[0]), 0.0, float(np[1]))
		var d := Vector2(p.x - player_pos.x, p.z - player_pos.z).length()
		if d > 85.0 and d < 195.0:
			p.y = city_manager.get_terrain_height(p.x, p.z)
			chosen = p
			found = true
			break
	if not found:
		_cooldown = 25.0
		return

	var kinds := [
		{"type": "stranded", "title": "Random Event: Stranded Motorist!", "sub": "Help a stranded driver at the cyan beacon (+Rs. 600)", "reward": 600},
		{"type": "speed_trap", "title": "Random Event: Street Speed Trap!", "sub": "Pass the cyan gate over 65 KM/H (+Rs. 700)", "reward": 700},
		{"type": "rush_drop", "title": "Random Event: Urgent Chai Drop!", "sub": "Reach the cyan beacon within 60s (+Rs. 550)", "reward": 550},
	]
	active_event = kinds[randi() % kinds.size()].duplicate()
	active_event["pos"] = chosen
	_event_timer = 65.0
	_event_node.global_position = chosen
	_event_node.visible = true
	GameState.show_toast(str(active_event["title"]), str(active_event["sub"]), Color(0.24, 0.88, 0.98))


func _complete_event(msg: String) -> void:
	var rew := int(active_event.get("reward", 500))
	GameState.stats["events_completed"] = int(GameState.stats.get("events_completed", 0)) + 1
	GameState.add_money(rew, msg)
	active_event.clear()
	_event_node.visible = false
	_cooldown = 65.0
	GameState.save_game()
