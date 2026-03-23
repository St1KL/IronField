extends Node
# ═══════════════════════════════════════════════════════════════
# GAME MANAGER — главный синглтон
# Управляет состоянием игры, кампаниями, прогрессом
# ═══════════════════════════════════════════════════════════════

signal game_state_changed(new_state: int)
signal mission_started(mission_id: String)
signal mission_completed(mission_id: String)

enum GameState { MENU, BRIEFING, PLAYING, PAUSED, MEMORIAL, GAME_OVER, CUTSCENE }
enum Campaign  { SOVIET, BRITISH, AMERICAN }
enum Act       { ACT_1, ACT_2, ACT_3, ACT_4 }

var current_state:    int = GameState.MENU
var current_campaign: int = Campaign.SOVIET
var current_act:      int = Act.ACT_1
var current_mission:  String = ""
var completed_missions: Array = []
var total_score: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func change_state(new_state: int) -> void:
	current_state = new_state
	game_state_changed.emit(new_state)
	match new_state:
		GameState.PAUSED:    get_tree().paused = true
		GameState.GAME_OVER: get_tree().paused = true
		_:                   get_tree().paused = false

func start_mission(mission_id: String) -> void:
	current_mission = mission_id
	change_state(GameState.BRIEFING)
	mission_started.emit(mission_id)

func complete_mission(mission_id: String) -> void:
	if mission_id not in completed_missions:
		completed_missions.append(mission_id)
	change_state(GameState.MEMORIAL)
	mission_completed.emit(mission_id)

func add_score(points: int) -> void:
	total_score += points

func load_scene(path: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
