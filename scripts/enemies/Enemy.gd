extends CharacterBody3D
class_name Enemy

# ═══════════════════════════════════════════════════════
# ENEMY AI — патруль → тревога → бой → отступление
# ═══════════════════════════════════════════════════════

enum State { PATROL, ALERT, COMBAT, RETREAT, DEAD }

signal enemy_died(enemy: Enemy)

@export var max_health: float = 60.0
@export var move_speed: float = 3.5
@export var detection_range: float = 12.0
@export var shoot_range: float = 10.0
@export var shoot_interval: float = 2.0
@export var damage: float = 15.0
@export var faction: String = "Germany"
@export var bullet_scene: PackedScene

var state: State = State.PATROL
var hp: float    = 60.0
var _shoot_t: float = 0.0
var _alert_t: float = 0.0
var _target: Node3D = null

@onready var nav: NavigationAgent3D = $NavigationAgent3D
@onready var detect: Area3D         = $DetectionArea
@onready var muzzle: Node3D         = $GunPivot/Muzzle

const GRAVITY: float = -20.0
var _grav: float = 0.0

func _ready() -> void:
	hp = max_health
	if detect:
		detect.body_entered.connect(_on_body_entered)
		detect.body_exited.connect(_on_body_exited)

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if not is_on_floor():
		_grav += GRAVITY * delta
	else:
		_grav = 0.0
	velocity.y = _grav

	match state:
		State.PATROL:  _patrol(delta)
		State.ALERT:   _alert(delta)
		State.COMBAT:  _combat(delta)
		State.RETREAT: _retreat(delta)

	move_and_slide()

func _patrol(_d: float) -> void:
	velocity.x = 0
	velocity.z = 0

func _alert(delta: float) -> void:
	_alert_t -= delta
	if _target and is_instance_valid(_target):
		_move_to(_target.global_position, move_speed * 0.8)
		_look_at_target(_target.global_position)
		if global_position.distance_to(_target.global_position) <= shoot_range:
			state = State.COMBAT
	elif _alert_t <= 0:
		state = State.PATROL

func _combat(delta: float) -> void:
	if not _target or not is_instance_valid(_target):
		state = State.PATROL
		return
	var dist = global_position.distance_to(_target.global_position)
	if dist > shoot_range * 1.3:
		_move_to(_target.global_position, move_speed)
	else:
		velocity.x = 0
		velocity.z = 0
	_look_at_target(_target.global_position)
	_shoot_t -= delta
	if _shoot_t <= 0 and dist <= shoot_range:
		_shoot()
		_shoot_t = shoot_interval + randf_range(-0.3, 0.5)

func _retreat(_d: float) -> void:
	if _target and is_instance_valid(_target):
		var away = (global_position - _target.global_position).normalized()
		away.y = 0
		velocity.x = away.x * move_speed * 1.2
		velocity.z = away.z * move_speed * 1.2

func _move_to(pos: Vector3, spd: float) -> void:
	if not nav:
		return
	nav.target_position = pos
	if not nav.is_navigation_finished():
		var next = nav.get_next_path_position()
		var dir  = (next - global_position).normalized()
		velocity.x = dir.x * spd
		velocity.z = dir.z * spd
	else:
		velocity.x = 0
		velocity.z = 0

func _look_at_target(pos: Vector3) -> void:
	var d = pos - global_position
	d.y = 0
	if d.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 0.12)

func _shoot() -> void:
	if not bullet_scene or not muzzle:
		return
	var b = bullet_scene.instantiate()
	b.is_enemy_bullet = true
	b.damage   = damage
	b.shooter  = self
	get_tree().root.add_child(b)
	b.global_position = muzzle.global_position
	var d = (_target.global_position + Vector3(0,1,0) - muzzle.global_position).normalized()
	d.x += randf_range(-0.08, 0.08)
	d.z += randf_range(-0.08, 0.08)
	b.direction = d.normalized()

func _on_body_entered(body: Node3D) -> void:
	if body is Soldier and not body.is_dead():
		_target = body
		if state == State.PATROL:
			state    = State.ALERT
			_alert_t = 10.0
			GameManager.set_combat_state(true, 0.8)

func _on_body_exited(body: Node3D) -> void:
	if body == _target:
		_alert_t = 5.0
		if state == State.COMBAT:
			state = State.ALERT

func take_damage(amount: float) -> void:
	if state == State.DEAD:
		return
	hp -= amount
	if state == State.PATROL or state == State.ALERT:
		state    = State.COMBAT
		_shoot_t = 0.8
		GameManager.set_combat_state(true, 1.0)
	if hp <= 0:
		_die()

func _die() -> void:
	state = State.DEAD
	GameManager.mission_kills += 1
	velocity = Vector3.ZERO
	var col = get_node_or_null("CollisionShape3D")
	if col:
		col.set_deferred("disabled", true)
	emit_signal("enemy_died", self)
	await get_tree().create_timer(3.0).timeout
	queue_free()

func is_dead() -> bool:
	return state == State.DEAD
