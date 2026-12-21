class_name CombatBrainComponent
extends Node
## Tactical melee combat brain adapting gap-closing, chase-on-evade,
## anti-kiting/anti-catwalk pressure, and reactive defense for boss & elite enemies.

@export var stalk_speed: float = 3.4
@export var chase_speed: float = 6.3
@export var enraged_chase_speed: float = 6.9
@export var dash_close_speed: float = 12.2
@export var dash_close_duration: float = 0.26
@export var backstep_speed: float = 8.2
@export var backstep_duration: float = 0.24
@export var point_blank_range: float = 1.35
@export var melee_range: float = 2.15
@export var dash_min_range: float = 2.55
@export var dash_max_range: float = 5.0
@export var leap_min_range: float = 3.2
@export var leap_max_range: float = 7.2
@export var chase_on_evade_dist: float = 2.45
@export var phase2_hp_ratio: float = 0.55
@export var guard_hit_threshold: int = 3
@export var dash_cd_p1: float = 1.75
@export var dash_cd_p2: float = 1.35
@export var leap_cd_p1: float = 3.6
@export var leap_cd_p2: float = 2.8
@export var guard_cd: float = 2.8

var player_retreat_time: float = 0.0
var catwalk_camp_time: float = 0.0
var recent_hits_taken: int = 0
var pending_reaction: StringName = &""

var _hit_memory_timer: float = 0.0
var _dash_cd: float = 0.0
var _leap_cd: float = 0.0
var _backstep_cd: float = 0.0
var _guard_cd: float = 0.0
var _prev_abs_dx: float = -1.0
var _last_action: StringName = &""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func tick(delta: float, enemy_pos: Vector3, player_pos: Vector3, player_vel_x: float) -> void:
	_dash_cd = maxf(0.0, _dash_cd - delta)
	_leap_cd = maxf(0.0, _leap_cd - delta)
	_backstep_cd = maxf(0.0, _backstep_cd - delta)
	_guard_cd = maxf(0.0, _guard_cd - delta)

	if _hit_memory_timer > 0.0:
		_hit_memory_timer = maxf(0.0, _hit_memory_timer - delta)
		if _hit_memory_timer <= 0.0:
			recent_hits_taken = 0

	var dx := player_pos.x - enemy_pos.x
	var abs_dx := absf(dx)
	if abs_dx > 2.0:
		var moving_away := (dx != 0.0 and signf(player_vel_x) == signf(dx) and absf(player_vel_x) > 1.2)
		var gap_opening := (_prev_abs_dx >= 0.0 and (abs_dx - _prev_abs_dx) > 0.35 * delta)
		if moving_away or gap_opening:
			player_retreat_time += delta
		else:
			player_retreat_time = maxf(0.0, player_retreat_time - delta * 1.4)
	else:
		player_retreat_time = maxf(0.0, player_retreat_time - delta * 2.0)
	_prev_abs_dx = abs_dx

	if player_pos.y > enemy_pos.y + 1.1:
		catwalk_camp_time += delta
	else:
		catwalk_camp_time = 0.0


func is_phase2(hp_ratio: float) -> bool:
	return hp_ratio <= phase2_hp_ratio


func get_chase_speed(hp_ratio: float) -> float:
	if is_phase2(hp_ratio) or player_retreat_time >= 0.45:
		return enraged_chase_speed
	return chase_speed


func decide_action(abs_dx: float, enemy_y: float, player_y: float, hp_ratio: float) -> StringName:
	if enemy_y > 1.0 and player_y < 1.0:
		_last_action = &"leap_slam" if (_leap_cd <= 0.0 and abs_dx <= leap_max_range) else &"drop_down"
		return _last_action

	if player_y > enemy_y + 1.1:
		if catwalk_camp_time >= 0.30 and _leap_cd <= 0.0:
			_last_action = &"leap_slam"
			return _last_action
		elif catwalk_camp_time >= 0.70:
			_last_action = &"vault_up"
			return _last_action

	if abs_dx >= leap_min_range and abs_dx <= leap_max_range and _leap_cd <= 0.0:
		var leap_chance := 0.55 if is_phase2(hp_ratio) else 0.38
		if player_retreat_time >= 0.35 or _rng.randf() < leap_chance:
			_last_action = &"leap_slam"
			return _last_action

	if abs_dx >= dash_min_range and abs_dx <= dash_max_range and _dash_cd <= 0.0:
		_last_action = &"dash_pursuit"
		return _last_action

	if abs_dx <= point_blank_range:
		if _backstep_cd <= 0.0 and _last_action != &"backstep_reset" and _rng.randf() < 0.22:
			_last_action = &"backstep_reset"
			return _last_action
		_last_action = &"close_punish" if _rng.randf() < 0.55 else &"melee_combo"
		return _last_action

	if abs_dx <= melee_range:
		var crimson_chance := 0.40 if is_phase2(hp_ratio) else 0.30
		_last_action = &"crimson_lunge" if _rng.randf() < crimson_chance else &"melee_combo"
		return _last_action

	return &"chase" if (abs_dx > 2.6 or player_retreat_time > 0.2) else &"stalk"


func should_chase_on_evade(abs_dx: float, dy: float) -> bool:
	return abs_dx > chase_on_evade_dist and absf(dy) < 1.2 and _dash_cd <= 0.4


func consume_dash_cd(hp_ratio: float) -> void:
	_dash_cd = dash_cd_p2 if is_phase2(hp_ratio) else dash_cd_p1


func consume_leap_cd(hp_ratio: float) -> void:
	_leap_cd = leap_cd_p2 if is_phase2(hp_ratio) else leap_cd_p1


func consume_backstep_cd() -> void:
	_backstep_cd = 2.8


func consume_guard_cd() -> void:
	_guard_cd = guard_cd


func consume_pending_reaction() -> StringName:
	var r := pending_reaction
	pending_reaction = &""
	return r


func on_damaged(hp_ratio: float) -> StringName:
	recent_hits_taken += 1
	_hit_memory_timer = 1.65
	var thresh := maxi(2, guard_hit_threshold - 1) if is_phase2(hp_ratio) else guard_hit_threshold
	var reaction := &"none"
	if recent_hits_taken >= thresh:
		recent_hits_taken = 0
		if _guard_cd <= 0.0:
			var roll := _rng.randf()
			if roll < 0.55:
				reaction = &"guard"
			elif roll < 0.85:
				reaction = &"counter_shove"
		if reaction == &"none" and _backstep_cd <= 0.0:
			reaction = &"backstep"
	if reaction != &"none":
		pending_reaction = reaction
	return reaction


func reset() -> void:
	player_retreat_time = 0.0
	catwalk_camp_time = 0.0
	recent_hits_taken = 0
	pending_reaction = &""
	_hit_memory_timer = 0.0
	_dash_cd = 0.0
	_leap_cd = 0.0
	_backstep_cd = 0.0
	_guard_cd = 0.0
	_prev_abs_dx = -1.0
	_last_action = &""
