extends Node3D

# ═══════════════════════════════════════════════════════
# MAIN — тестовая сцена
# Солдаты на кубах, враги, камера, освещение
# ═══════════════════════════════════════════════════════

@export var soldier_scene: PackedScene
@export var enemy_scene: PackedScene
@export var bullet_scene: PackedScene

var _camera: IronfieldCamera = null

func _ready() -> void:
	# Найти камеру по типу — не зависим от имени узла
	for child in get_children():
		if child is IronfieldCamera:
			_camera = child
			break
	if not _camera:
		for child in get_children():
			if child is Camera3D:
				_camera = child as IronfieldCamera
				break

	_setup_world()
	_setup_mission()
	_spawn_squad()
	_spawn_enemies()
	_connect_signals()

func _setup_world() -> void:
	# WorldEnvironment
	var we = get_node_or_null("WorldEnvironment")
	if we:
		var env = Environment.new()
		we.environment = env
		we.add_to_group("world_environment")
		PostProcessManager.setup_foxhole_environment(env)

	# Свет если нет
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

	# Земля если нет
	if not get_node_or_null("Ground"):
		var gnd = MeshInstance3D.new()
		gnd.name = "Ground"
		var pm = PlaneMesh.new()
		pm.size = Vector2(100, 100)
		gnd.mesh = pm
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.22, 0.20, 0.12)
		mat.roughness = 0.95
		gnd.material_override = mat
		add_child(gnd)
		var sb = StaticBody3D.new()
		gnd.add_child(sb)
		var cs = CollisionShape3D.new()
		var bx = BoxShape3D.new()
		bx.size = Vector3(100, 0.1, 100)
		cs.shape = bx
		sb.add_child(cs)

	# Несколько укрытий из кубов
	_spawn_cover()

func _spawn_cover() -> void:
	var covers = [
		[Vector3(5, 0.5, 3),  Vector3(3, 1, 0.5)],
		[Vector3(-4, 0.5, -3), Vector3(0.5, 1, 2)],
		[Vector3(8, 0.5, -5),  Vector3(2, 1, 0.5)],
		[Vector3(-7, 0.5, 4),  Vector3(3, 1, 0.5)],
	]
	for c in covers:
		var mesh = MeshInstance3D.new()
		var bm   = BoxMesh.new()
		bm.size  = c[1]
		mesh.mesh = bm
		var mat  = StandardMaterial3D.new()
		mat.albedo_color = Color(0.4, 0.35, 0.25)
		mat.roughness    = 0.9
		mesh.material_override = mat
		mesh.position = c[0]
		add_child(mesh)
		var sb = StaticBody3D.new()
		mesh.add_child(sb)
		var cs = CollisionShape3D.new()
		var bx = BoxShape3D.new()
		bx.size = c[1]
		cs.shape = bx
		sb.add_child(cs)

func _setup_mission() -> void:
	MissionManager.setup_mission({
		"id": "stalingrad_01",
		"name": "Сталинград — переправа",
		"campaign": 0,
		"objectives": [
			{"id":"reach_cover",      "description":"Добраться до укрытия"},
			{"id":"eliminate_patrol", "description":"Уничтожить патруль"},
		]
	})

func _spawn_squad() -> void:
	if not soldier_scene:
		push_warning("soldier_scene не назначена!")
		return
	var positions = [Vector3(0,0,0), Vector3(1.5,0,1), Vector3(-1.5,0,1)]
	var names = [
		{"name":"Андрей Волков","rank":"Сержант","veteran":false},
	]
	for _i in range(2):
		var nd = MemorialManager.get_soldier_name("USSR")
		names.append({"name":nd["name"],"rank":"Рядовой","veteran":nd["is_veteran"]})

	var soldiers: Array = []
	for i in range(min(names.size(), positions.size())):
		var s = soldier_scene.instantiate()
		add_child(s)
		s.global_position = positions[i]
		s.soldier_name = names[i]["name"]
		s.soldier_rank = names[i]["rank"]
		s.is_veteran   = names[i]["veteran"]
		s.faction      = "USSR"
		if bullet_scene:
			s.bullet_scene = bullet_scene
		soldiers.append(s)

	SquadManager.init_squad(soldiers)

	if _camera and soldiers.size() > 0:
		_camera.set_target(soldiers[0])

func _spawn_enemies() -> void:
	if not enemy_scene:
		return
	var positions = [Vector3(12,0,4), Vector3(14,0,-2), Vector3(10,0,-6), Vector3(16,0,0)]
	for pos in positions:
		var e = enemy_scene.instantiate()
		add_child(e)
		e.global_position = pos
		if bullet_scene:
			e.bullet_scene = bullet_scene

func _connect_signals() -> void:
	SquadManager.squad_wiped_out.connect(_on_game_over)
	SquadManager.active_soldier_changed.connect(_on_soldier_changed)
	MissionManager.all_objectives_completed.connect(_on_mission_complete)

func _on_game_over() -> void:
	print("GAME OVER")

func _on_soldier_changed(soldier: Node) -> void:
	if _camera:
		_camera.set_target(soldier)

func _on_mission_complete() -> void:
	await get_tree().create_timer(2.0).timeout
	print("MISSION COMPLETE")

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().paused = !get_tree().paused
