extends CanvasLayer

# ═══════════════════════════════════════════════════════
# HUD — интерфейс во время игры
# Здоровье, патроны, отряд, задачи
# ═══════════════════════════════════════════════════════

@onready var health_bar: ProgressBar = $HUD/HealthBar
@onready var health_label: Label = $HUD/HealthLabel
@onready var ammo_label: Label = $HUD/AmmoLabel
@onready var squad_container: HBoxContainer = $HUD/SquadContainer
@onready var objective_label: Label = $HUD/ObjectiveLabel
@onready var crosshair: Control = $Crosshair
@onready var reload_indicator: Label = $HUD/ReloadIndicator

func _ready() -> void:
	# Подключиться к системам
	if has_node("/root/SquadManager"):
		get_node("/root/SquadManager").active_soldier_changed.connect(_on_active_soldier_changed)
	
	if has_node("/root/MissionManager"):
		get_node("/root/MissionManager").objective_completed.connect(_on_objective_completed)
	
	reload_indicator.hide()

func _on_active_soldier_changed(soldier: Node) -> void:
	# Подключить сигналы нового солдата
	if soldier.has_signal("health_changed"):
		soldier.health_changed.connect(_on_health_changed)
	if soldier.has_signal("ammo_changed"):
		soldier.ammo_changed.connect(_on_ammo_changed)
	
	# Обновить HUD
	_on_health_changed(soldier.current_health, soldier.max_health)
	_on_ammo_changed(soldier.current_ammo, soldier.max_ammo)
	
	# Показать имя солдата
	_show_soldier_name(soldier)

func _on_health_changed(current: float, max_val: float) -> void:
	if health_bar:
		health_bar.value = (current / max_val) * 100.0
		# Цвет по здоровью
		if current / max_val > 0.5:
			health_bar.modulate = Color(0.47, 0.61, 0.23)
		elif current / max_val > 0.25:
			health_bar.modulate = Color(0.78, 0.63, 0.12)
		else:
			health_bar.modulate = Color(0.75, 0.19, 0.12)

func _on_ammo_changed(current: int, max_val: int) -> void:
	if ammo_label:
		ammo_label.text = "%d / %d" % [current, max_val]
		if current == 0:
			ammo_label.modulate = Color(1, 0.2, 0.2)
			_show_reload_hint()
		else:
			ammo_label.modulate = Color(1, 1, 1)

func _show_reload_hint() -> void:
	if reload_indicator:
		reload_indicator.show()
		await get_tree().create_timer(1.5).timeout
		reload_indicator.hide()

func _on_objective_completed(id: String) -> void:
	if objective_label:
		objective_label.text = "✓ Задача выполнена"
		objective_label.modulate = Color(0.47, 0.79, 0.27)
		await get_tree().create_timer(3.0).timeout
		objective_label.modulate = Color(1, 1, 1)

func _show_soldier_name(soldier: Node) -> void:
	# Кратковременно показываем имя нового солдата
	var name_label = $HUD/SoldierNamePopup
	if name_label:
		var rank = soldier.get("soldier_rank") if soldier.get("soldier_rank") else ""
		var sname = soldier.get("soldier_name") if soldier.get("soldier_name") else "Солдат"
		name_label.text = "%s %s" % [rank, sname]
		name_label.show()
		
		var tween = create_tween()
		tween.tween_interval(2.0)
		tween.tween_property(name_label, "modulate:a", 0.0, 1.0)
		tween.tween_callback(name_label.hide)
		tween.tween_callback(func(): name_label.modulate.a = 1.0)
