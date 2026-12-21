class_name BossTraverseState
extends BossState
## Catwalk-to-ground drop and ground-to-catwalk vault vertical traversal state.

var _timer: float = 0.75
var _dest_y: float = 0.0
var _recovery: float = 0.14


func enter(msg: Dictionary = {}) -> void:
	var mode: StringName = msg.get("mode", &"drop")
	var player := get_player()
	if mode == &"vault":
		if player:
			motion.face_toward(player.global_position.x, 0.2)
		var target_x := motion.clamp_x(player.global_position.x - float(motion.facing) * 0.9) if player else boss.global_position.x
		var flight_t := motion.launch_arc(target_x, motion.catwalk_y, motion.catwalk_y + 0.36, 9.5)
		_dest_y = motion.catwalk_y
		_recovery = 0.16
		_timer = flight_t + 0.30
		if stepped_anim:
			stepped_anim.play_normalized_segment(boss.clip_leap_slam, 0.24, 0.68, flight_t, 0.05)
		var pvfx := CombatQuery.get_player_vfx(boss)
		if pvfx:
			pvfx.spawn_dust_puff(boss.global_position, float(motion.facing), 3)
		CombatQuery.play_sfx(boss, &"footstep_jump", -6.0, 0.05)
	else:
		motion.target_floor_y = motion.ground_y
		motion.is_airborne = true
		motion.vel_y = -4.5
		motion.vel_x = clampf((player.global_position.x - boss.global_position.x) * 2.4, -5.2, 5.2) if player else 0.0
		_dest_y = motion.ground_y
		_recovery = 0.14
		_timer = 0.75
		if stepped_anim:
			stepped_anim.play_normalized_segment(boss.clip_leap_slam, 0.50, 0.68, 0.20, 0.05)
		CombatQuery.play_sfx(boss, &"footstep_jump", -8.0, 0.05)


func physics_update(delta: float) -> void:
	_timer -= delta
	motion.step_x(delta)
	if not motion.is_airborne or _timer <= 0.0:
		motion.land(_dest_y)
		if stepped_anim:
			stepped_anim.play_normalized_segment(boss.clip_leap_slam, 0.70, 0.94, 0.16, 0.04)
		var pvfx := CombatQuery.get_player_vfx(boss)
		if pvfx:
			pvfx.spawn_dust_puff(boss.global_position, float(motion.facing), 4)
		CombatQuery.play_sfx(boss, &"footstep_land", -5.0, 0.04)
		transition(&"Idle", {"recovery": _recovery})
