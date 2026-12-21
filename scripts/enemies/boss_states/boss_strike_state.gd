class_name BossStrikeState
extends BossState
## Active attack swing with lunge motion, slash VFX, hitbox activation, and combo chaining.

var is_crimson: bool = false
var _timer: float = 0.24


func enter(msg: Dictionary = {}) -> void:
	telegraph_vfx.clear_telegraph()
	is_crimson = bool(msg.get("crimson", combo.current_crimson))
	var split_t := float(msg.get("split_t", 0.5))
	_timer = combo.current_strike_dur
	weapon_glow.set_signal(true, is_crimson, is_p2())
	strike.prime(combo.current_lunge_speed)
	strike.begin_strike(is_crimson)
	if stepped_anim:
		stepped_anim.play_strike(combo.current_clip, split_t, combo.current_strike_dur)
	telegraph_vfx.spawn_slash(is_crimson, motion.facing, boss.global_position, boss.get_parent() as Node3D)
	CombatQuery.play_sfx(boss, &"slash_heavy" if is_crimson else &"slash_light", -5.0)


func exit() -> void:
	strike.disable()


func physics_update(delta: float) -> void:
	var player := get_player()
	strike.advance_lunge(delta, player, motion.facing)
	strike.check_hit(is_crimson, motion.facing)
	_timer -= delta
	if _timer > 0.0:
		return

	strike.disable()
	if not combo.is_empty():
		if player and brain:
			var abs_dx := absf(player.global_position.x - boss.global_position.x)
			var dy := player.global_position.y - boss.global_position.y
			if brain.should_chase_on_evade(abs_dx, dy):
				combo.clear()
				weapon_glow.set_signal(false, false, is_p2())
				transition(&"Dash")
				return
		boss.start_next_combo()
		return

	weapon_glow.set_signal(false, false, is_p2())
	tokens.release()
	if boss.try_execute_pending_reaction():
		return
	var rec := (0.22 if is_p2() else 0.32) if boss.is_boss_encounter else (0.28 if is_p2() else 0.36)
	transition(&"Idle", {"recovery": rec})
