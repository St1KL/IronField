extends CanvasLayer

# ═══════════════════════════════════════════════════════
# MEMORIAL SCREEN — экран памяти после миссии
# Список павших с именами, золотые для ветеранов
# ═══════════════════════════════════════════════════════

@onready var fallen_list: VBoxContainer = $BG/Container/FallenList
@onready var mission_label: Label = $BG/Container/MissionLabel
@onready var continue_btn: Button = $BG/Container/ContinueButton
@onready var count_label: Label = $BG/Container/CountLabel

signal screen_closed()

func _ready() -> void:
	hide()
	if continue_btn:
		continue_btn.pressed.connect(_on_continue)

# Показать экран после миссии
func show_mission_memorial(mission_name: String) -> void:
	var fallen = MemorialManager.get_mission_fallen()
	
	if fallen.is_empty():
		# Никто не погиб — просто продолжаем
		emit_signal("screen_closed")
		return
	
	show()
	
	if mission_label:
		mission_label.text = "ПАВШИЕ В БОЮ — %s" % mission_name.to_upper()
	
	if count_label:
		var total = MemorialManager.get_all_fallen().size()
		count_label.text = "Всего павших за кампанию: %d" % total
	
	# Очистить список
	for child in fallen_list.get_children():
		child.queue_free()
	
	# Добавить имена с задержкой (драматический эффект)
	for i in range(fallen.size()):
		await get_tree().create_timer(0.8).timeout
		_add_fallen_entry(fallen[i])
	
	await get_tree().create_timer(1.0).timeout
	if continue_btn:
		continue_btn.show()

# Финальный экран после всей кампании
func show_final_memorial() -> void:
	var all_fallen = MemorialManager.get_all_fallen()
	show()
	
	if mission_label:
		mission_label.text = "ПАМЯТЬ"
	if count_label:
		count_label.text = "За эту войну погибло %d солдат" % all_fallen.size()
	
	for child in fallen_list.get_children():
		child.queue_free()
	
	for entry in all_fallen:
		_add_fallen_entry(entry)
		await get_tree().create_timer(0.3).timeout

func _add_fallen_entry(entry: Dictionary) -> void:
	var label = Label.new()
	var name_str = "%s %s" % [entry.get("rank", ""), entry.get("name", "")]
	
	if entry.get("is_veteran", false):
		label.text = "✦  %s  ✦" % name_str
		label.add_theme_color_override("font_color", Color(0.78, 0.66, 0.30))  # Золотой
	else:
		label.text = name_str
		label.add_theme_color_override("font_color", Color(0.87, 0.87, 0.87))
	
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 18)
	fallen_list.add_child(label)
	
	# Анимация появления
	label.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(label, "modulate:a", 1.0, 0.5)

func _on_continue() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 1.0)
	tween.tween_callback(func():
		hide()
		modulate.a = 1.0
		emit_signal("screen_closed")
	)
