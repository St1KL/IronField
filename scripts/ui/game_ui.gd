## game_ui.gd
## Manages all in-game UI layers:
##   • HUD (soldier name, HP bar, ammo, squad status)
##   • Death screen (quote overlay, 2.5s)
##   • Memorial screen (post-mission list of fallen)
##   • Game Over screen

extends CanvasLayer

# ── Quote pool ─────────────────────────────────────────────────────────────
const DEATH_QUOTES: Array[String] = [
	"«Я умираю, но не сдаюсь. Прощай, Родина.»\n— Надпись на стене Брестской крепости, 20 июля 1941",
	"«Мы будем биться до последней капли крови.»\n— Майор Пётр Гаврилов, Брест, 1941",
	"«Нас мало осталось, но мы здесь.»\n— Неизвестный защитник Бреста",
	"«Русский солдат умеет умирать. Это нас поразило больше всего.»\n— Генерал Блюментритт",
	"«Каждый советский солдат сражался как последний.»\n— Из донесения 45-й дивизии вермахта",
	"«Нет в России семьи такой, где б не памятен был свой герой.»",
	"«Ни шагу назад.»\n— Приказ №227",
	"«Крепость не пала — она истекла кровью.»\n— Маршал Рокоссовский",
]

# ── Node refs ──────────────────────────────────────────────────────────────
var _hud:           Control
var _death_screen:  Control
var _memorial_screen: Control
var _game_over_screen: Control

# HUD elements
var _name_label:    Label
var _rank_label:    Label
var _hp_bar:        ProgressBar
var _ammo_label:    Label
var _squad_panel:   Control
var _objective_label: Label
var _veteran_badge: Label

# Death screen elements
var _quote_label:   Label
var _dead_name_label: Label

# Memorial elements
var _memorial_list: RichTextLabel
var _memorial_title: Label

func _ready() -> void:
	_build_hud()
	_build_death_screen()
	_build_memorial_screen()
	_build_game_over_screen()

	SquadManager.active_soldier_changed.connect(_on_soldier_changed)
	SquadManager.game_ui = self

# ═══════════════════════════════════════════════════════════════════════════
# HUD BUILD
# ═══════════════════════════════════════════════════════════════════════════
func _build_hud() -> void:
	_hud = Control.new()
	_hud.name           = "HUD"
	_hud.anchor_right   = 1.0
	_hud.anchor_bottom  = 1.0
	add_child(_hud)

	# ── Bottom-left: soldier identity ──────────────────────────────────
	var id_panel := _make_panel(Vector2(10, -130), Vector2(340, 120), Color(0,0,0,0.55))
	_hud.add_child(id_panel)
	id_panel.anchor_top    = 1.0
	id_panel.anchor_bottom = 1.0
	id_panel.anchor_right  = 0.0

	_name_label           = _make_label("Солдат", 18, true)
	_name_label.position  = Vector2(12, 8)
	id_panel.add_child(_name_label)

	_rank_label           = _make_label("Новобранец", 13)
	_rank_label.modulate  = Color(0.8, 0.75, 0.5)
	_rank_label.position  = Vector2(12, 34)
	id_panel.add_child(_rank_label)

	_veteran_badge        = _make_label("✦ Ветеран", 13)
	_veteran_badge.modulate = Color(1.0, 0.85, 0.2)
	_veteran_badge.position = Vector2(12, 52)
	_veteran_badge.visible  = false
	id_panel.add_child(_veteran_badge)

	_hp_bar               = ProgressBar.new()
	_hp_bar.position      = Vector2(12, 72)
	_hp_bar.size          = Vector2(316, 18)
	_hp_bar.max_value     = 100
	_hp_bar.value         = 100
	_hp_bar.show_percentage = false
	var hp_style          := StyleBoxFlat.new()
	hp_style.bg_color     = Color(0.15, 0.55, 0.15)
	hp_style.corner_radius_top_left = 4
	hp_style.corner_radius_top_right = 4
	hp_style.corner_radius_bottom_left = 4
	hp_style.corner_radius_bottom_right = 4
	_hp_bar.add_theme_stylebox_override("fill", hp_style)
	id_panel.add_child(_hp_bar)

	# ── Bottom-right: ammo ─────────────────────────────────────────────
	var ammo_panel := _make_panel(Vector2(-180, -70), Vector2(170, 60), Color(0,0,0,0.55))
	ammo_panel.anchor_left  = 1.0
	ammo_panel.anchor_right = 1.0
	ammo_panel.anchor_top   = 1.0
	ammo_panel.anchor_bottom= 1.0
	_hud.add_child(ammo_panel)

	_ammo_label          = _make_label("30 / 30", 20, true)
	_ammo_label.position = Vector2(10, 10)
	_ammo_label.modulate = Color(1.0, 0.9, 0.5)
	ammo_panel.add_child(_ammo_label)

	# ── Top-left: objective ────────────────────────────────────────────
	_objective_label         = _make_label("◈  Оборона Брестской крепости", 14)
	_objective_label.position = Vector2(16, 16)
	_objective_label.modulate = Color(0.8, 0.85, 1.0)
	_hud.add_child(_objective_label)

	# ── Top-right: squad dots ──────────────────────────────────────────
	_squad_panel           = Control.new()
	_squad_panel.position  = Vector2(-220, 10)
	_squad_panel.anchor_left  = 1.0
	_squad_panel.anchor_right = 1.0
	_hud.add_child(_squad_panel)
	_rebuild_squad_dots()

