extends Node3D
class_name Bullet

@export var speed: float = 40.0
@export var damage: float = 25.0
@export var lifetime: float = 2.0
@export var is_enemy_bullet: bool = false

var direction: Vector3 = Vector3.FORWARD
var shooter: Node = null

func _ready() -> void:
	get_tree().create_timer(lifetime).timeout.connect(queue_free)

func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta

	var space = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(
		global_position - direction * 0.1,
		global_position + direction * speed * delta * 2
	)
	if shooter:
		query.exclude = [shooter.get_rid()]

	var result = space.intersect_ray(query)
	if result:
		_on_hit(result)

func _on_hit(result: Dictionary) -> void:
	var collider = result.get("collider")
	if collider and collider.has_method("take_damage"):
		if is_enemy_bullet and collider is Soldier:
			collider.take_damage(damage)
		elif not is_enemy_bullet and not (collider is Soldier):
			collider.take_damage(damage)

	_spawn_impact(result.get("position", global_position))
	queue_free()

func _spawn_impact(_pos: Vector3) -> void:
	var light = OmniLight3D.new()
	light.light_color = Color(1, 0.9, 0.7)
	light.light_energy = 3.0
	light.omni_range = 1.5
	light.global_position = _pos
	get_tree().root.add_child(light)
	var tween = create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.1)
	tween.tween_callback(light.queue_free)
