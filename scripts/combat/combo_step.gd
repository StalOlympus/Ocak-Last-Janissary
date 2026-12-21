class_name ComboStep
extends Resource
## Single attack step inside a ComboSet, with optional Phase 2 clip/timing overrides.

@export var clip: StringName = &"08_amber_heavy_combo_1"
@export var crimson: bool = false
@export var lunge_speed: float = 5.5
@export var telegraph_duration: float = 0.46
@export var strike_duration: float = 0.24
@export_range(0.0, 1.0) var phase1_chance: float = 1.0
@export_range(0.0, 1.0) var phase2_chance: float = 1.0

@export_group("Phase 2 Variant")
@export var has_phase2_variant: bool = false
@export var phase2_clip: StringName = &""
@export var phase2_crimson: bool = false
@export var phase2_lunge_speed: float = 5.5
@export var phase2_telegraph_duration: float = 0.46
@export var phase2_strike_duration: float = 0.24


func should_include(is_p2: bool, rng: RandomNumberGenerator) -> bool:
	var chance := phase2_chance if is_p2 else phase1_chance
	if chance >= 0.999:
		return true
	if chance <= 0.001:
		return false
	return rng.randf() < chance


func to_step_dict(is_p2: bool) -> Dictionary:
	if is_p2 and has_phase2_variant:
		return {
			"clip": phase2_clip if not phase2_clip.is_empty() else clip,
			"crimson": phase2_crimson,
			"lunge": phase2_lunge_speed,
			"telegraph": phase2_telegraph_duration,
			"strike": phase2_strike_duration,
		}
	return {
		"clip": clip,
		"crimson": crimson,
		"lunge": lunge_speed,
		"telegraph": telegraph_duration,
		"strike": strike_duration,
	}
