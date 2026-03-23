extends CharacterBody3D
class_name Soldier

signal died(soldier: Soldier)
signal health_changed(current: float, max_val: float)
signal ammo_changed(current: int, max_val: int)

@export var soldier_name: String = "Рядовой"
@export var soldier_rank: String = "Рядовой"
@export var faction: String = "USSR"
@export var is_veteran: bool = false
@export var missions_survived: int = 0
@export var max_health: float = 100.0
@export var move_speed: float = 5.0
@export var sprint_speed: float = 8.5
@export var accuracy: float = 0.85
@export var reload_time: float = 2.0
@export var max_ammo: int = 30
@export var bullet_scene: PackedScene

var current_ammo: int = 30
var is_reloading: bool = false
var current_health: float = 100.0
var is_player_controlled: bool = false
var is_prone: bool = false
var is_sprinting: bool = false
var is_dead_flag: bool = false
var is_aiming: bool = false

var mesh: Node3D = null
var anim_player: AnimationPlayer = null
var gun_pivot: Node3D = null
var muzzle: Node3D = null
var collision: CollisionShape3D = null
var nav_agent: NavigationAgent3D = null

const GRAVITY: float = -20.0
var _gravity_vel: float = 0.0
var _aim_target: Vector3 = Vector3.ZERO

# Имя библиотеки анимаций (определяется автоматически)
var _anim_lib: String = ""

func _ready() -> void:
	current_health = max_health
	current_ammo   = max_ammo
	collision = get_node_or_null("CollisionShape3D")
	nav_agent = get_node_or_null("NavigationAgent3D")
	gun_pivot = get_node_or_null("GunPivot")
	if gun_pivot:
		muzzle = gun_pivot.get_node_or_null("Muzzle")
	anim_player = _find_animation_player(self)
	# Найти имя библиотеки анимаций автоматически
	if anim_player:
		for lib_name in anim_player.get_animation_library_list():
			if lib_name != "" and lib_name != "Global":
				_anim_lib = lib_name
				break
	_apply_experience_bonuses()

func _find_animation_player(node: Node) -> AnimationPlayer:
	for child in node.get_children():
		if child is AnimationPlayer:
			return child
		var found = _find_animation_player(child)
		if found:
			return found
	return null

func _apply_experience_bonuses() -> void:
	match missions_survived:
		0:
			accuracy    = 0.70
			reload_time = 2.5
		1, 2:
			accuracy    = 0.85
			reload_time = 2.0
		_:
			accuracy    = 0.95
			reload_time = 1.5

func _physics_process(delta: float) -> void:
	if is_dead_flag: return
	if not is_on_floor():
		_gravity_vel += GRAVITY * delta
	else:
		_gravity_vel = 0.0
	if is_player_controlled:
		_handle_player_input(delta)
	velocity.y = _gravity_vel
	move_and_slide()

func _handle_player_input(_delta: float) -> void:
	var input_dir = Vector2.ZERO
	if Input.is_action_pressed("move_up"):    input_dir.y -= 1
	if Input.is_action_pressed("move_down"):  input_dir.y += 1
	if Input.is_action_pressed("move_left"):  input_dir.x -= 1
	if Input.is_action_pressed("move_right"): input_dir.x += 1
	input_dir = input_dir.normalized()
	is_sprinting = Input.is_action_pressed("sprint") and input_dir.length() > 0
	is_aiming    = Input.is_action_pressed("aim")
	var speed = sprint_speed if is_sprinting else move_speed
	if is_prone:  speed *= 0.4
	if is_aiming: speed *= 0.6
	velocity.x = input_dir.x * speed
	velocity.z = input_dir.y * speed
	_rotate_to_mouse()
	if Input.is_action_pressed("shoot") and not is_reloading:
		shoot()
	if Input.is_action_just_pressed("reload") and not is_reloading:
		start_reload()
	if Input.is_action_just_pressed("prone"):
		toggle_prone()
	_update_animation(input_dir)

