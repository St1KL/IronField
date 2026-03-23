## camera_controller.gd
## Isometric follow camera — 56° tilt, FOV 45°.
## Smoothly follows active soldier. Offsets slightly toward mouse cursor.
## On soldier death: cinematic lerp fly to next soldier.

extends Node3D

# ── Config ─────────────────────────────────────────────────────────────────
@export var height: float            = 18.0
@export var tilt_deg: float          = 56.0
@export var fov: float               = 45.0
@export var follow_lerp: float       = 0.08   # normal follow speed
@export var fly_lerp: float          = 0.04   # death transition speed
@export var mouse_peek_strength: float = 3.0  # units toward cursor

# ── State ──────────────────────────────────────────────────────────────────
var _target: Node3D  = null
var _is_flying: bool = false
var _fly_timer: float = 0.0
const FLY_DURATION    = 1.5

@onready var _camera: Camera3D = $Camera3D

func _ready() -> void:
	if _camera:
		_camera.fov = fov
		_camera.rotation_degrees.x = -tilt_deg

func set_target(node: Node3D) -> void:
	_target = node

func fly_to(node: Node3D) -> void:
	_target    = node
	_is_flying = true
	_fly_timer = FLY_DURATION

func _process(delta: float) -> void:
	if _target == null:
		return

	# ── Mouse peek offset ──────────────────────────────────────────────
	var mouse_offset := Vector3.ZERO
	if not _is_flying:
		var vp_size  := get_viewport().get_visible_rect().size
		var mouse    := get_viewport().get_mouse_position()
		var center   := vp_size * 0.5
		if vp_size.x > 0 and vp_size.y > 0:
			var norm_x := (mouse.x - center.x) / center.x
			var norm_z := (mouse.y - center.y) / center.y
			mouse_offset = Vector3(norm_x, 0, norm_z) * mouse_peek_strength

	var desired := _target.global_position + Vector3(0, height, 0) + mouse_offset

	# ── Lerp selection ─────────────────────────────────────────────────
	var t: float
	if _is_flying:
		_fly_timer -= delta
		t = fly_lerp
		if _fly_timer <= 0.0:
			_is_flying = false
	else:
		t = follow_lerp

	global_position = global_position.lerp(desired, t)

	# ── Always look at soldier ─────────────────────────────────────────
	# The Camera3D child keeps its local tilt; we point the parent (this node)
	# so the horizontal direction always tracks the target.
	var flat_target := _target.global_position
	flat_target.y   = global_position.y    # keep on same horizontal plane
	if global_position.distance_to(flat_target) > 0.1:
		look_at(flat_target, Vector3.UP)
		# Re-apply tilt on the camera child after look_at resets rotation
		if _camera:
			_camera.rotation_degrees.x = -tilt_deg