# ── Squad dots (top-right) ─────────────────────────────────────────────────
func _rebuild_squad_dots() -> void:
	for c in _squad_panel.get_children():
		c.queue_free()
	await get_tree().process_frame
	for i in range(SquadManager.soldiers.size()):
		var dot := Label.new()
		dot.text             = "⬛"
		dot.position         = Vector2(i * 22, 0)
		dot.add_theme_font_size_override("font_size", 16)
		_squad_panel.add_child(dot)

# ═══════════════════════════════════════════════════════════════════════════
# DEATH SCREEN BUILD
# ═══════════════════════════════════════════════════════════════════════════
func _build_death_screen() -> void:
	_death_screen         = Control.new()
	_death_screen.name    = "DeathScreen"
	_death_screen.anchor_right  = 1.0
	_death_screen.anchor_bottom = 1.0
	_death_screen.visible = false
	add_child(_death_screen)

	# Dark overlay
	var bg := ColorRect.new()
	bg.anchor_right  = 1.0
	bg.anchor_bottom = 1.0
	bg.color         = Color(0, 0, 0, 0.0)
	_death_screen.add_child(bg)

	# Soldier name
	_dead_name_label           = _make_label("", 16)
	_dead_name_label.anchor_right  = 1.0
	_dead_name_label.anchor_top    = 0.5
	_dead_name_label.anchor_bottom = 0.5
	_dead_name_label.position      = Vector2(0, -80)
	_dead_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dead_name_label.modulate      = Color(0.7, 0.7, 0.7)
	_death_screen.add_child(_dead_name_label)

	# Quote
	_quote_label                = _make_label("", 17, false, true)
	_quote_label.anchor_right   = 1.0
	_quote_label.anchor_top     = 0.5
	_quote_label.anchor_bottom  = 0.5
	_quote_label.size           = Vector2(0, 120)
	_quote_label.position       = Vector2(0, -30)
	_quote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quote_label.autowrap_mode  = TextServer.AUTOWRAP_WORD
	_death_screen.add_child(_quote_label)

	# Next soldier hint
	var hint := _make_label("Продолжение...", 13)
	hint.anchor_right   = 1.0
	hint.anchor_top     = 0.5
	hint.anchor_bottom  = 0.5
	hint.position       = Vector2(0, 70)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate       = Color(0.5, 0.5, 0.5)
	_death_screen.add_child(hint)

