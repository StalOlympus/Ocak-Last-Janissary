class_name ComboSequencerComponent
extends Node
## Selects, queues, and pops data-driven BossMoveset combos for boss telegraph/strike states.

@export var moveset: BossMoveset

var current_clip: StringName = &""
var current_crimson: bool = false
var current_telegraph_dur: float = 0.46
var current_strike_dur: float = 0.24
var current_lunge_speed: float = 5.5

var _queue: Array[Dictionary] = []
var _cycle_indices: Dictionary = {}
var _last_picked: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func clear() -> void:
	_queue.clear()


func reset() -> void:
	_queue.clear()
	_cycle_indices.clear()
	_last_picked.clear()


func is_empty() -> bool:
	return _queue.is_empty()


func enqueue_category(category: StringName, is_p2: bool, sequential: bool = false) -> bool:
	if moveset == null:
		return false
	var candidates := moveset.get_sets(category)
	if candidates.is_empty():
		return false

	var chosen: ComboSet = null
	if sequential:
		var idx := int(_cycle_indices.get(category, 0)) % candidates.size()
		_cycle_indices[category] = idx + 1
		chosen = candidates[idx]
	else:
		chosen = _pick_weighted(candidates, category)

	if chosen == null:
		return false
	_queue.clear()
	for step in chosen.steps:
		if step and step.should_include(is_p2, _rng):
			_queue.append(step.to_step_dict(is_p2))
	return not _queue.is_empty()


func pop_next(is_p2: bool, min_telegraph: float = 0.0) -> Dictionary:
	if _queue.is_empty():
		return {}
	var entry: Dictionary = _queue.pop_front()
	var use_crimson := bool(entry.get("crimson", false))
	var default_tele := moveset.default_crimson_telegraph if (moveset and use_crimson) else (moveset.default_amber_telegraph if moveset else 0.46)
	var default_strike := moveset.default_strike_duration if moveset else 0.24
	var p2_mult := (moveset.phase2_telegraph_mult if moveset else 0.93) if is_p2 else 1.0
	var floor_t := moveset.min_telegraph_floor if moveset else 0.34
	var base_tele := float(entry.get("telegraph", default_tele))

	current_clip = entry.get("clip", &"08_amber_heavy_combo_1")
	current_crimson = use_crimson
	current_telegraph_dur = maxf(maxf(floor_t, min_telegraph), base_tele * p2_mult)
	current_strike_dur = float(entry.get("strike", default_strike))
	current_lunge_speed = float(entry.get("lunge", 5.5))
	return entry


func _pick_weighted(candidates: Array[ComboSet], category: StringName) -> ComboSet:
	var pool: Array[ComboSet] = candidates
	if candidates.size() > 1:
		var last: ComboSet = _last_picked.get(category, null) as ComboSet
		if last != null:
			var filtered: Array[ComboSet] = []
			for s in candidates:
				if s != last:
					filtered.append(s)
			if not filtered.is_empty():
				pool = filtered
	var total := 0.0
	for s in pool:
		total += maxf(0.0, s.weight)
	var picked: ComboSet = null
	if total <= 0.0:
		picked = pool[_rng.randi() % pool.size()]
	else:
		var roll := _rng.randf() * total
		var accum := 0.0
		for s in pool:
			accum += maxf(0.0, s.weight)
			if roll <= accum:
				picked = s
				break
		if picked == null:
			picked = pool[pool.size() - 1]
	_last_picked[category] = picked
	return picked
