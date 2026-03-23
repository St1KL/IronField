## mission_manager.gd
## Manages mission objectives (submissions).
## Each mission has 1–3 objectives that unlock sequentially.
## Signals the UI when an objective is completed or the mission ends.

extends Node

signal objective_updated(text: String)
signal objective_completed(index: int, total: int)
signal mission_complete

# ── Data structure ─────────────────────────────────────────────────────────
class Objective:
	var description: String
	var is_complete: bool = false
	var check_fn: Callable  # called each frame, returns bool

	func _init(desc: String, fn: Callable) -> void:
		description = desc
		check_fn    = fn

# ── State ──────────────────────────────────────────────────────────────────
var objectives: Array[Objective] = []
var current_idx: int             = 0
var _active: bool                = false

# ── Setup ──────────────────────────────────────────────────────────────────
func start_mission(objs: Array[Objective]) -> void:
	objectives   = objs
	current_idx  = 0
	_active      = true
	_emit_current()

func _emit_current() -> void:
	if current_idx < objectives.size():
		objective_updated.emit(
			"◈  %s" % objectives[current_idx].description
		)

# ── Per-frame check ────────────────────────────────────────────────────────
func _process(_delta: float) -> void:
	if not _active or objectives.is_empty():
		return
	if current_idx >= objectives.size():
		return

	var obj := objectives[current_idx]
	if obj.check_fn.call():
		obj.is_complete = true
		objective_completed.emit(current_idx + 1, objectives.size())
		current_idx += 1
		if current_idx >= objectives.size():
			_active = false
			mission_complete.emit()
		else:
			_emit_current()

# ── Factory helpers (create common objective types) ────────────────────────

## Kill N enemies in a group
static func obj_kill_all(group: String, description: String) -> Objective:
	return Objective.new(description, func() -> bool:
		for n in Engine.get_main_loop().current_scene.get_tree().get_nodes_in_group(group):
			if n is SoldierBase and not n.is_dead:
				return false
		return true
	)

## Reach a position within radius
static func obj_reach(target: Vector3, radius: float,
		description: String, player_getter: Callable) -> Objective:
	return Objective.new(description, func() -> bool:
		var p: Node3D = player_getter.call()
		if p == null: return false
		return p.global_position.distance_to(target) <= radius
	)