# ═══════════════════════════════════════════════════════════════════════════
# MEMORIAL SCREEN BUILD
# ═══════════════════════════════════════════════════════════════════════════
func _build_memorial_screen() -> void:
	_memorial_screen        = Control.new()
	_memorial_screen.name   = "MemorialScreen"
	_memorial_screen.anchor_right  = 1.0
	_memorial_screen.anchor_bottom = 1.0
	_memorial_screen.visible = false
	add_child(_memorial_screen)

	var bg := ColorRect.new()
	bg.anchor_right  = 1.0
	bg.anchor_bottom = 1.0
	bg.color         = Color(0.04, 0.04, 0.05, 0.96)
	_memorial_screen.add_child(bg)

	_memorial_title           = _make_label("ПАВШИЕ В БОЮ", 26, true)
	_memorial_title.anchor_right  = 1.0
	_memorial_title.position  = Vector2(0, 60)
	_memorial_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_memorial_title.modulate  = Color(0.75, 0.65, 0.3)
	_memorial_screen.add_child(_memorial_title)

	var location_lbl := _make_label("Брестская крепость · Июнь 1941", 15)
	location_lbl.anchor_right = 1.0
	location_lbl.position     = Vector2(0, 100)
	location_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	location_lbl.modulate     = Color(0.6, 0.6, 0.65)
	_memorial_screen.add_child(location_lbl)

	_memorial_list            = RichTextLabel.new()
	_memorial_list.bbcode_enabled = true
	_memorial_list.anchor_right  = 1.0
	_memorial_list.anchor_bottom = 1.0
	_memorial_list.position      = Vector2(200, 160)
	_memorial_list.size          = Vector2(-400, -200)
	_memorial_list.scroll_active = true
	_memorial_screen.add_child(_memorial_list)

	var close_btn              := Button.new()
	close_btn.text             = "Они сражались. Помни их имена."
	close_btn.anchor_right     = 1.0
	close_btn.anchor_top       = 1.0
	close_btn.anchor_bottom    = 1.0
	close_btn.position         = Vector2(0, -60)
	close_btn.size             = Vector2(0, 48)
	close_btn.pressed.connect(func(): _memorial_screen.visible = false)
	_memorial_screen.add_child(close_btn)

# ═══════════════════════════════════════════════════════════════════════════
# GAME OVER BUILD
# ═══════════════════════════════════════════════════════════════════════════
func _build_game_over_screen() -> void:
	_game_over_screen        = Control.new()
	_game_over_screen.name   = "GameOverScreen"
	_game_over_screen.anchor_right  = 1.0
	_game_over_screen.anchor_bottom = 1.0
	_game_over_screen.visible = false
	add_child(_game_over_screen)

	var bg := ColorRect.new()
	bg.anchor_right  = 1.0
	bg.anchor_bottom = 1.0
	bg.color         = Color(0.03, 0.03, 0.04, 0.97)
	_game_over_screen.add_child(bg)

	var title := _make_label("ОТРЯД УНИЧТОЖЕН", 36, true)
	title.anchor_right  = 1.0
	title.anchor_top    = 0.4
	title.anchor_bottom = 0.4
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.modulate      = Color(0.8, 0.15, 0.1)
	_game_over_screen.add_child(title)

	var sub := _make_label("Они не вернулись.", 18, false, true)
	sub.anchor_right = 1.0
	sub.anchor_top   = 0.4
	sub.anchor_bottom= 0.4
	sub.position     = Vector2(0, 50)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate     = Color(0.7, 0.65, 0.55)
	_game_over_screen.add_child(sub)

	var btn := Button.new()
	btn.text         = "Начать заново"
	btn.anchor_right = 1.0
	btn.anchor_top   = 0.6
	btn.anchor_bottom= 0.6
	btn.size         = Vector2(0, 48)
	btn.pressed.connect(func(): get_tree().reload_current_scene())
	_game_over_screen.add_child(btn)

# ═══════════════════════════════════════════════════════════════════════════
# PUBLIC METHODS (called by SquadManager)
# ═══════════════════════════════════════════════════════════════════════════
func show_death_quote(soldier: SoldierBase) -> void:
	_dead_name_label.text = "† " + soldier.soldier_name
	_quote_label.text     = DEATH_QUOTES[randi() % DEATH_QUOTES.size()]
	_death_screen.visible = true
	# Fade in
	var tween := create_tween()
	tween.tween_property(_death_screen.get_child(0), "color",
		Color(0,0,0,0.75), 0.4)
	# Auto-hide after 2.4s
	get_tree().create_timer(2.4).timeout.connect(func():
		var t2 := create_tween()
		t2.tween_property(_death_screen.get_child(0), "color",
			Color(0,0,0,0.0), 0.3)
		t2.tween_callback(func(): _death_screen.visible = false)
	)

