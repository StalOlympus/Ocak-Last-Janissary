class_name BossTelegraphState
extends BossState
## Amber (parryable) or crimson (unblockable) attack windup before transitioning to Strike.

var is_crimson: bool = false
var _timer: float = 0.46
var _split_t: float = 0.5
var _parry_window_opened: bool = false


func enter(_msg: Dictionary = {}) -> void:
	is_crimson = combo.current_crimson
	_timer = combo.current_telegraph_dur
	_parry_window_opened = false
	strike.hit_player_this_swing = false
	weapon_glow.set_signal(true, is_crimson, is_p2())
	telegraph_vfx.spawn_telegraph(is_crimson, motion.facing)
	strike.disable()
	_split_t = stepped_anim.play_windup(combo.current_clip, combo.current_telegraph_dur) if stepped_anim else 0.5
	CombatQuery.play_sfx(
		boss,
		&"telegraph_crimson" if is_crimson else &"telegraph_amber",
		-5.0 if is_crimson else -4.0,
		0.04
	)


func exit() -> void:
	telegraph_vfx.clear_telegraph()


func physics_update(delta: float) -> void:
	_timer -= delta
	var prog := 1.0 - clampf(_timer / maxf(0.05, combo.current_telegraph_dur), 0.0, 1.0)
	var player := get_player()
	if prog < 0.55 and player:
		var dx := player.global_position.x - boss.global_position.x
		if absf(dx) > 0.25:
			motion.face_toward(player.global_position.x, 0.25)
		if absf(dx) > 1.8:
			motion.move_x(float(motion.facing) * 1.8 * delta)
	if not is_crimson and not _parry_window_opened and _timer <= 0.22:
		_parry_window_opened = true
		strike.open_parry_window()
		telegraph_vfx.spawn_parry_window_flash(motion.facing)
	if _timer <= 0.0:
		transition(&"Strike", {"crimson": is_crimson, "split_t": _split_t})
