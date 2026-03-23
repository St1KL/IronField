## squad_manager.gd  [AUTOLOAD — accessible as SquadManager from anywhere]
## Manages the list of friendly soldiers, tracks the active (player-controlled)
## one, handles death/switch logic and triggers the death screen.

extends Node

signal active_soldier_changed(soldier: SoldierBase)
signal all_soldiers_dead

# ── State ──────────────────────────────────────────────────────────────────
var soldiers: Array[SoldierBase] = []
var active_index: int             = -1
var active_soldier: SoldierBase   = null

## Set this reference from main.gd after the camera is ready
var camera_controller: Node = null
## Set this reference from main.gd after UI is ready
var game_ui: Node           = null

# ── Registration ───────────────────────────────────────────────────────────
func register_soldier(s: SoldierBase) -> void:
	soldiers.append(s)
	s.soldier_died.connect(_on_soldier_died.bind(s))
	MemorialLog.track_soldier(s)

func set_initial_active() -> void:
	## Call once from main.gd after all soldiers are spawned
	active_index = _find_next_alive(0)
	if active_index >= 0:
		_activate(active_index)

# ── Manual switch (Q key) ──────────────────────────────────────────────────
func manual_switch() -> void:
	var next := _find_next_alive(active_index + 1)
	if next < 0 or next == active_index:
		return
	if camera_controller and camera_controller.has_method("fly_to"):
		camera_controller.fly_to(soldiers[next])
	_activate(next)

# ── Death handler ──────────────────────────────────────────────────────────
func _on_soldier_died(soldier: SoldierBase) -> void:
	MemorialLog.add_fallen(soldier)

	if game_ui and game_ui.has_method("show_death_quote"):
		game_ui.show_death_quote(soldier)

	var next := _find_nearest_alive(soldier.global_position)
	if next < 0:
		all_soldiers_dead.emit()
		if game_ui and game_ui.has_method("show_game_over"):
			game_ui.show_game_over()
		return

	# Delay so the death quote is visible before camera flies
	get_tree().create_timer(2.4).timeout.connect(
		func():
			if camera_controller and camera_controller.has_method("fly_to"):
				camera_controller.fly_to(soldiers[next])
			_activate(next)
	)

# ── Internal helpers ───────────────────────────────────────────────────────
func _activate(idx: int) -> void:
	# Deactivate previous
	if active_soldier != null and is_instance_valid(active_soldier):
		active_soldier.is_player_controlled = false

	active_index  = idx
	active_soldier = soldiers[idx]
	active_soldier.is_player_controlled = true

	if camera_controller and camera_controller.has_method("set_target"):
		camera_controller.set_target(active_soldier)

	active_soldier_changed.emit(active_soldier)

func _find_next_alive(start: int) -> int:
	for i in range(soldiers.size()):
		var idx := (start + i) % soldiers.size()
		if is_instance_valid(soldiers[idx]) and not soldiers[idx].is_dead:
			return idx
	return -1

func _find_nearest_alive(from_pos: Vector3) -> int:
	var best_idx  := -1
	var best_dist := INF
	for i in range(soldiers.size()):
		var s := soldiers[i]
		if is_instance_valid(s) and not s.is_dead and i != active_index:
			var d := from_pos.distance_to(s.global_position)
			if d < best_dist:
				best_dist = d
				best_idx  = i
	return best_idx

func get_alive_count() -> int:
	var n := 0
	for s in soldiers:
		if is_instance_valid(s) and not s.is_dead:
			n += 1
	return n
