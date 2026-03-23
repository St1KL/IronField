extends Node

# ═══════════════════════════════════════════════════════
# POST PROCESS MANAGER — динамическое настроение
# Autoload: PostProcessManager
# Совместим с Godot 4.6
# ═══════════════════════════════════════════════════════

var environment: Environment = null
var _current_mood: float = 0.0
var _tween: Tween = null

func _ready() -> void:
	call_deferred("_find_environment")

func _find_environment() -> void:
	var we = get_tree().get_first_node_in_group("world_environment")
	if we and we is WorldEnvironment:
		environment = we.environment

func update_mood(combat_intensity: float) -> void:
	var target = clamp(combat_intensity, 0.0, 1.0)
	if _tween: _tween.kill()
	_tween = create_tween()
	_tween.set_ease(Tween.EASE_IN_OUT)
	_tween.set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_apply_mood, _current_mood, target, 3.0)

func _apply_mood(t: float) -> void:
	_current_mood = t
	if not environment: return
	environment.adjustment_saturation = lerp(0.90, 0.70, t)
	environment.adjustment_brightness = lerp(1.10, 0.85, t)
	environment.adjustment_contrast   = lerp(1.05, 1.15, t)
	environment.fog_density            = lerp(0.002, 0.006, t)

func setup_foxhole_environment(env: Environment) -> void:
	environment = env

	# SSAO
	env.ssao_enabled   = true
	env.ssao_radius    = 0.8
	env.ssao_intensity = 1.5
	env.ssao_power     = 1.8

	# Туман
	env.fog_enabled            = true
	env.fog_density            = 0.002
	env.fog_aerial_perspective = 0.5

	# Цветокоррекция
	env.adjustment_enabled    = true
	env.adjustment_brightness = 1.1
	env.adjustment_contrast   = 1.05
	env.adjustment_saturation = 0.9

	# Bloom (Godot 4.6 API)
	env.glow_enabled    = true
	env.glow_intensity  = 0.3
	env.glow_bloom      = 0.1
	# glow_threshold переименован в glow_hdr_threshold в Godot 4.x
	env.glow_hdr_threshold = 0.9

	# Ambient
	env.ambient_light_color  = Color(0.44, 0.5, 0.63)
	env.ambient_light_energy = 0.5
