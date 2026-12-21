class_name BossDashState
extends BossState
## High-speed gap-closing dash into crimson thrust or amber fencing follow-up.

var _timer: float = 0.26
var _followup: StringName = &"amber"


func enter(_msg: Dictionary = {}) -> void:
	var ratio := hp_ratio()
	if brain:
		brain.consume_dash_cd(ratio)
	var player := get_player()
	if player:
		motion.face_toward(player.global_position.x, 0.2)
	_followup = &"crimson" if boss.rng.randf() < (0.42 if is_p2() else 0.28) else &"amber"
	_timer = brain.dash_close_duration if brain else 0.26
	boss.play_locomotion(boss.clip_dodge_fwd, false, 1.35, 0.05)
	CombatQuery.play_sfx(boss, &"dash_burst", -7.0, 0.05)
	var pvfx := CombatQuery.get_player_vfx(boss)
	if pvfx:
		pvfx.spawn_dust_puff(boss.global_position, float(motion.facing), 3)


func physics_update(delta: float) -> void:
	_timer -= delta
	var player := get_player()
	if player:
		motion.face_toward(player.global_position.x, 0.20)
	var dash_spd := brain.dash_close_speed if brain else 12.2
	motion.move_x(float(motion.facing) * dash_spd * delta)
	var abs_dx := absf(player.global_position.x - boss.global_position.x) if player else 99.0
	if abs_dx <= 1.75 or _timer <= 0.0:
		combo.clear()
		combo.enqueue_category(&"dash_followup_crimson" if _followup == &"crimson" else &"dash_followup_amber", is_p2())
		boss.start_next_combo()
