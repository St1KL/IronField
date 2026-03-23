## bullet.gd
## Foxhole-style projectile. Travels in a straight line until it
## hits a soldier or environment, then deals damage and frees itself.

extends Area3D

var direction: Vector3  = Vector3.FORWARD
var speed: float        = 45.0
var damage: float       = 28.0
var shooter: Node       = null
var is_player_bullet: bool = true
var _lifetime: float    = 4.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(_lifetime).timeout.connect(queue_free)

func setup(dir: Vector3, from: Node, player_side: bool) -> void:
	direction       = dir
	shooter         = from
	is_player_bullet = player_side
	look_at(global_position + dir)

func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta

func _on_body_entered(body: Node) -> void:
	if body == shooter:
		return

	if is_player_bullet:
		if body.is_in_group("enemies"):
			if body.has_method("take_damage"):
				body.take_damage(damage)
			_spawn_hit_effect()
			queue_free()
		elif body is StaticBody3D:
			_spawn_hit_effect()
			queue_free()
	else:
		if body.is_in_group("player_soldiers"):
			if body.has_method("take_damage"):
				body.take_damage(damage)
			_spawn_hit_effect()
			queue_free()
		elif body is StaticBody3D:
			_spawn_hit_effect()
			queue_free()

func _spawn_hit_effect() -> void:
	# Simple flash: brief OmniLight3D at impact point
	var light := OmniLight3D.new()
	light.light_color    = Color(1.0, 0.85, 0.3)
	light.light_energy   = 5.0
	light.omni_range     = 1.5
	get_tree().current_scene.add_child(light)
	light.global_position = global_position
	get_tree().create_timer(0.05).timeout.connect(light.queue_free)
