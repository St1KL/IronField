## postprocess_controller.gd
## Dynamically tweens WorldEnvironment parameters between
## "peaceful" and "combat" states based on nearby enemy activity.
## Attach to any Node3D in the main scene, or call from main.gd.

extends Node

@export var transition_duration: float = 1.5

# WorldEnvironment reference (set from main.gd or via @onready)
var _we: WorldEnvironment = null

# State presets
const STATE_PEACEFUL := {
	"saturation": 0.90,
	"brightness": 1.10,
	"fog_density": 0.002,
	"ambient_energy": 0.80,
}

const STATE_COMBAT := {
	"saturation": 0.70,
	"brightness": 0.85,
	"fog_density": 0.006,
	"ambient_energy": 0.50,
}

var _in_combat: bool = false
var _check_timer: float = 0.0
const CHECK_INTERVAL := 0.5   # seconds between combat checks

func init(world_env: WorldEnvironment) -> void:
	_we = world_env

func _process(delta: float) -> void:
	if _we == null:
		return
	_check_timer -= delta
	if _check_timer > 0.0:
		return
	_check_timer = CHECK_INTERVAL
	_update_combat_state()

func _update_combat_state() -> void:
	# We're "in combat" if any enemy is in ALERT/SHOOT/RETREAT state
	var enemies := get_tree().get_nodes_in_group("enemies")
	var combat_detected := false
	for e in enemies:
		if e is AIEnemy and not e.is_dead:
			if e.state != AIEnemy.State.PATROL:
				combat_detected = true
				break

	if combat_detected == _in_combat:
		return   # no change needed

	_in_combat = combat_detected
	_tween_to(_in_combat and STATE_COMBAT or STATE_PEACEFUL)

func _tween_to(preset: Dictionary) -> void:
	if _we == null or _we.environment == null:
		return
	var env := _we.environment
	var tween := get_tree().create_tween().set_parallel(true)

	tween.tween_method(
		func(v: float): env.adjustment_saturation = v,
		env.adjustment_saturation,
		preset["saturation"],
		transition_duration
	)
	tween.tween_method(
		func(v: float): env.adjustment_brightness = v,
		env.adjustment_brightness if "adjustment_brightness" in env else 1.0,
		preset["brightness"],
		transition_duration
	)
	tween.tween_method(
		func(v: float): env.fog_density = v,
		env.fog_density,
		preset["fog_density"],
		transition_duration
	)
	tween.tween_method(
		func(v: float): env.ambient_light_energy = v,
		env.ambient_light_energy,
		preset["ambient_energy"],
		transition_duration
	)
