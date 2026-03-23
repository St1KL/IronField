extends Node

# ═══════════════════════════════════════════════════════
# MEMORIAL MANAGER — Книга Памяти
# Autoload: MemorialManager
# ═══════════════════════════════════════════════════════

signal soldier_added_to_memorial(soldier_data: Dictionary)

var all_fallen: Array = []      # все павшие за игру
var mission_fallen: Array = []  # павшие в текущей миссии
var veteran_names: Array = []   # имена из базы игроков

const RANDOM_NAMES = {
	"USSR": [
		"Алексей Громов","Иван Соколов","Николай Петров","Михаил Волков",
		"Сергей Зайцев","Пётр Кузнецов","Василий Попов","Андрей Новиков",
		"Дмитрий Морозов","Фёдор Козлов","Григорий Лебедев","Степан Орлов",
		"Тимофей Смирнов","Константин Егоров","Виктор Павлов","Борис Семёнов",
	],
	"UK": [
		"Thomas Hart","William Davies","George Wilson","James Thompson",
		"Arthur Evans","Henry Roberts","Edward Walker","Charles Brown",
		"Frederick Taylor","Albert Johnson","Harold White","Ernest Jones",
	],
	"USA": [
		"James Cole","Robert Miller","John Anderson","William Davis",
		"Richard Wilson","Charles Moore","Joseph Taylor","Thomas Jackson",
		"Donald Harris","Paul Martin","Kenneth Thompson","Larry White",
	],
	"Germany": [
		"Hans Müller","Friedrich Schmidt","Karl Weber","Wilhelm Fischer",
		"Otto Wagner","Heinrich Becker","Klaus Hoffmann","Ernst Schulz",
	],
}

func _ready() -> void:
	load_veteran_names()
	load_memorial_save()

func load_veteran_names() -> void:
	var path = "res://resources/veteran_names.json"
	if FileAccess.file_exists(path):
		var file = FileAccess.open(path, FileAccess.READ)
		var json = JSON.new()
		if json.parse(file.get_as_text()) == OK:
			# Используем нетипизированный массив чтобы избежать ошибки типов
			var parsed = json.get_data()
			if parsed is Array:
				veteran_names = parsed
		file.close()

	if veteran_names.is_empty():
		veteran_names = [
			{"name":"Пётр Захаров",  "rank":"Сержант", "faction":"USSR", "year":1918, "is_veteran":true},
			{"name":"John Williams", "rank":"Private",  "faction":"UK",   "year":1920, "is_veteran":true},
		]

func get_soldier_name(faction: String) -> Dictionary:
	var vet_pool = veteran_names.filter(func(v): return v.get("faction","") == faction)
	if not vet_pool.is_empty() and randf() < 0.2:
		var vet = vet_pool[randi() % vet_pool.size()]
		return {"name":vet.get("name","Unknown"), "is_veteran":true, "year":vet.get("year",0)}

	var names: Array = RANDOM_NAMES.get(faction, RANDOM_NAMES["USSR"])
	return {"name":names[randi() % names.size()], "is_veteran":false, "year":0}

func add_fallen(soldier_name: String, rank: String, faction: String,
				mission: String, is_veteran: bool = false) -> void:
	var entry = {
		"name":       soldier_name,
		"rank":       rank,
		"faction":    faction,
		"mission":    mission,
		"timestamp":  Time.get_datetime_string_from_system(),
		"is_veteran": is_veteran,
	}
	all_fallen.append(entry)
	mission_fallen.append(entry)
	save_memorial()
	emit_signal("soldier_added_to_memorial", entry)

func clear_mission_fallen() -> void:
	mission_fallen.clear()

func get_mission_fallen() -> Array:
	return mission_fallen

func get_all_fallen() -> Array:
	return all_fallen

func save_memorial() -> void:
	var file = FileAccess.open("user://memorial.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"fallen": all_fallen}, "\t"))
		file.close()

func load_memorial_save() -> void:
	if not FileAccess.file_exists("user://memorial.json"):
		return
	var file = FileAccess.open("user://memorial.json", FileAccess.READ)
	if file:
		var json = JSON.new()
		if json.parse(file.get_as_text()) == OK:
			var saved = json.get_data()
			if saved is Dictionary and saved.has("fallen"):
				all_fallen = saved["fallen"]
		file.close()
