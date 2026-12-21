class_name BossGuardState
extends BossState
## Active defensive stance that deflects light attacks into ripostes or breaks on guard-breakers.

var _timer: float = 0.72
var _riposte_ready: bool = false
var _deflect_timer: float = 0.0
var _shield_vfx: GuardShieldVFX


func enter(_msg: Dictionary = {}) -> void:
	_timer = 0.72
	_riposte_ready = false
	_deflect_timer = 0.0
	weapon_glow.set_signal(false, false, is_p2())
	boss.play_locomotion(boss.clip_block, true, 1.0, 0.06)
	_ensure_shield().activate(motion.facing)


func exit() -> void:
	if _shield_vfx and is_instance_valid(_shield_vfx):
		_shield_vfx.deactivate()


func physics_update(delta: float) -> void:
	_timer -= delta
	var player := get_player()
	if player:
		motion.face_toward(player.global_position.x, 0.25)

	if _riposte_ready:
		_deflect_timer -= delta
		if _deflect_timer <= 0.0:
			_riposte_ready = false
			if tokens.acquire():
				combo.clear()
				combo.enqueue_category(&"riposte", is_p2())
				boss.start_next_combo()
			else:
				weapon_glow.set_signal(false, false, is_p2())
				transition(&"Idle", {"recovery": 0.20})
	elif _timer <= 0.0:
		weapon_glow.set_signal(false, false, is_p2())
		if player and absf(player.global_position.x - boss.global_position.x) <= 2.35 and tokens.acquire():
			combo.clear()
			combo.enqueue_category(&"guard_expire", is_p2())
			boss.start_next_combo()
		else:
			tokens.release()
			transition(&"Idle", {"recovery": 0.24})


func on_blocked(posture_damage: int, hit_pos: Vector3, from_dir: Vector3) -> bool:
	if health and health.is_dead:
		return false
	if absf(from_dir.x) > 0.05 and from_dir.x * float(motion.facing) > 0.0:
		return false

	if posture_damage >= 35:
		_riposte_ready = false
		_deflect_timer = 0.0
		tokens.release()
		weapon_glow.set_signal(false, false, is_p2())
		if _shield_vfx and is_instance_valid(_shield_vfx):
			_shield_vfx.shatter()
		var shatter_vfx := CombatQuery.get_player_vfx(boss)
		if shatter_vfx:
			shatter_vfx.spawn_guard_shatter(hit_pos, -motion.facing)
		CombatQuery.play_sfx(boss, &"posture_break", -3.0, 0.04)
		if health:
			boss.posture_decay.reset_decay()
			health.current_posture += 18
			if health.current_posture >= health.max_posture:
				health.current_posture = 0
				boss.trigger_posture_broken()
				return false
		transition(&"Stagger", {"duration": boss.stagger_time * 1.15, "blend": 0.08, "speed": 1.0})
		return false

	if health:
		boss.posture_decay.reset_decay()
		health.current_posture += int(float(posture_damage) * 0.5)
		if health.current_posture >= health.max_posture:
			health.current_posture = 0
			boss.trigger_posture_broken()
			return true

	if _shield_vfx and is_instance_valid(_shield_vfx):
		_shield_vfx.pulse_hit()
	var pvfx := CombatQuery.get_player_vfx(boss)
	if pvfx:
		pvfx.spawn_hit_sparks(hit_pos, -motion.facing, false)
	CombatQuery.play_sfx(boss, &"parry_success", -4.0, 0.04, 0.85)
	if stepped_anim:
		stepped_anim.play(boss.clip_parry_deflect, false, 1.25, true, 0.04)
	_riposte_ready = true
	_deflect_timer = 0.22
	return true


func _ensure_shield() -> GuardShieldVFX:
	if _shield_vfx == null or not is_instance_valid(_shield_vfx):
		_shield_vfx = GuardShieldVFX.new()
		boss.add_child(_shield_vfx)
	return _shield_vfx
