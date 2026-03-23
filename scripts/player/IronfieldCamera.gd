extends Camera3D
class_name IronfieldCamera

# ═══════════════════════════════════════════════════════
# КАМЕРА — изометрия 56°, следует за солдатом
# Стиль Foxhole: камера сзади-сбоку
# ═══════════════════════════════════════════════════════

@export var height: float = 18.0
@export var follow_lerp: float = 0.10
@export var mouse_offset: float = 1.5
@export var cam_offset: Vector3 = Vector3(0, 0, 8)
@export var fly_duration: float = 1.2

var target: Node3D = null
var _fly_to: Vector3 = Vector3.ZERO
var _flying: bool = false
var _fly_t: float = 0.0
var _ready_flag: bool = false

func _ready() -> void:
	fov = 45.0
	rotation_degrees.x = -56.0

func _process(delta: float) -> void:
	if _flying:
		_fly_t += delta
		global_position = global_position.lerp(_fly_to, 0.1)
		if _fly_t >= fly_duration:
			_flying = false
	elif target and is_instance_valid(target):
		_follow()

func _follow() -> void:
	var base    = target.global_position + cam_offset
	base.y      = height
	var mo      = _mouse_offset() * mouse_offset
	var desired = base + mo
	desired.y   = height
	if not _ready_flag:
		global_position = desired
		_ready_flag     = true
	else:
		global_position = global_position.lerp(desired, follow_lerp)

func _mouse_offset() -> Vector3:
	var m  = get_viewport().get_mouse_position()
	var vs = get_viewport().get_visible_rect().size
	return Vector3((m.x / vs.x - 0.5) * 2.0, 0, (m.y / vs.y - 0.5) * 2.0)

func set_target(t: Node3D) -> void:
	target      = t
	_ready_flag = false

func fly_to(pos: Vector3) -> void:
	_fly_to    = pos + cam_offset
	_fly_to.y  = height
	_flying    = true
	_fly_t     = 0.0
