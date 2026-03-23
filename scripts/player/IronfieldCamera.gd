extends Camera3D
class_name IronfieldCamera

@export var height: float = 18.0
@export var follow_lerp: float = 0.15
@export var mouse_offset_strength: float = 2.0
@export var fly_duration: float = 1.5

var target: Node3D = null
var _fly_target: Vector3 = Vector3.ZERO
var _is_flying: bool = false
var _fly_timer: float = 0.0

func _ready() -> void:
	fov = 45.0
	rotation_degrees.x = -56.0
	position.y = height

func _process(delta: float) -> void:
	if _is_flying:
		_process_fly(delta)
	elif target and is_instance_valid(target):
		_follow_target()

func _follow_target() -> void:
	var mouse_offset = _get_mouse_world_offset()
	var desired = target.global_position + mouse_offset * mouse_offset_strength
	desired.y = height
	global_position = global_position.lerp(desired, follow_lerp)

func _get_mouse_world_offset() -> Vector3:
	var mouse   = get_viewport().get_mouse_position()
	var vp_size = get_viewport().get_visible_rect().size
	var nx = (mouse.x / vp_size.x - 0.5) * 2.0
	var nz = (mouse.y / vp_size.y - 0.5) * 2.0
	return Vector3(nx, 0, nz)

func fly_to(world_pos: Vector3) -> void:
	_fly_target   = world_pos
	_fly_target.y = height
	_is_flying    = true
	_fly_timer    = 0.0

func _process_fly(delta: float) -> void:
	_fly_timer += delta
	global_position = global_position.lerp(_fly_target, 0.06)
	if _fly_timer >= fly_duration:
		_is_flying = false

func set_target(new_target: Node3D) -> void:
	target = new_target
