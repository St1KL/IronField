## main.gd
## Bootstraps the entire game scene:
##   • Builds the test level (ground + cover cubes)
##   • Spawns player soldier, ally soldiers, enemy soldiers
##   • Wires up SquadManager, Camera, UI, PostProcess, MissionManager

extends Node3D

const PostProcessController := preload("res://scripts/systems/postprocess_controller.gd")
const MissionManagerScript  := preload("res://scripts/systems/mission_manager.gd")

# ── Preloaded scenes ───────────────────────────────────────────────────────
const PLAYER_SCENE  := preload("res://scenes/characters/soldier_player.tscn")
const ALLY_SCENE    := preload("res://scenes/characters/soldier_ally.tscn")
const ENEMY_SCENE   := preload("res://scenes/characters/soldier_enemy.tscn")
const BULLET_SCENE  := preload("res://scenes/projectiles/bullet.tscn")

# ── Config ─────────────────────────────────────────────────────────────────
const ALLY_SPAWNS: Array[Vector3] = [
	Vector3( 0,  0,  0),   # player
	Vector3(-2,  0,  1),
	Vector3( 2,  0,  1),
	Vector3(-1,  0, -1),
	Vector3( 1,  0, -1),
]

const ENEMY_SPAWNS: Array[Vector3] = [
	Vector3(-4,  0, 18),
	Vector3( 0,  0, 20),
	Vector3( 4,  0, 18),
	Vector3(-3,  0, 26),
	Vector3( 3,  0, 26),
	Vector3( 0,  0, 30),
]

# ── Node refs ──────────────────────────────────────────────────────────────
@onready var _camera_ctrl: Node3D   = $CameraController
@onready var _ally_root: Node3D     = $AllySoldiers
@onready var _enemy_root: Node3D    = $EnemySoldiers
@onready var _ui: CanvasLayer       = $GameUI

var _postprocess: Node   = null
var _mission_mgr: Node   = null
var _world_env: WorldEnvironment = null

func _ready() -> void:
	_build_world_environment()
	_build_level()
	_spawn_allies()
	_spawn_enemies()
	_wire_squad_manager()
	_wire_postprocess()
	_setup_mission()
	MemorialLog.begin_mission("Брестская крепости")

# ═══════════════════════════════════════════════════════════════════════════
# ENVIRONMENT
# ═══════════════════════════════════════════════════════════════════════════
func _build_world_environment() -> void:
	var we   := WorldEnvironment.new()
	var env  := Environment.new()

	env.background_mode         = Environment.BG_COLOR
	env.background_color        = Color(0.15, 0.16, 0.18)
	env.ambient_light_source    = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color     = Color(0.38, 0.43, 0.52)
	env.ambient_light_energy    = 0.45

	# SSAO
	env.ssao_enabled   = true
	env.ssao_radius    = 0.8
	env.ssao_intensity = 1.5
	env.ssao_power     = 1.8

	# Glow
	env.glow_enabled   = true
	env.glow_bloom     = 0.3
	env.glow_hdr_threshold = 0.9
	env.glow_intensity = 0.5

	# Fog
	env.fog_enabled       = true
	env.fog_density       = 0.003
	env.fog_light_color   = Color(0.5, 0.56, 0.63)

	# Colour grading
	env.adjustment_enabled    = true
	env.adjustment_saturation = 0.82
	env.adjustment_contrast   = 1.08

	we.environment = env
	add_child(we)
	_world_env = we

	# Lights
	var sun     := DirectionalLight3D.new()
	sun.light_color    = Color(1.0, 0.91, 0.69)
	sun.light_energy   = 2.0
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-45, 35, 0)
	add_child(sun)

	var fill    := DirectionalLight3D.new()
	fill.light_color    = Color(0.44, 0.56, 0.71)
	fill.light_energy   = 0.55
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-30, -160, 0)
	add_child(fill)

