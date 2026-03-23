extends Node3D

@export var soldier_scene: PackedScene
@export var enemy_scene: PackedScene
@export var bullet_scene: PackedScene

var _camera: Camera3D = null
var _world_env: WorldEnvironment = null
var _squad_spawn: Node3D = null
var _enemy_spawn: Node3D = null

func _ready() -> void:
	_camera      = get_node_or_null("Camera3D")
	_world_env   = get_node_or_null("WorldEnvironment")
	_squad_spawn = get_node_or_null("SquadSpawnPoints")
	_enemy_spawn = get_node_or_null("EnemySpawnPoints")
	_setup_environment()
	_setup_mission()
	_spawn_squad()
	_spawn_enemies()
	_connect_signals()

func _setup_environment() -> void:
	if not _world_env:
		_world_env = WorldEnvironment.new()
		_world_env.name = "WorldEnvironment"
		add_child(_world_env)
	var env = Environment.new()
	_world_env.environment = env
	_world_env.add_to_group("world_environment")
	PostProcessManager.setup_foxhole_environment(env)
	if not get_node_or_null("Sun"):
		var sun = DirectionalLight3D.new()
		sun.name = "Sun"
		sun.light_color = Color(1.0, 0.91, 0.69)
		sun.light_energy = 2.2
		sun.rotation_degrees = Vector3(-55, 35, 0)
		sun.shadow_enabled = true
		add_child(sun)
	if not get_node_or_null("Fill"):
		var fill = DirectionalLight3D.new()
		fill.name = "Fill"
		fill.light_color = Color(0.44, 0.56, 0.69)
		fill.light_energy = 0.6
		fill.rotation_degrees = Vector3(-30, -145, 0)
		add_child(fill)
	if not get_node_or_null("Ground"):
		var ground = MeshInstance3D.new()
		ground.name = "Ground"
		var mesh = PlaneMesh.new()
		mesh.size = Vector2(100, 100)
		ground.mesh = mesh
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.24, 0.22, 0.13)
		mat.roughness = 0.95
		ground.material_override = mat
		add_child(ground)
		var sb = StaticBody3D.new()
		ground.add_child(sb)
		var col = CollisionShape3D.new()
		var box = BoxShape3D.new()
		box.size = Vector3(100, 0.1, 100)
		col.shape = box
		sb.add_child(col)

func _setup_mission() -> void:
	MissionManager.setup_mission({
		"id": "stalingrad_01",
		"name": "Сталинград — переправа",
		"campaign": 0,
		"objectives": [
			{"id":"reach_cover","description":"Добраться до укрытия"},
			{"id":"eliminate_patrol","description":"Уничтожить патруль"},
		]
	})

func _spawn_squad() -> void:
	if not soldier_scene:
		push_warning("soldier_scene не назначена в инспекторе Main!")
		return
	var positions: Array = []
	if _squad_spawn:
		for sp in _squad_spawn.get_children():
			positions.append(sp.global_position)
	else:
		positions = [Vector3(0,0,0), Vector3(1.5,0,0.5), Vector3(-1.5,0,0.5)]
	var squad_data = [{"name":"Андрей Волков","rank":"Сержант","is_veteran":false}]
	for i in range(2):
		var nd = MemorialManager.get_soldier_name("USSR")
		squad_data.append({"name":nd["name"],"rank":"Рядовой","is_veteran":nd["is_veteran"]})
	var soldiers: Array = []
	for i in range(min(squad_data.size(), positions.size())):
		var s = soldier_scene.instantiate()
		add_child(s)
		s.global_position = positions[i]
		s.soldier_name = squad_data[i]["name"]
		s.soldier_rank = squad_data[i]["rank"]
		s.is_veteran   = squad_data[i]["is_veteran"]
		s.faction      = "USSR"
		if bullet_scene: s.bullet_scene = bullet_scene
		soldiers.append(s)
	SquadManager.init_squad(soldiers)
	# Телепортируем камеру сразу к первому солдату
	if _camera and soldiers.size() > 0:
		_camera.set_target(soldiers[0])
		var tp = soldiers[0].global_position
		_camera.global_position = Vector3(tp.x, 18.0, tp.z + 12.0)

func _spawn_enemies() -> void:
	if not enemy_scene: return
	var positions: Array = []
	if _enemy_spawn:
		for ep in _enemy_spawn.get_children():
			positions.append(ep.global_position)
	else:
		positions = [Vector3(10,0,5), Vector3(12,0,-3), Vector3(8,0,-6)]
	for pos in positions:
		var e = enemy_scene.instantiate()
		add_child(e)
		e.global_position = pos
		if bullet_scene: e.bullet_scene = bullet_scene

func _connect_signals() -> void:
	SquadManager.squad_wiped_out.connect(_on_game_over)
	SquadManager.active_soldier_changed.connect(_on_soldier_changed)
	MissionManager.all_objectives_completed.connect(_on_mission_complete)

func _on_game_over() -> void:
	print("GAME OVER — все солдаты погибли")

func _on_soldier_changed(soldier: Node) -> void:
	if _camera and _camera.has_method("set_target"):
		_camera.set_target(soldier)

func _on_mission_complete() -> void:
	await get_tree().create_timer(2.0).timeout
	var memorial = get_tree().get_first_node_in_group("memorial_screen")
	if memorial: memorial.show_mission_memorial("Сталинград — переправа")

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().paused = !get_tree().paused
