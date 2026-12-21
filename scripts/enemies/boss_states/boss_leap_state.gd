class_name BossLeapState
extends BossState
## Crimson parabolic leap slam state: telegraph windup -> airborne arc -> shockwave slam.

enum Phase { WINDUP, AIRBORNE, SLAM }

var _phase: Phase = Phase.WINDUP
var _timer: float = 0.34
var _target_x: float = 0.0
var _target_y: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	if brain:
		brain.consume_leap_cd(hp_ratio())
	_phase = Phase.WINDUP
	_timer = 0.34
	var player := get_player()
	if player:
		motion.face_toward(player.global_position.x, 0.2)
		_target_x = motion.clamp_x(player.global_position.x - float(motion.facing) * 0.45)
		_target_y = motion.floor_for(player.global_position.y)
	else:
		_target_x = boss.global_position.x
		_target_y = motion.ground_y
	weapon_glow.set_signal(true, true, is_p2())
	telegraph_vfx.spawn_telegraph(true, motion.facing)
	strike.disable()
	if stepped_anim:
		stepped_anim.play_normalized_segment(boss.clip_leap_slam, 0.0, 0.24, 0.34, 0.06)
	CombatQuery.play_sfx(boss, &"telegraph_crimson", -5.0, 0.03)


func exit() -> void:
	telegraph_vfx.clear_telegraph()
	strike.disable()


func physics_update(delta: float) -> void:
	var player := get_player()
	match _phase:
		Phase.WINDUP:
			_timer -= delta
			if player:
				motion.face_toward(player.global_position.x, 0.20)
				_target_x = motion.clamp_x(player.global_position.x - float(motion.facing) * 0.45)
				_target_y = motion.floor_for(player.global_position.y)
			if _timer <= 0.0:
				_launch_airborne()
		Phase.AIRBORNE:
			_timer -= delta
			motion.step_x(delta)
			if not motion.is_airborne or _timer <= 0.0:
				_land_slam(player)
		Phase.SLAM:
			strike.check_radius_hit(player, boss.global_position)
			_timer -= delta
			if _timer <= 0.0:
				strike.disable()
				if boss.is_boss_encounter and is_p2() and player and absf(player.global_position.x - boss.global_position.x) <= 2.65 and boss.rng.randf() < 0.60 and combo.enqueue_category(&"leap_followup", true):
					boss.start_next_combo(0.38)
					return
				weapon_glow.set_signal(false, false, is_p2())
				tokens.release()
				if boss.try_execute_pending_reaction():
					return
				var rec := 0.30 if (boss.is_boss_encounter and is_p2()) else (0.36 if is_p2() else 0.44)
				transition(&"Idle", {"recovery": rec})


func _launch_airborne() -> void:
	var apex_y := maxf(boss.global_position.y, _target_y) + (0.36 if absf(_target_y - boss.global_position.y) > 0.2 else 1.15)
	var flight_t := motion.launch_arc(_target_x, _target_y, apex_y, 12.5)
	_phase = Phase.AIRBORNE
	_timer = flight_t + 0.35
	telegraph_vfx.clear_telegraph()
	if stepped_anim:
		stepped_anim.play_normalized_segment(boss.clip_leap_slam, 0.24, 0.68, flight_t, 0.04)
	var pvfx := CombatQuery.get_player_vfx(boss)
	if pvfx:
		pvfx.spawn_dust_puff(boss.global_position, float(motion.facing), 4)
	CombatQuery.play_sfx(boss, &"footstep_jump", -5.0, 0.04)


func _land_slam(player: Node3D) -> void:
	motion.land(motion.target_floor_y)
	_phase = Phase.SLAM
	_timer = 0.22
	strike.hit_player_this_swing = false
	weapon_glow.set_signal(true, true, is_p2())
	if stepped_anim:
		stepped_anim.play_normalized_segment(boss.clip_leap_slam, 0.68, 0.96, 0.22, 0.03)
	telegraph_vfx.spawn_slash(true, motion.facing, boss.global_position, boss.get_parent() as Node3D)
	var pvfx := CombatQuery.get_player_vfx(boss)
	if pvfx:
		pvfx.spawn_dust_puff(boss.global_position, float(motion.facing), 5)
	if player and player.has_method("request_camera_trauma"):
		player.call("request_camera_trauma", 0.28)
	CombatQuery.play_sfx(boss, &"footstep_land", -3.0, 0.04)
	CombatQuery.play_sfx(boss, &"slash_heavy", -4.0)
	strike.check_radius_hit(player, boss.global_position)