# ═══════════════════════════════════════════════════════════════════════════
# LEVEL GEOMETRY
# ═══════════════════════════════════════════════════════════════════════════
func _build_level() -> void:
	# Ground — large flat plane
	_make_static_box(
		Vector3(0, -0.1, 15),
		Vector3(50, 0.2, 50),
		Color(0.28, 0.27, 0.22)   # dirt/mud
	)

	# ── Cover objects ──────────────────────────────────────────────────
	# Front cover line (player side)
	_make_cover(Vector3(-4,  0, 5),  Vector3(1.2, 1.0, 0.6), Color(0.45, 0.40, 0.30))  # sandbag pile
	_make_cover(Vector3( 0,  0, 5),  Vector3(1.4, 0.8, 0.6), Color(0.45, 0.40, 0.30))
	_make_cover(Vector3( 4,  0, 5),  Vector3(1.2, 1.0, 0.6), Color(0.45, 0.40, 0.30))

	# Mid cover
	_make_cover(Vector3(-5,  0, 10), Vector3(0.4, 1.2, 3.0), Color(0.50, 0.45, 0.35))  # wall
	_make_cover(Vector3( 5,  0, 10), Vector3(0.4, 1.2, 3.0), Color(0.50, 0.45, 0.35))
	_make_cover(Vector3(-2,  0, 10), Vector3(1.5, 1.0, 0.5), Color(0.38, 0.35, 0.28))
	_make_cover(Vector3( 2,  0, 10), Vector3(1.5, 1.0, 0.5), Color(0.38, 0.35, 0.28))
	_make_cover(Vector3( 0,  0, 12), Vector3(2.0, 0.6, 0.5), Color(0.35, 0.32, 0.25))

	# Ruined wall fragments (atmosphere)
	_make_cover(Vector3(-7,  0, 14), Vector3(3.5, 1.8, 0.4), Color(0.55, 0.50, 0.42))
	_make_cover(Vector3( 7,  0, 14), Vector3(3.5, 1.8, 0.4), Color(0.55, 0.50, 0.42))

	# Enemy-side cover (they hide here)
	_make_cover(Vector3(-3,  0, 22), Vector3(0.5, 1.0, 2.5), Color(0.42, 0.38, 0.28))
	_make_cover(Vector3( 3,  0, 22), Vector3(0.5, 1.0, 2.5), Color(0.42, 0.38, 0.28))
	_make_cover(Vector3( 0,  0, 24), Vector3(2.5, 1.0, 0.5), Color(0.42, 0.38, 0.28))

	# Boundary walls (keep soldiers on the map)
	_make_static_box(Vector3(-26, 1,  15), Vector3(0.5, 4, 50), Color(0.3, 0.28, 0.22))
	_make_static_box(Vector3( 26, 1,  15), Vector3(0.5, 4, 50), Color(0.3, 0.28, 0.22))
	_make_static_box(Vector3(  0, 1, -12), Vector3(52, 4, 0.5), Color(0.3, 0.28, 0.22))
	_make_static_box(Vector3(  0, 1,  42), Vector3(52, 4, 0.5), Color(0.3, 0.28, 0.22))

func _make_cover(pos: Vector3, size: Vector3, color: Color) -> void:
	_make_static_box(pos + Vector3(0, size.y * 0.5, 0), size, color)

