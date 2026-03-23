## memorial_log.gd  [AUTOLOAD — accessible as MemorialLog]
## Tracks all soldiers the player has controlled and all fallen soldiers.
## Persists to disk (user://soldier_history.json).
## Displayed in Main Menu → История and on post-mission Memorial Screen.

extends Node

# ── Data structures ────────────────────────────────────────────────────────
## All soldiers ever tracked (includes alive ones)
var all_soldiers: Array[Dictionary] = []
## Soldiers who died this mission
var fallen_this_mission: Array[Dictionary] = []

func _ready() -> void:
	_load_from_disk()

# ── Called by SquadManager ─────────────────────────────────────────────────
func track_soldier(s: SoldierBase) -> void:
	## Register a soldier when they join the squad (not necessarily dead yet)
	var record := _make_record(s)
	all_soldiers.append(record)

func add_fallen(s: SoldierBase) -> void:
	var record := _make_record(s)
	record["status"] = "КИА"
	fallen_this_mission.append(record)
	# Update the all_soldiers entry
	for i in range(all_soldiers.size()):
		if all_soldiers[i]["name"] == s.soldier_name:
			all_soldiers[i]["status"] = "КИА"
	_save_to_disk()

# ── Mission lifecycle ──────────────────────────────────────────────────────
func begin_mission(_mission_name: String) -> void:
	fallen_this_mission = []

func get_fallen_this_mission() -> Array[Dictionary]:
	return fallen_this_mission

# ── Disk persistence ───────────────────────────────────────────────────────
func _save_to_disk() -> void:
	var file := FileAccess.open("user://soldier_history.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(all_soldiers, "\t"))
		file.close()

func _load_from_disk() -> void:
	if not FileAccess.file_exists("user://soldier_history.json"):
		return
	var file := FileAccess.open("user://soldier_history.json", FileAccess.READ)
	if file:
		var parsed = JSON.parse_string(file.get_as_text())
		file.close()
		if parsed is Array:
			all_soldiers = parsed

# ── Helpers ────────────────────────────────────────────────────────────────
func _make_record(s: SoldierBase) -> Dictionary:
	return {
		"name":             s.soldier_name,
		"faction":          s.faction,
		"is_veteran":       s.is_veteran_name,
		"missions":         s.missions_survived,
		"status":           "жив",
		"location":         "Брестская крепость",
	}
