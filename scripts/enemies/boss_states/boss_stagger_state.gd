class_name BossStaggerState
extends BossState
## Parried / guard-broken knockback stagger state before recovering to Idle.

var _timer: float = 1.0
var _vel_x: float = 0.0


func enter(msg: Dictionary = {}) -> void:
	_timer = float(msg.get("duration", boss.stagger_time))
	_vel_x = float(msg.get("vel_x", 0.0))
	var clip: StringName = msg.get("clip", boss.clip_parried_break)
	var spd := float(msg.get("speed", 0.85))
	var blend := float(msg.get("blend", 0.06))
	if stepped_anim:
		stepped_anim.play(clip, false, spd, true, blend)


func exit() -> void:
	_vel_x = 0.0


func extend(min_duration: float, knockback_vx: float = NAN) -> void:
	if not is_nan(knockback_vx):
		_vel_x = knockback_vx
	_timer = maxf(_timer, min_duration)


func physics_update(delta: float) -> void:
	if absf(_vel_x) > 0.05:
		motion.move_x(_vel_x * delta)
		_vel_x = move_toward(_vel_x, 0.0, 15.0 * delta)
	_timer -= delta
	if _timer <= 0.0:
		_vel_x = 0.0
		transition(&"Idle", {"recovery": 0.35})
