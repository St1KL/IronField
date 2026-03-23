extends Node

# ═══════════════════════════════════════════════════════
# SQUAD MANAGER — управление отрядом
# Autoload: SquadManager
# ═══════════════════════════════════════════════════════

signal active_soldier_changed(soldier: Node)
signal squad_wiped_out()
signal soldier_died(soldier: Node)

var squad: Array = []
var current_index: int = 0
var active_soldier: Node = null

func _ready() -> void:
	pass

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("switch_soldier"):
		switch_to_next_soldier()

func init_squad(soldiers: Array) -> void:
	squad = soldiers
	current_index = 0
	if squad.size() > 0:
		set_active(0)

func set_active(index: int) -> void:
	if index < 0 or index >= squad.size():
		return

	if active_soldier and is_instance_valid(active_soldier):
		active_soldier.set_player_controlled(false)

	current_index   = index
	active_soldier  = squad[index]
	active_soldier.set_player_controlled(true)

	emit_signal("active_soldier_changed", active_soldier)

	# Плавный перелёт камеры
	var cam = get_viewport().get_camera_3d()
	if cam and cam.has_method("fly_to"):
		cam.fly_to(active_soldier.global_position)

func switch_to_next_soldier() -> void:
	var next = find_next_alive(current_index)
	if next != -1 and next != current_index:
		set_active(next)

func find_next_alive(from: int) -> int:
	for i in range(1, squad.size()):
		var idx = (from + i) % squad.size()
		var s   = squad[idx]
		if is_instance_valid(s) and not s.is_dead():
			return idx
	return -1

func on_soldier_died(soldier: Node) -> void:
	emit_signal("soldier_died", soldier)

	MemorialManager.add_fallen(
		soldier.soldier_name,
		soldier.soldier_rank,
		soldier.faction,
		GameManager.current_mission,
		soldier.is_veteran
	)

	if soldier == active_soldier:
		var next = find_next_alive(current_index)
		if next == -1:
			await get_tree().create_timer(1.5).timeout
			emit_signal("squad_wiped_out")
		else:
			await get_tree().create_timer(0.5).timeout
			set_active(next)

func get_alive_count() -> int:
	var count = 0
	for s in squad:
		if is_instance_valid(s) and not s.is_dead():
			count += 1
	return count
