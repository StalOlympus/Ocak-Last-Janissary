class_name InputComponent
extends Node

@export var buffer_duration: float = 0.14

var move_axis: float = 0.0
var aim_up_held: bool = false
var crouch_held: bool = false
var jump_held: bool = false
var attack_held: bool = false
var parry_held: bool = false

var _jump_buf: float = 0.0
var _dash_buf: float = 0.0
var _attack_buf: float = 0.0
var _parry_buf: float = 0.0
var _musket_buf: float = 0.0
var _flask_buf: float = 0.0
var _guard_break_buf: float = 0.0
var _f_was_held: bool = false
var _mmb_was_held: bool = false
var _attack_hold_time: float = 0.0
var _guard_break_triggered: bool = false


func _process(delta: float) -> void:
	move_axis = Input.get_axis(&"move_left", &"move_right")
	aim_up_held = Input.is_action_pressed(&"aim_up")
	crouch_held = Input.is_action_pressed(&"crouch")
	jump_held = Input.is_action_pressed(&"jump")
	attack_held = Input.is_action_pressed(&"attack_melee")
	parry_held = Input.is_action_pressed(&"parry")

	var f_held := Input.is_key_pressed(KEY_F)
	var mmb_held := Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE)
	if (f_held and not _f_was_held) or (mmb_held and not _mmb_was_held):
		_guard_break_buf = buffer_duration
	else:
		_guard_break_buf = maxf(0.0, _guard_break_buf - delta)
	_f_was_held = f_held
	_mmb_was_held = mmb_held

	if attack_held:
		_attack_hold_time += delta
	else:
		_attack_hold_time = 0.0
		_guard_break_triggered = false

	if Input.is_action_just_pressed(&"jump"):
		_jump_buf = buffer_duration
	else:
		_jump_buf = maxf(0.0, _jump_buf - delta)

	if Input.is_action_just_pressed(&"dash"):
		_dash_buf = buffer_duration
	else:
		_dash_buf = maxf(0.0, _dash_buf - delta)

	if Input.is_action_just_pressed(&"attack_melee"):
		_attack_buf = buffer_duration
	else:
		_attack_buf = maxf(0.0, _attack_buf - delta)

	if Input.is_action_just_pressed(&"parry"):
		_parry_buf = buffer_duration
	else:
		_parry_buf = maxf(0.0, _parry_buf - delta)

	if Input.is_action_just_pressed(&"fire_musket"):
		_musket_buf = buffer_duration
	else:
		_musket_buf = maxf(0.0, _musket_buf - delta)

	if Input.is_action_just_pressed(&"use_flask"):
		_flask_buf = buffer_duration
	else:
		_flask_buf = maxf(0.0, _flask_buf - delta)


func consume_jump() -> bool:
	if _jump_buf > 0.0:
		_jump_buf = 0.0
		return true
	return false


func consume_dash() -> bool:
	if _dash_buf > 0.0:
		_dash_buf = 0.0
		return true
	return false


func consume_attack() -> bool:
	if _attack_buf > 0.0:
		_attack_buf = 0.0
		return true
	return false


func has_attack_buffered() -> bool:
	return _attack_buf > 0.0


func consume_guard_break(hold_threshold: float = 0.24) -> bool:
	if _guard_break_buf > 0.0:
		_guard_break_buf = 0.0
		_attack_buf = 0.0
		return true
	if attack_held and not _guard_break_triggered and _attack_hold_time >= hold_threshold:
		_guard_break_triggered = true
		_attack_buf = 0.0
		return true
	return false


func consume_parry() -> bool:
	if _parry_buf > 0.0:
		_parry_buf = 0.0
		return true
	return false


func consume_musket() -> bool:
	if _musket_buf > 0.0:
		_musket_buf = 0.0
		return true
	return false


func consume_flask() -> bool:
	if _flask_buf > 0.0:
		_flask_buf = 0.0
		return true
	return false