func _rotate_to_mouse() -> void:
	var camera = get_viewport().get_camera_3d()
	if not camera: return
	var mouse_pos  = get_viewport().get_mouse_position()
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_dir    = camera.project_ray_normal(mouse_pos)
	if ray_dir.y != 0:
		var t = -ray_origin.y / ray_dir.y
		_aim_target = ray_origin + ray_dir * t
	var look_dir = _aim_target - global_position
	look_dir.y = 0
	if look_dir.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(look_dir.x, look_dir.z), 0.25)

func _update_animation(input_dir: Vector2) -> void:
	if not anim_player: return
	var prefix = (_anim_lib + "/") if _anim_lib != "" else ""
	var moving = input_dir.length() > 0.1
	var anim_name: String
	if is_prone:
		anim_name = prefix + "prone_death"
	elif is_sprinting and moving:
		anim_name = prefix + "rifle_run"
	elif moving:
		anim_name = prefix + "walk_with_rifle"
	else:
		anim_name = prefix + "rifle_idle"
	if anim_player.has_animation(anim_name):
		if anim_player.current_animation != anim_name:
			anim_player.play(anim_name)

func shoot() -> void:
	if current_ammo <= 0:
		start_reload()
		return
	if not bullet_scene: return
	current_ammo -= 1
	emit_signal("ammo_changed", current_ammo, max_ammo)
	var spread = (1.0 - accuracy) * 0.1
	if is_aiming:    spread *= 0.3
	if is_sprinting: spread *= 2.0
	if is_prone:     spread *= 0.5
	var bullet = bullet_scene.instantiate()
	get_tree().root.add_child(bullet)
	var spawn_pos = muzzle.global_position if muzzle else global_position + Vector3(0, 1, 0)
	bullet.global_position = spawn_pos
	var dir = (_aim_target - spawn_pos).normalized()
	dir.x += randf_range(-spread, spread)
	dir.z += randf_range(-spread, spread)
	bullet.direction = dir.normalized()
	bullet.shooter   = self

func start_reload() -> void:
	if is_reloading or current_ammo == max_ammo: return
	is_reloading = true
	if anim_player:
		var prefix = (_anim_lib + "/") if _anim_lib != "" else ""
		var anim = prefix + "rifle_idle"
		if anim_player.has_animation(anim):
			anim_player.play(anim)
	await get_tree().create_timer(reload_time).timeout
	current_ammo = max_ammo
	is_reloading = false
	emit_signal("ammo_changed", current_ammo, max_ammo)

func take_damage(amount: float) -> void:
	if is_dead_flag: return
	current_health -= amount
	emit_signal("health_changed", current_health, max_health)
	if current_health <= 0:
		die()
	else:
		if anim_player:
			var prefix = (_anim_lib + "/") if _anim_lib != "" else ""
			var anim = prefix + "hit_reaction"
			if anim_player.has_animation(anim):
				anim_player.play(anim)

func die() -> void:
	if is_dead_flag: return
	is_dead_flag = true
	if anim_player:
		var prefix = (_anim_lib + "/") if _anim_lib != "" else ""
		var anim = prefix + "Death_From_Front_Headshot"
		if not anim_player.has_animation(anim):
			anim = prefix + "prone_death"
		if anim_player.has_animation(anim):
			anim_player.play(anim)
	if collision:
		collision.set_deferred("disabled", true)
	emit_signal("died", self)
	if has_node("/root/SquadManager"):
		get_node("/root/SquadManager").on_soldier_died(self)

func is_dead() -> bool:
	return is_dead_flag

func heal(amount: float) -> void:
	current_health = min(current_health + amount, max_health)
	emit_signal("health_changed", current_health, max_health)

func set_player_controlled(value: bool) -> void:
	is_player_controlled = value
	if not value and anim_player:
		var prefix = (_anim_lib + "/") if _anim_lib != "" else ""
		var anim = prefix + "rifle_idle"
		if anim_player.has_animation(anim):
			anim_player.play(anim)

func toggle_prone() -> void:
	is_prone = !is_prone

func get_camera_target() -> Vector3:
	return global_position + Vector3(0, 1.5, 0)