func show_memorial(mission_name: String = "Брестская крепость") -> void:
	_memorial_title.text = "ПАВШИЕ В БОЮ — " + mission_name.to_upper()
	_memorial_list.clear()
	var fallen := MemorialLog.get_fallen_this_mission()
	if fallen.is_empty():
		_memorial_list.append_text("[center][color=#888888]Все выжили.[/color][/center]")
	else:
		_memorial_list.append_text("[center]")
		for record in fallen:
			var name_str: String = record.get("name", "—")
			var is_vet: bool     = record.get("is_veteran", false)
			if is_vet:
				_memorial_list.append_text(
					"[color=#FFD700]✦ " + name_str + " ✦[/color]\n"
				)
			else:
				_memorial_list.append_text(
					"[color=#CCCCCC]" + name_str + "[/color]\n"
				)
		_memorial_list.append_text(
			"\n[color=#666666][i]Они сражались. Они не вернулись.[/i][/color]"
		)
		_memorial_list.append_text("[/center]")
	_memorial_screen.visible = true

func show_game_over() -> void:
	_game_over_screen.visible = true

# ═══════════════════════════════════════════════════════════════════════════
# PER-FRAME HUD UPDATE
# ═══════════════════════════════════════════════════════════════════════════
func _process(_delta: float) -> void:
	if not _hud.visible:
		return
	var s := SquadManager.active_soldier
	if s == null or not is_instance_valid(s):
		return

	_hp_bar.max_value = s.max_hp
	_hp_bar.value     = s.hp

	if "ammo" in s:
		_ammo_label.text = str(s.ammo) + " / " + str(s.max_ammo)
	else:
		_ammo_label.text = "∞"

	# Squad dots — colour by alive/dead/active
	var dots := _squad_panel.get_children()
	for i in range(dots.size()):
		if i >= SquadManager.soldiers.size(): break
		var soldier := SquadManager.soldiers[i]
		var dot: Label = dots[i]
		if not is_instance_valid(soldier) or soldier.is_dead:
			dot.modulate = Color(0.5, 0.1, 0.1)
		elif i == SquadManager.active_index:
			dot.modulate = Color(0.3, 0.9, 0.3)
		else:
			dot.modulate = Color(0.7, 0.7, 0.7)

	# Memorial hotkey
	if Input.is_action_just_pressed("show_memorial"):
		show_memorial()

# ═══════════════════════════════════════════════════════════════════════════
# CALLBACKS
# ═══════════════════════════════════════════════════════════════════════════
func _on_soldier_changed(soldier: SoldierBase) -> void:
	_name_label.text     = soldier.soldier_name
	_rank_label.text     = soldier.get_rank_title()
	_veteran_badge.visible = soldier.is_veteran_name
	_rebuild_squad_dots()

# ═══════════════════════════════════════════════════════════════════════════
# HELPERS
# ═══════════════════════════════════════════════════════════════════════════
func _make_label(text_val: String, font_size: int,
		bold: bool = false, italic: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.add_theme_font_size_override("font_size", font_size)
	if bold:   lbl.add_theme_color_override("font_color", Color.WHITE)
	if italic: lbl.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7))
	return lbl

func _make_panel(pos: Vector2, size: Vector2, bg: Color) -> PanelContainer:
	var panel      := PanelContainer.new()
	panel.position = pos
	panel.size     = size
	var style      := StyleBoxFlat.new()
	style.bg_color = bg
	style.corner_radius_top_left     = 6
	style.corner_radius_top_right    = 6
	style.corner_radius_bottom_left  = 6
	style.corner_radius_bottom_right = 6
	panel.add_theme_stylebox_override("panel", style)
	return panel
