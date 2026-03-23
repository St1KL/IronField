## veteran_names.gd  [AUTOLOAD — accessible as VeteranNames]
## Loads veteran names from data/veterans.json (fetched from server or bundled).
## Falls back to built-in name pool if file missing.

extends Node

var _names_by_faction: Dictionary = {}
var _veteran_pool: Array[Dictionary] = []   # { name, faction, is_veteran: true }

const DATA_PATH    := "res://data/veterans.json"
const CACHE_PATH   := "user://veterans_cache.json"
const SERVER_URL   := ""   # TODO: point to your GitHub raw JSON URL

func _ready() -> void:
	_load_names()

# ── Public API ─────────────────────────────────────────────────────────────
func get_random_name(faction: String) -> String:
	## Returns a random soldier name for the given faction.
	## faction: "USSR" | "UK" | "USA" | "DE"
	if _names_by_faction.has(faction) and not _names_by_faction[faction].is_empty():
		var pool: Array = _names_by_faction[faction]
		return pool[randi() % pool.size()]
	return _fallback_name(faction)

func get_veteran_entry() -> Dictionary:
	## Returns a random veteran entry { name, faction } or empty dict.
	if _veteran_pool.is_empty():
		return {}
	return _veteran_pool[randi() % _veteran_pool.size()].duplicate()

# ── Loading ────────────────────────────────────────────────────────────────
func _load_names() -> void:
	var data: Variant = null

	# 1. Try bundled res:// file
	if ResourceLoader.exists(DATA_PATH):
		var file := FileAccess.open(DATA_PATH, FileAccess.READ)
		if file:
			data = JSON.parse_string(file.get_as_text())
			file.close()

	# 2. Fall back to local cache
	if data == null and FileAccess.file_exists(CACHE_PATH):
		var file := FileAccess.open(CACHE_PATH, FileAccess.READ)
		if file:
			data = JSON.parse_string(file.get_as_text())
			file.close()

	if data is Dictionary:
		_names_by_faction = data.get("names", {})
		_veteran_pool     = Array(data.get("veterans", []))
	else:
		_use_builtin_fallback()

func _use_builtin_fallback() -> void:
	_names_by_faction = {
		"USSR": ["Алексей Громов","Иван Соколов","Пётр Морозов","Дмитрий Волков",
				 "Николай Козлов","Василий Попов","Михаил Новиков","Андрей Лебедев",
				 "Сергей Зайцев","Фёдор Орлов","Борис Захаров","Георгий Смирнов"],
		"UK":   ["Thomas Hart","James Cooper","William Hughes","Robert Campbell",
				 "Arthur Davies","George Wilson","Henry Thompson","Edward Clarke"],
		"USA":  ["James Cole","Robert Johnson","William Davis","Charles Wilson",
				 "Thomas Anderson","Joseph White","Richard Martin","Daniel Brown"],
		"DE":   ["Klaus Müller","Hans Schmidt","Werner Braun","Karl Wagner",
				 "Friedrich Fischer","Heinrich Koch","Otto Bauer","Ernst Weber"],
	}

func _fallback_name(faction: String) -> String:
	var defaults := {"USSR":"Рядовой","UK":"Private","USA":"Private","DE":"Soldat"}
	return defaults.get(faction, "Солдат")
