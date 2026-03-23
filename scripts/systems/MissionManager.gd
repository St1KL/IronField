extends Node

# ═══════════════════════════════════════════════════════
# MISSION MANAGER — задачи, триггеры, прогресс
# ═══════════════════════════════════════════════════════

signal objective_completed(objective_id: String)
signal all_objectives_completed()
signal mission_failed()

class Objective:
	var id: String
	var description: String
	var is_completed: bool = false
	var is_optional: bool = false

var objectives: Array[Objective] = []
var _active_triggers: Dictionary = {}

func _ready() -> void:
	pass

# Инициализация миссии
func setup_mission(mission_data: Dictionary) -> void:
	objectives.clear()
	_active_triggers.clear()
	
	MemorialManager.clear_mission_fallen()
	GameManager.start_mission(
		mission_data.get("id", "unknown"),
		mission_data.get("campaign", 0)
	)
	
	# Создать задачи
	for obj_data in mission_data.get("objectives", []):
		var obj = Objective.new()
		obj.id = obj_data.get("id", "")
		obj.description = obj_data.get("description", "")
		obj.is_optional = obj_data.get("optional", false)
		objectives.append(obj)

func complete_objective(objective_id: String) -> void:
	for obj in objectives:
		if obj.id == objective_id and not obj.is_completed:
			obj.is_completed = true
			emit_signal("objective_completed", objective_id)
			_check_all_completed()
			break

func _check_all_completed() -> void:
	for obj in objectives:
		if not obj.is_completed and not obj.is_optional:
			return
	emit_signal("all_objectives_completed")

func fail_mission() -> void:
	emit_signal("mission_failed")

func get_active_objectives() -> Array[Objective]:
	return objectives.filter(func(o): return not o.is_completed)
