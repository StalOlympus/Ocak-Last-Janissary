class_name BossMoveset
extends Resource
## Data-driven boss attack library storing categorized ComboSet chains and timing tunings.

@export var combo_sets: Array[ComboSet] = []
@export var default_amber_telegraph: float = 0.46
@export var default_crimson_telegraph: float = 0.58
@export var default_strike_duration: float = 0.24
@export var phase2_telegraph_mult: float = 0.93
@export var min_telegraph_floor: float = 0.34


func get_sets(category: StringName) -> Array[ComboSet]:
	var out: Array[ComboSet] = []
	for combo_set in combo_sets:
		if combo_set and combo_set.category == category:
			out.append(combo_set)
	return out
