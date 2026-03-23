## ai_enemy.gd
## Enemy AI — three states: PATROL → ALERT → SHOOT → RETREAT
## Enemies alert nearby comrades when they spot the player.

class_name AIEnemy
extends SoldierBase

enum State { PATROL, ALERT, SEEK_COVER, SHOOT, RETREAT }

# ── Config ─────────────────────────────────────────────────────────────────
@export var detection_range: float  = 13.0
@export var shoot_range: float      = 11.0
@export var patrol_speed: float     = 2.0
@export var alert_speed: float      = 4.5
@export var fire_rate: float        = 1.8
@export var bullet_scene: PackedScene
## Patrol waypoints in world space. Set in editor or assigned by main.gd
@export var patrol_points: Array[Vector3] = []

const GRAVITY: float         = 20.0
const ALERT_NOTIFY_RADIUS    = 20.0
const RETREAT_THRESHOLD      = 0.3     # retreat if <30% squad alive

# ── Runtime ────────────────────────────────────────────────────────────────
var state: State          = State.PATROL
var _target: SoldierBase  = null
var _patrol_idx: int      = 0
var _can_shoot: bool      = true
var _cover_pos: Vector3   = Vector3.ZERO
var _cover_timer: float   = 0.0

func _ready() -> void:
	super._ready()
	add_to_group("enemies")

# ── Main loop ──────────────────────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector3.ZERO
		return

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.5

	_check_detection()
	_check_retreat()

	match state:
		State.PATROL:     _do_patrol(delta)
		State.ALERT:      _do_alert(delta)
		State.SEEK_COVER: _do_seek_cover(delta)
		State.SHOOT:      _do_shoot(delta)
		State.RETREAT:    _do_retreat(delta)

	move_and_slide()

# ── Detection ──────────────────────────────────────────────────────────────
func _check_detection() -> void:
	if state != State.PATROL and state != State.ALERT:
		return
	var allies := get_tree().get_nodes_in_group("player_soldiers")
	for a in allies:
		if a is SoldierBase and not a.is_dead:
			if global_position.distance_to(a.global_position) <= detection_range:
				_target = a as SoldierBase
				_enter_alert()
				return

func _enter_alert() -> void:
	if state == State.SHOOT or state == State.SEEK_COVER:
		return
	state = State.ALERT
	# Notify nearby enemies
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and e is AIEnemy and not e.is_dead:
			if global_position.distance_to(e.global_position) <= ALERT_NOTIFY_RADIUS:
				if e.state == State.PATROL:
					e._target = _target
					e.state = State.ALERT

func _check_retreat() -> void:
	if state == State.RETREAT:
		return
	var all_enemies := get_tree().get_nodes_in_group("enemies")
	if all_enemies.is_empty():
		return
	var alive_count := 0
	for e in all_enemies:
		if e is SoldierBase and not e.is_dead:
			alive_count += 1
	if float(alive_count) / float(all_enemies.size()) < RETREAT_THRESHOLD:
		state = State.RETREAT

# ── States ─────────────────────────────────────────────────────────────────
func _do_patrol(_delta: float) -> void:
	if patrol_points.is_empty():
		velocity.x = 0; velocity.z = 0
		return
	var dest := patrol_points[_patrol_idx]
	var dir := dest - global_position
	dir.y = 0.0
	if dir.length() < 0.8:
		_patrol_idx = (_patrol_idx + 1) % patrol_points.size()
	else:
		velocity.x = dir.normalized().x * patrol_speed
		velocity.z = dir.normalized().z * patrol_speed
		rotation.y = atan2(dir.x, dir.z)

func _do_alert(_delta: float) -> void:
	if _target == null or _target.is_dead:
		state = State.PATROL
		return
	var dist := global_position.distance_to(_target.global_position)
	_face_target()
	if dist <= shoot_range:
		_pick_cover()
		state = State.SEEK_COVER
		_cover_timer = 2.0
	else:
		var dir := (_target.global_position - global_position)
		dir.y = 0
		velocity.x = dir.normalized().x * alert_speed
		velocity.z = dir.normalized().z * alert_speed

func _do_seek_cover(delta: float) -> void:
	_cover_timer -= delta
	var dir := _cover_pos - global_position
	dir.y = 0.0
	if dir.length() < 0.8 or _cover_timer <= 0:
		velocity.x = 0; velocity.z = 0
		state = State.SHOOT
	else:
		velocity.x = dir.normalized().x * alert_speed
		velocity.z = dir.normalized().z * alert_speed

func _do_shoot(_delta: float) -> void:
	velocity.x = 0; velocity.z = 0
	if _target == null or _target.is_dead:
		state = State.PATROL
		_target = null
		return
	var dist := global_position.distance_to(_target.global_position)
	_face_target()
	# If player moved far away — re-enter alert to chase
	if dist > shoot_range * 1.8:
		state = State.ALERT
		return
	if _can_shoot:
		_fire()

func _do_retreat(_delta: float) -> void:
	# Run away from all allied soldiers
	var allies := get_tree().get_nodes_in_group("player_soldiers")
	var away := Vector3.ZERO
	for a in allies:
		if a is SoldierBase and not a.is_dead:
			away += (global_position - a.global_position).normalized()
	if away.length() > 0.1:
		away = away.normalized()
		velocity.x = away.x * alert_speed
		velocity.z = away.z * alert_speed
		rotation.y = atan2(away.x, away.z)

# ── Helpers ────────────────────────────────────────────────────────────────
func _face_target() -> void:
	if _target == null: return
	var d := _target.global_position - global_position
	d.y = 0
	if d.length() > 0.1:
		rotation.y = atan2(d.x, d.z)

func _pick_cover() -> void:
	if _target == null: return
	# Move to the side of target and slightly back
	var away := (global_position - _target.global_position).normalized()
	var side  := Vector3(-away.z, 0, away.x)
	_cover_pos = global_position + away * 2.0 + side * randf_range(-3.0, 3.0)

func _fire() -> void:
	if bullet_scene == null or _target == null: return
	_can_shoot = false
	var bullet: Node3D = bullet_scene.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = global_position + Vector3(0, 0.9, 0)
	var aim  := _target.global_position + Vector3(0, 0.5, 0)
	var dir  := (aim - bullet.global_position).normalized()
	var spread := 0.12 * accuracy_spread_mult
	dir += Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread))
	bullet.setup(dir.normalized(), self, false)
	get_tree().create_timer(fire_rate + randf_range(-0.3, 0.6)).timeout.connect(
		func(): _can_shoot = true
	)
