## player_controller.gd
## Handles player input: WASD movement, mouse aiming, shooting.
## Attached to the player-controlled soldier cube.

class_name PlayerController
extends SoldierBase

# ── Movement ──────────────────────────────────────────────────────────────
@export var walk_speed: float  = 5.0
@export var run_speed: float   = 8.5
@export var prone_speed: float = 2.0
const GRAVITY: float = 20.0

# ── Weapon ────────────────────────────────────────────────────────────────
@export var bullet_scene: PackedScene
@export var fire_rate: float = 0.12          # seconds between shots
@export var base_spread: float = 0.06        # base bullet spread (radians-ish)
@export var max_ammo: int = 30

var ammo: int = 30
var _can_shoot: bool = true
var _is_running: bool = false
var _is_prone: bool = false
var _is_aiming: bool = false

# ── Refs ──────────────────────────────────────────────────────────────────
@onready var muzzle: Node3D = $MuzzlePoint

func _ready() -> void:
	super._ready()
	is_player_controlled = true
	add_to_group("player_soldiers")

# ── Per-frame ─────────────────────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	if is_dead or not is_player_controlled:
		velocity = Vector3.ZERO
		return
	_apply_gravity(delta)
	_handle_movement()
	move_and_slide()

func _process(_delta: float) -> void:
	if is_dead or not is_player_controlled:
		return
	_rotate_toward_mouse()
	_handle_actions()

# ── Movement ──────────────────────────────────────────────────────────────
func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.5   # small downward snap keeps character on floor

func _handle_movement() -> void:
	var dir := Vector2.ZERO
	if Input.is_action_pressed("move_forward"): dir.y -= 1
	if Input.is_action_pressed("move_back"):    dir.y += 1
	if Input.is_action_pressed("move_left"):    dir.x -= 1
	if Input.is_action_pressed("move_right"):   dir.x += 1

	_is_running = Input.is_action_pressed("run") and dir.length() > 0.1
	_is_aiming  = Input.is_action_pressed("aim")

	var speed: float
	if _is_prone:
		speed = prone_speed
	elif _is_running:
		speed = run_speed
	else:
		speed = walk_speed
	if _is_aiming:
		speed *= 0.55

	var move_dir := Vector3(dir.x, 0.0, dir.y).normalized()
	velocity.x = move_dir.x * speed
	velocity.z = move_dir.z * speed

# ── Mouse aiming ──────────────────────────────────────────────────────────
func _rotate_toward_mouse() -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	var mouse_pos := get_viewport().get_mouse_position()
	var ray_origin    := cam.project_ray_origin(mouse_pos)
	var ray_direction := cam.project_ray_normal(mouse_pos)

	# Intersect ray with the horizontal plane at soldier height
	var plane := Plane(Vector3.UP, global_position.y + 0.9)
	var hit := plane.intersects_ray(ray_origin, ray_direction)
	if hit:
		var look_dir := (hit - global_position)
		look_dir.y = 0.0
		if look_dir.length_squared() > 0.01:
			rotation.y = atan2(look_dir.x, look_dir.z)

# ── Actions ───────────────────────────────────────────────────────────────
func _handle_actions() -> void:
	if Input.is_action_pressed("shoot") and _can_shoot and ammo > 0:
		_fire()
	if Input.is_action_just_pressed("reload"):
		_reload()
	if Input.is_action_just_pressed("prone"):
		_toggle_prone()
	if Input.is_action_just_pressed("switch_soldier"):
		SquadManager.manual_switch()

func _fire() -> void:
	if bullet_scene == null:
		push_warning("PlayerController: bullet_scene not set!")
		return
	_can_shoot = false
	ammo -= 1

	var bullet: Node3D = bullet_scene.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = muzzle.global_position if muzzle else global_position + Vector3(0, 0.9, 0)

	# Spread calculation
	var spread := base_spread * accuracy_spread_mult
	if _is_aiming:   spread *= 0.3
	if _is_running:  spread *= 3.0
	if _is_prone:    spread *= 0.15

	var forward := -global_transform.basis.z
	var rand_offset := Vector3(
		randf_range(-spread, spread),
		0.0,
		randf_range(-spread, spread)
	)
	bullet.setup((forward + rand_offset).normalized(), self, true)

	get_tree().create_timer(fire_rate).timeout.connect(func(): _can_shoot = true)

func _reload() -> void:
	ammo = max_ammo

func _toggle_prone() -> void:
	_is_prone = not _is_prone
	# Visual feedback: squish the cube
	if _is_prone:
		scale.y = 0.4
		position.y -= 0.3
	else:
		scale.y = 1.0
		position.y += 0.3
