extends CharacterBody3D
class_name Enemy

# ═══════════════════════════════════════════════════════
# ENEMY AI — три состояния: патруль, тревога, отступление
# NavigationAgent3D для обхода препятствий
# ═══════════════════════════════════════════════════════

enum State { PATROL, ALERT, COMBAT, RETREAT, DEAD }

signal enemy_died(enemy: Enemy)
signal enemy_spotted_player()

# Характеристики
@export var max_health: float = 60.0
@export var move_speed: float = 3.5
@export var detection_range: float = 15.0
@export var shoot_range: float = 12.0
@export var shoot_interval: float = 2.0
@export var damage_per_shot: float = 15.0
@export var faction: String = "Germany"

# Маршрут патрулирования
@export var patrol_points: Array[NodePath] = []

# Состояние
var current_state: State = State.PATROL
var current_health: float = 60.0
var _shoot_timer: float = 0.0
var _alert_timer: float = 0.0
var _patrol_index: int = 0
var _target: Node3D = null  # Текущий враг (игрок)

# Узлы
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var anim_player: AnimationPlayer = $Mesh/AnimationPlayer
@onready var detection_area: Area3D = $DetectionArea
@onready var muzzle: Node3D = $GunPivot/Muzzle

const GRAVITY: float = -20.0
var _gravity_vel: float = 0.0

@export var bullet_scene: PackedScene

func _ready() -> void:
	current_health = max_health
	_setup_detection()
	_setup_nav()

func _setup_detection() -> void:
	if detection_area:
		detection_area.body_entered.connect(_on_body_entered)
		detection_area.body_exited.connect(_on_body_exited)

func _setup_nav() -> void:
	if nav_agent:
		nav_agent.path_desired_distance = 0.5
		nav_agent.target_desired_distance = 1.0

func _physics_process(delta: float) -> void:
	if current_state == State.DEAD:
		return
	
	if not is_on_floor():
		_gravity_vel += GRAVITY * delta
	else:
		_gravity_vel = 0.0
	velocity.y = _gravity_vel
	
	match current_state:
		State.PATROL:  _process_patrol(delta)
		State.ALERT:   _process_alert(delta)
		State.COMBAT:  _process_combat(delta)
		State.RETREAT: _process_retreat(delta)
	
	move_and_slide()

# ── ПАТРУЛЬ ───────────────────────────────────────────

func _process_patrol(delta: float) -> void:
	if patrol_points.is_empty():
		return
	
	var target_node = get_node_or_null(patrol_points[_patrol_index])
	if not target_node:
		return
	
	nav_agent.target_position = target_node.global_position
	_move_along_nav(move_speed * 0.7)
	
	if nav_agent.is_navigation_finished():
		_patrol_index = (_patrol_index + 1) % patrol_points.size()
	
	if anim_player:
		anim_player.play("rifle_walk")

# ── ТРЕВОГА ───────────────────────────────────────────

func _process_alert(delta: float) -> void:
	_alert_timer -= delta
	
	# Идём к последней известной позиции игрока
	if _target and is_instance_valid(_target):
		nav_agent.target_position = _target.global_position
		_move_along_nav(move_speed)
		_look_at_target(_target.global_position)
		
		var dist = global_position.distance_to(_target.global_position)
		if dist <= shoot_range:
			current_state = State.COMBAT
	elif _alert_timer <= 0:
		current_state = State.PATROL

func _process_combat(delta: float) -> void:
	if not _target or not is_instance_valid(_target):
		current_state = State.PATROL
		return
	
	var dist = global_position.distance_to(_target.global_position)
	
	# Держим дистанцию
	if dist > shoot_range * 1.2:
		nav_agent.target_position = _target.global_position
		_move_along_nav(move_speed)
	else:
		velocity.x = 0
		velocity.z = 0
	
	_look_at_target(_target.global_position)
	
	# Стрельба
	_shoot_timer -= delta
	if _shoot_timer <= 0 and dist <= shoot_range:
		_shoot_at_target()
		_shoot_timer = shoot_interval + randf_range(-0.3, 0.5)
	
	if anim_player:
		anim_player.play("rifle_idle" if velocity.length() < 0.5 else "rifle_walk")

func _process_retreat(delta: float) -> void:
	# Бежим прочь от игрока
	if _target and is_instance_valid(_target):
		var away = global_position - _target.global_position
		away.y = 0
		nav_agent.target_position = global_position + away.normalized() * 10.0
		_move_along_nav(move_speed * 1.3)

func _move_along_nav(speed: float) -> void:
	if nav_agent.is_navigation_finished():
		velocity.x = 0
		velocity.z = 0
		return
	
	var next = nav_agent.get_next_path_position()
	var dir = (next - global_position).normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed

func _look_at_target(pos: Vector3) -> void:
	var dir = pos - global_position
	dir.y = 0
	if dir.length() > 0.1:
		var angle = atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, angle, 0.15)

func _shoot_at_target() -> void:
	if not bullet_scene or not muzzle:
		return
	
	var bullet = bullet_scene.instantiate()
	bullet.is_enemy_bullet = true
	bullet.damage = damage_per_shot
	bullet.shooter = self
	get_tree().root.add_child(bullet)
	bullet.global_position = muzzle.global_position
	
	var dir = (_target.global_position + Vector3(0, 1, 0) - muzzle.global_position).normalized()
	# Небольшой разброс у врагов
	dir.x += randf_range(-0.08, 0.08)
	dir.z += randf_range(-0.08, 0.08)
	bullet.direction = dir.normalized()

# ── ОБНАРУЖЕНИЕ ───────────────────────────────────────

func _on_body_entered(body: Node3D) -> void:
	if body is Soldier and not body.is_dead():
		_target = body
		if current_state == State.PATROL:
			current_state = State.ALERT
			_alert_timer = 10.0
			emit_signal("enemy_spotted_player")
			GameManager.set_combat_state(true, 0.8)

func _on_body_exited(body: Node3D) -> void:
	if body == _target:
		_alert_timer = 5.0
		current_state = State.ALERT

# ── УРОН / СМЕРТЬ ─────────────────────────────────────

func take_damage(amount: float) -> void:
	if current_state == State.DEAD:
		return
	
	current_health -= amount
	
	# Игрок ранил врага — переходим в боевое состояние
	if current_state == State.PATROL or current_state == State.ALERT:
		current_state = State.COMBAT
		_shoot_timer = 1.0
		GameManager.set_combat_state(true, 1.0)
	
	if current_health <= 0:
		_die()

func _die() -> void:
	current_state = State.DEAD
	GameManager.mission_kills += 1
	
	if anim_player:
		anim_player.play("death")
	
	$CollisionShape3D.set_deferred("disabled", true)
	emit_signal("enemy_died", self)
	
	await get_tree().create_timer(5.0).timeout
	queue_free()

func is_dead() -> bool:
	return current_state == State.DEAD
