## ai_ally.gd
## Simple "bolvanshik" ally AI — like CoD2 squad mates.
## Finds nearest enemy, faces them, and shoots. Wanders slightly when idle.

class_name AIAlly
extends SoldierBase

@export var shoot_range: float  = 15.0
@export var fire_rate: float    = 1.4        # seconds between shots (imprecise)
@export var wander_radius: float = 4.0
@export var bullet_scene: PackedScene

const WALK_SPEED: float = 3.0
const GRAVITY: float    = 20.0

var _target: SoldierBase = null
var _can_shoot: bool     = true
var _wander_timer: float = 0.0
var _wander_dir: Vector3 = Vector3.ZERO
var _home_position: Vector3

func _ready() -> void:
	super._ready()
	add_to_group("player_soldiers")
	_home_position = global_position
	_pick_wander_direction()

func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector3.ZERO
		return

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.5

	_find_target()

	if _target != null and not _target.is_dead:
		_pursue_and_shoot()
	else:
		_wander(delta)

	move_and_slide()

# ── Target detection ──────────────────────────────────────────────────────
func _find_target() -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	var best_dist := INF
	_target = null
	for e in enemies:
		if e is SoldierBase and not e.is_dead:
			var d: float = global_position.distance_to(e.global_position)
			if d < best_dist:
				best_dist = d
				_target = e as SoldierBase

func _pursue_and_shoot() -> void:
	var to_target := _target.global_position - global_position
	to_target.y = 0.0
	var dist := to_target.length()

	# Face enemy
	if dist > 0.1:
		rotation.y = atan2(to_target.x, to_target.z)

	# Move closer if too far
	if dist > shoot_range * 0.7:
		velocity.x = to_target.normalized().x * WALK_SPEED
		velocity.z = to_target.normalized().z * WALK_SPEED
	else:
		velocity.x = 0.0
		velocity.z = 0.0

	# Shoot
	if dist <= shoot_range and _can_shoot:
		_fire()

# ── Wander ────────────────────────────────────────────────────────────────
func _wander(delta: float) -> void:
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_pick_wander_direction()

	velocity.x = _wander_dir.x * WALK_SPEED * 0.5
	velocity.z = _wander_dir.z * WALK_SPEED * 0.5

func _pick_wander_direction() -> void:
	_wander_timer = randf_range(1.5, 4.0)
	# Stay within wander_radius of home
	var to_home := _home_position - global_position
	if to_home.length() > wander_radius:
		_wander_dir = to_home.normalized()
	else:
		_wander_dir = Vector3(randf_range(-1,1), 0, randf_range(-1,1)).normalized()

# ── Shooting ─────────────────────────────────────────────────────────────
func _fire() -> void:
	if bullet_scene == null or _target == null:
		return
	_can_shoot = false

	var bullet: Node3D = bullet_scene.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = global_position + Vector3(0, 0.9, 0)

	var aim_point := _target.global_position + Vector3(0, 0.5, 0)
	var dir := (aim_point - bullet.global_position).normalized()
	var spread := 0.10 * accuracy_spread_mult
	dir += Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread))
	bullet.setup(dir.normalized(), self, true)

	# Variable cooldown adds human feel
	get_tree().create_timer(fire_rate + randf_range(-0.3, 0.5)).timeout.connect(
		func(): _can_shoot = true
	)
