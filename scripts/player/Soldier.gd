extends CharacterBody3D
class_name Soldier

# ═══════════════════════════════════════════════════════
# SOLDIER — игровой персонаж
# Работает с любым мешем (куб, GLB солдат)
# Анимации подключаются автоматически если есть
# ═══════════════════════════════════════════════════════

signal died(soldier: Soldier)
signal health_changed(current: float, max_val: float)
signal ammo_changed(current: int, max_val: int)

# Данные солдата
@export var soldier_name: String = "Рядовой"
@export var soldier_rank: String = "Рядовой"
@export var faction: String = "USSR"
@export var is_veteran: bool = false
@export var missions_survived: int = 0

# Характеристики
@export var max_health: float = 100.0
@export var move_speed: float = 6.0
@export var sprint_speed: float = 10.0
@export var accuracy: float = 0.85
@export var reload_time: float = 2.0
@export var max_ammo: int = 30
@export var bullet_scene: PackedScene

# Состояние
var current_health: float = 100.0
var current_ammo: int = 30
var is_reloading: bool = false
var is_player_controlled: bool = false
var is_prone: bool = false
var is_sprinting: bool = false
var is_dead_flag: bool = false
var is_aiming: bool = false

# Узлы (ищутся автоматически)
var anim_player: AnimationPlayer = null
var gun_pivot: Node3D = null
var muzzle: Node3D = null
var _anim_lib: String = ""

const GRAVITY: float = -20.0
var _gravity_vel: float = 0.0
var _aim_target: Vector3 = Vector3.ZERO

func _ready() -> void:
	current_health = max_health
	current_ammo   = max_ammo
	gun_pivot = get_node_or_null("GunPivot")
	if gun_pivot:
		muzzle = gun_pivot.get_node_or_null("Muzzle")
	anim_player = _find_node_of_type(self, "AnimationPlayer") as AnimationPlayer
	if anim_player:
		for lib in anim_player.get_animation_library_list():
			if lib != "" and lib != "Global":
				_anim_lib = lib
				break

func _find_node_of_type(node: Node, type_name: String) -> Node:
	for child in node.get_children():
		if child.get_class() == type_name:
			return child
		var found = _find_node_of_type(child, type_name)
		if found:
			return found
	return null

func _physics_process(delta: float) -> void:
	if is_dead_flag:
		return
	if not is_on_floor():
		_gravity_vel += GRAVITY * delta
	else:
		_gravity_vel = 0.0
	if is_player_controlled:
		_handle_input()
	velocity.y = _gravity_vel
	move_and_slide()

func _handle_input() -> void:
	# Движение WASD — относительно мирового пространства
	var dir = Vector2.ZERO
	if Input.is_action_pressed("move_up"):    dir.y -= 1
	if Input.is_action_pressed("move_down"):  dir.y += 1
	if Input.is_action_pressed("move_left"):  dir.x -= 1
	if Input.is_action_pressed("move_right"): dir.x += 1
	dir = dir.normalized()

	is_sprinting = Input.is_action_pressed("sprint") and dir.length() > 0
	is_aiming    = Input.is_action_pressed("aim")

	var spd = sprint_speed if is_sprinting else move_speed
	if is_prone:  spd *= 0.4
	if is_aiming: spd *= 0.6

	velocity.x = dir.x * spd
	velocity.z = dir.y * spd

	# Поворот к мыши
	_rotate_to_mouse()

	# Действия
	if Input.is_action_pressed("shoot") and not is_reloading:
		shoot()
	if Input.is_action_just_pressed("reload") and not is_reloading:
		start_reload()
	if Input.is_action_just_pressed("prone"):
		is_prone = !is_prone

	_play_anim(dir)

func _rotate_to_mouse() -> void:
	var cam = get_viewport().get_camera_3d()
	if not cam:
		return
	var mp  = get_viewport().get_mouse_position()
	var ro  = cam.project_ray_origin(mp)
	var rd  = cam.project_ray_normal(mp)
	if rd.y != 0:
		var t = -ro.y / rd.y
		_aim_target = ro + rd * t
	var look = _aim_target - global_position
	look.y = 0
	if look.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(look.x, look.z), 0.2)

func _play_anim(dir: Vector2) -> void:
	if not anim_player:
		return
	var p  = (_anim_lib + "/") if _anim_lib != "" else ""
	var mv = dir.length() > 0.1
	var an: String
	if is_sprinting and mv:
		an = p + "rifle_run"
	elif mv:
		an = p + "walk_with_rifle"
	else:
		an = p + "rifle_idle"
	if anim_player.has_animation(an) and anim_player.current_animation != an:
		anim_player.play(an)

# ── СТРЕЛЬБА ──────────────────────────────────────────

func shoot() -> void:
	if current_ammo <= 0:
		start_reload()
		return
	if not bullet_scene:
		return
	current_ammo -= 1
	emit_signal("ammo_changed", current_ammo, max_ammo)

	var spread = (1.0 - accuracy) * 0.08
	if is_aiming:    spread *= 0.3
	if is_sprinting: spread *= 2.5
	if is_prone:     spread *= 0.4

	var b = bullet_scene.instantiate()
	get_tree().root.add_child(b)
	var sp = muzzle.global_position if muzzle else global_position + Vector3(0, 1, 0)
	b.global_position = sp
	var d = (_aim_target - sp).normalized()
	d.x += randf_range(-spread, spread)
	d.z += randf_range(-spread, spread)
	b.direction  = d.normalized()
	b.shooter    = self
	b.is_enemy_bullet = false

func start_reload() -> void:
	if is_reloading or current_ammo == max_ammo:
		return
	is_reloading = true
	await get_tree().create_timer(reload_time).timeout
	current_ammo = max_ammo
	is_reloading = false
	emit_signal("ammo_changed", current_ammo, max_ammo)

# ── ЗДОРОВЬЕ ──────────────────────────────────────────

func take_damage(amount: float) -> void:
	if is_dead_flag:
		return
	current_health -= amount
	current_health  = max(0.0, current_health)
	emit_signal("health_changed", current_health, max_health)
	if current_health <= 0:
		die()

func die() -> void:
	if is_dead_flag:
		return
	is_dead_flag = true
	velocity      = Vector3.ZERO
	var col = get_node_or_null("CollisionShape3D")
	if col:
		col.set_deferred("disabled", true)
	emit_signal("died", self)
	SquadManager.on_soldier_died(self)

func heal(amount: float) -> void:
	current_health = min(current_health + amount, max_health)
	emit_signal("health_changed", current_health, max_health)

func is_dead() -> bool:
	return is_dead_flag

func set_player_controlled(value: bool) -> void:
	is_player_controlled = value
