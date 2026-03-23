extends Area3D

# ═══════════════════════════════════════════════════════
# DIALOGUE TRIGGER — зона, входя в которую
# автоматически запускается диалог
# ═══════════════════════════════════════════════════════

@export var trigger_once: bool = true
@export var lines: Array[Dictionary] = [
	{
		"speaker": "Захаров",
		"text": "Держись, Волков. Нам нужно прорваться.",
		"duration": 3.5
	}
]

var _triggered: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if _triggered and trigger_once:
		return
	if not (body is Soldier) or not body.is_player_controlled if body.has_method("is_player_controlled") else false:
		return
	
	_triggered = true
	
	if has_node("/root/DialogueSystem"):
		var ds = get_node("/root/DialogueSystem")
		for line in lines:
			ds.say(line)
