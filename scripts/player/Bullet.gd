extends Node3D
class_name Bullet

@export var speed: float = 45.0
@export var damage: float = 25.0
@export var lifetime: float = 2.5

var direction: Vector3 = Vector3.FORWARD
var shooter: Node = null
var is_enemy_bullet: bool = false

func _ready() -> void:
	get_tree().create_timer(lifetime).timeout.connect(queue_free)

func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	var space = get_world_3d().direct_space_state
	var q = PhysicsRayQueryParameters3D.create(
		global_position - direction * 0.2,
		global_position + direction * speed * delta * 2.0
	)
	if shooter:
		q.exclude = [shooter.get_rid()]
	var hit = space.intersect_ray(q)
	if hit:
		var col = hit.get("collider")
		if col and col.has_method("take_damage"):
			# Враги бьют по солдатам, солдаты бьют по врагам
			if is_enemy_bullet and col is Soldier:
				col.take_damage(damage)
			elif not is_enemy_bullet and not (col is Soldier):
				col.take_damage(damage)
		_impact(hit.get("position", global_position))
		queue_free()

func _impact(pos: Vector3) -> void:
	var light = OmniLight3D.new()
	light.light_color  = Color(1.0, 0.85, 0.4)
	light.light_energy = 5.0
	light.omni_range   = 2.0
	light.global_position = pos
	get_tree().root.add_child(light)
	var tw = create_tween()
	tw.tween_property(light, "light_energy", 0.0, 0.08)
	tw.tween_callback(light.queue_free)
