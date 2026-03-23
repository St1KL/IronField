## soldier_base.gd
## Base class for all soldiers (player, ally, enemy).
## Handles HP, name, faction, death event.

class_name SoldierBase
extends CharacterBody3D

signal soldier_died(soldier: SoldierBase)

# ── Identity ──────────────────────────────────────────────────────────────
@export var soldier_name: String = "Солдат"
@export var faction: String = "USSR"   # USSR | UK | USA | DE
@export var is_veteran_name: bool = false

# ── Stats ─────────────────────────────────────────────────────────────────
@export var max_hp: float = 100.0
var hp: float = 100.0
var missions_survived: int = 0

# ── State ─────────────────────────────────────────────────────────────────
var is_dead: bool = false
var is_player_controlled: bool = false

# Derived accuracy modifier based on experience
var accuracy_spread_mult: float = 1.0   # 1.0 = normal, <1 = better, >1 = worse

func _ready() -> void:
	hp = max_hp
	_apply_experience()

func _apply_experience() -> void:
	if missions_survived == 0:
		accuracy_spread_mult = 1.5    # rookie: worse aim
	elif missions_survived <= 2:
		accuracy_spread_mult = 1.0    # normal
	else:
		accuracy_spread_mult = 0.7    # veteran: tighter spread

func get_rank_title() -> String:
	if missions_survived == 0:
		return "Новобранец"
	elif missions_survived <= 2:
		return "Боец"
	else:
		return "Ветеран"

# ── Damage ────────────────────────────────────────────────────────────────
func take_damage(amount: float) -> void:
	if is_dead:
		return
	hp -= amount
	if hp <= 0.0:
		hp = 0.0
		die()

func die() -> void:
	if is_dead:
		return
	is_dead = true
	is_player_controlled = false
	soldier_died.emit(self)
	_on_death_visual()

func _on_death_visual() -> void:
	# Tint the mesh red and disable collision
	for child in get_children():
		if child is MeshInstance3D:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.6, 0.1, 0.1, 0.7)
			mat.flags_transparent = true
			child.set_surface_override_material(0, mat)
	$CollisionShape3D.disabled = true
	await get_tree().create_timer(3.0).timeout
	queue_free()
