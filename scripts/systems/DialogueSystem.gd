extends Node

# ═══════════════════════════════════════════════════════
# DIALOGUE SYSTEM — диалоги в реальном времени
# Autoload: DialogueSystem
# ═══════════════════════════════════════════════════════

signal dialogue_started(line: Dictionary)
signal dialogue_finished()

var _queue: Array = []
var _is_playing: bool = false
var _ui: Control = null

func _ready() -> void:
	call_deferred("_find_ui")

func _find_ui() -> void:
	_ui = get_tree().get_first_node_in_group("dialogue_ui")

func say(line: Dictionary) -> void:
	_queue.append(line)
	if not _is_playing:
		_play_next()

func say_immediate(line: Dictionary) -> void:
	_queue.clear()
	_queue.append(line)
	_play_next()

func _play_next() -> void:
	if _queue.is_empty():
		_is_playing = false
		emit_signal("dialogue_finished")
		return

	_is_playing = true
	var line = _queue.pop_front()
	emit_signal("dialogue_started", line)

	if _ui:
		_ui.show_line(line)

	var duration: float = line.get("duration", 3.0)

	if line.has("audio_path"):
		var audio = AudioStreamPlayer.new()
		add_child(audio)
		var stream = load(line["audio_path"])
		if stream:
			audio.stream = stream
			audio.play()
			duration = audio.stream.get_length() + 0.3

	await get_tree().create_timer(duration).timeout
	_play_next()

func load_mission_dialogue(mission_id: String) -> void:
	var path = "res://resources/dialogues/%s.json" % mission_id
	if not FileAccess.file_exists(path):
		return
	var file = FileAccess.open(path, FileAccess.READ)
	var json = JSON.new()
	# Результат парсинга используется для проверки успеха
	if json.parse(file.get_as_text()) == OK:
		pass  # dialogue data доступна через json.get_data() при необходимости
	file.close()
