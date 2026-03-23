extends Node

# ═══════════════════════════════════════════════════════
# GAME MANAGER — центральный менеджер состояния игры
# Autoload: GameManager
# ═══════════════════════════════════════════════════════

signal mission_started(mission_id: String)

var current_mission: String = ""
var current_campaign: int = 0  # 0=СССР, 1=Британия, 2=США, 3=Берлин
var is_in_combat: bool = false
var combat_intensity: float = 0.0

var mission_kills: int = 0
var mission_start_time: float = 0.0

const CAMPAIGNS = {
	0: {"name": "За Родину",       "faction": "USSR", "color": Color(0.55, 0.1,  0.1 )},
	1: {"name": "King and Country","faction": "UK",   "color": Color(0.1,  0.2,  0.5 )},
	2: {"name": "Band of Brothers","faction": "USA",  "color": Color(0.15, 0.3,  0.12)},
	3: {"name": "Берлин",          "faction": "USSR", "color": Color(0.3,  0.05, 0.05)},
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func start_mission(mission_id: String, campaign: int) -> void:
	current_mission   = mission_id
	current_campaign  = campaign
	mission_kills     = 0
	mission_start_time = Time.get_ticks_msec() / 1000.0
	emit_signal("mission_started", mission_id)

func set_combat_state(in_combat: bool, intensity: float = 1.0) -> void:
	is_in_combat     = in_combat
	combat_intensity = intensity
	PostProcessManager.update_mood(intensity if in_combat else 0.0)

func get_campaign_data() -> Dictionary:
	return CAMPAIGNS.get(current_campaign, CAMPAIGNS[0])
