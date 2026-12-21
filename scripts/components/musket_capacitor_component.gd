class_name MusketCapacitorComponent
extends Node

signal pips_changed(current_pips: float, max_pips: float)
signal tier_changed(tier: int, tier_name: String)

@export var max_pips: float = 1.0
@export var start_pips: float = 0.0
@export var cost_per_shot: float = 1.0
@export var quick_shot_cost: float = 0.50
@export var quick_shot_damage: int = 55
@export var quick_shot_posture: int = 22
@export var shot_damage: int = 115
@export var boss_posture_damage: int = 45
@export var piercing: bool = true
@export var passive_regen_per_sec: float = 0.0

var current_pips: float = 0.0
var _room_snapshot: float = 0.0
var _last_tier: int = 0


func _ready() -> void:
	current_pips = clampf(start_pips, 0.0, max_pips)
	_last_tier = get_tier()
	pips_changed.emit(current_pips, max_pips)
	tier_changed.emit(_last_tier, get_tier_name())


func _process(delta: float) -> void:
	if passive_regen_per_sec > 0.0 and current_pips < max_pips:
		add_charge(passive_regen_per_sec * delta)


func can_fire() -> bool:
	return current_pips >= cost_per_shot - 0.001


func can_quick_fire() -> bool:
	return current_pips >= quick_shot_cost - 0.001


func consume_quick_shot() -> bool:
	if not can_quick_fire():
		return false
	current_pips = maxf(0.0, current_pips - quick_shot_cost)
	_emit_changes()
	return true


func consume_shot() -> bool:
	if not can_fire():
		return false
	current_pips = maxf(0.0, current_pips - cost_per_shot)
	_emit_changes()
	return true


func add_charge(amount: float) -> void:
	if amount <= 0.0:
		return
	var next_val := clampf(current_pips + amount, 0.0, max_pips)
	if not is_equal_approx(next_val, current_pips):
		current_pips = next_val
		_emit_changes()


func lose_charge(amount: float) -> void:
	if amount <= 0.0:
		return
	var next_val := clampf(current_pips - amount, 0.0, max_pips)
	if not is_equal_approx(next_val, current_pips):
		current_pips = next_val
		_emit_changes()


func snapshot_room_charge() -> void:
	_room_snapshot = current_pips


func restore_room_charge() -> void:
	current_pips = clampf(_room_snapshot, 0.0, max_pips)
	_emit_changes()


func get_tier() -> int:
	if current_pips >= cost_per_shot - 0.001:
		return 3
	if current_pips >= 0.65:
		return 2
	if current_pips >= 0.30:
		return 1
	return 0


func get_tier_name() -> String:
	match get_tier():
		1:
			return "İKİ İLERİ"
		2:
			return "HÜCUM"
		3:
			return "KAZAN OVERDRIVE"
		_:
			return "SESSİZLİK"


func get_melee_speed_mult() -> float:
	match get_tier():
		1:
			return 1.08
		2:
			return 1.16
		3:
			return 1.22
		_:
			return 1.0


func get_filled_pips() -> int:
	return 1 if can_fire() else 0


func get_pips_display() -> String:
	if can_fire():
		return "[KAZAN 100% ◆ TÜFEK READY]"
	var pct := int(round((current_pips / maxf(0.01, max_pips)) * 100.0))
	return "[%s %d%%]" % [get_tier_name(), pct]


func _emit_changes() -> void:
	pips_changed.emit(current_pips, max_pips)
	var next_tier := get_tier()
	if next_tier != _last_tier:
		_last_tier = next_tier
		tier_changed.emit(next_tier, get_tier_name())