func _make_static_box(pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask  = 0

	var mi    := MeshInstance3D.new()
	var mesh  := BoxMesh.new()
	mesh.size = size
	mi.mesh   = mesh
	var mat   := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness    = 0.9
	mat.metallic     = 0.0
	mi.set_surface_override_material(0, mat)

	var col   := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape  = shape

	body.add_child(mi)
	body.add_child(col)
	body.global_position = pos
	add_child(body)

# ═══════════════════════════════════════════════════════════════════════════
# SPAWNING
# ═══════════════════════════════════════════════════════════════════════════
func _spawn_allies() -> void:
	# First spawn is player-controlled
	var player := PLAYER_SCENE.instantiate() as SoldierBase
	player.global_position = ALLY_SPAWNS[0]
	player.soldier_name    = VeteranNames.get_random_name("USSR")
	player.faction         = "USSR"
	# Assign bullet scene
	if player.has_method("_ready"):
		pass
	player.set("bullet_scene", BULLET_SCENE)
	_ally_root.add_child(player)
	SquadManager.register_soldier(player)

	# Remaining allies
	for i in range(1, ALLY_SPAWNS.size()):
		var ally := ALLY_SCENE.instantiate() as SoldierBase
		ally.global_position = ALLY_SPAWNS[i]
		ally.soldier_name    = VeteranNames.get_random_name("USSR")
		ally.faction         = "USSR"
		ally.set("bullet_scene", BULLET_SCENE)
		_ally_root.add_child(ally)
		SquadManager.register_soldier(ally)

	# Randomly mark one ally as a veteran name
	var veteran_data := VeteranNames.get_veteran_entry()
	if not veteran_data.is_empty():
		var random_ally_idx := randi() % _ally_root.get_child_count()
		var lucky := _ally_root.get_child(random_ally_idx) as SoldierBase
		if lucky:
			lucky.soldier_name    = veteran_data.get("name", lucky.soldier_name)
			lucky.is_veteran_name = true

func _spawn_enemies() -> void:
	var names: Array[String] = [
		"Рядовой Мюллер","Ефрейтор Шмидт","Рядовой Браун",
		"Рядовой Вагнер","Рядовой Фишер","Ефрейтор Кох"
	]
	for i in range(ENEMY_SPAWNS.size()):
		var enemy := ENEMY_SCENE.instantiate() as SoldierBase
		enemy.global_position = ENEMY_SPAWNS[i]
		enemy.soldier_name    = names[i % names.size()]
		enemy.faction         = "DE"
		enemy.set("bullet_scene", BULLET_SCENE)

		# Assign patrol points around spawn (square loop)
		var sp := ENEMY_SPAWNS[i]
		if enemy.has_method("set"):
			enemy.patrol_points = [sp, sp + Vector3(3,0,0),
				sp + Vector3(3,0,3), sp + Vector3(0,0,3)]

		_enemy_root.add_child(enemy)

# ═══════════════════════════════════════════════════════════════════════════
# WIRING
# ═══════════════════════════════════════════════════════════════════════════
func _wire_squad_manager() -> void:
	SquadManager.camera_controller = _camera_ctrl
	SquadManager.game_ui           = _ui
	SquadManager.set_initial_active()
	SquadManager.all_soldiers_dead.connect(_on_game_over)

func _on_game_over() -> void:
	_ui.show_memorial("Брестская крепость")

func _wire_postprocess() -> void:
	_postprocess = PostProcessController.new()
	add_child(_postprocess)
	_postprocess.init(_world_env)

func _setup_mission() -> void:
	_mission_mgr = MissionManagerScript.new()
	add_child(_mission_mgr)

	var objs: Array[MissionManagerScript.Objective] = []
	# Objective 1: survive the initial assault (kill half the enemies)
	objs.append(MissionManagerScript.obj_kill_all(
		"enemies",
		"Отбить штурм — уничтожить всех немцев"
	))
	_mission_mgr.start_mission(objs)
	_mission_mgr.objective_updated.connect(
		func(txt: String): _ui.set("_objective_label",
			_ui.get_node_or_null("HUD"))   # UI reads from its own _process
	)
	_mission_mgr.mission_complete.connect(
		func(): _ui.show_memorial("Брестская крепость · Миссия 1 завершена")
	)

# ── Dev keys ───────────────────────────────────────────────────────────────
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_M:
				_ui.show_memorial("Брестская крепость")
			KEY_F1:
				# Toggle debug overlay (print squad state)
				print("=== SQUAD STATE ===")
				for i in range(SquadManager.soldiers.size()):
					var s := SquadManager.soldiers[i]
					print("[%d] %s  HP=%.0f  dead=%s  active=%s" % [
						i, s.soldier_name, s.hp,
						str(s.is_dead),
						str(i == SquadManager.active_index)
					])
