class_name BossBackstepState
extends BossState
## Disengage backstep transitioning into a leap slam or re-closing dash.

var _timer: float = 0.24


func enter(_msg: Dictionary = {}) -> void:
	if brain:
		brain.consume_backstep_cd()
	_timer = brain.backstep_duration if brain else 0.24
	boss.play_locomotion(boss.clip_dodge_back, false, 1.3, 0.06)
	CombatQuery.play_sfx(boss, &"dash_skid", -7.0, 0.05)


func physics_update(delta: float) -> void:
	_timer -= delta
	var step_spd := brain.backstep_speed if brain else 8.2
	motion.move_x(-float(motion.facing) * step_spd * delta)
	if _timer <= 0.0:
		var player := get_player()
		if player:
			var abs_dx := absf(player.global_position.x - boss.global_position.x)
			if abs_dx >= 3.0 and boss.rng.randf() < 0.5:
				transition(&"Leap")
			else:
				transition(&"Dash")
		else:
			tokens.release()
			transition(&"Idle", {"recovery": 0.25})
