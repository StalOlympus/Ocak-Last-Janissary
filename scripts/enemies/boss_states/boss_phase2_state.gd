class_name BossPhase2State
extends BossState
## One-time dramatic Phase II ignition flourish with non-damaging crimson shockwave spacing pushback.

const TOTAL_DURATION: float = 0.78
const BURST_TIME: float = 0.36
const PUSH_RADIUS: float = 2.75

var _elapsed: float = 0.0
var _burst_fired: bool = false


func enter(_msg: Dictionary = {}) -> void:
	_elapsed = 0.0
	_burst_fired = false
	strike.disable()
	telegraph_vfx.clear_telegraph()
	if boss.hurtbox:
		boss.hurtbox.set_deferred("monitorable", false)
	var player := get_player()
	if player:
		motion.face_toward(player.global_position.x, 0.1)
	weapon_glow.set_signal(true, true, true)
	telegraph_vfx.spawn_telegraph(true, motion.facing)
	if stepped_anim:
		stepped_anim.play(boss.clip_taunt_flourish, false, 1.35, true, 0.06)
	CombatQuery.play_sfx(boss, &"telegraph_crimson", -3.0, 0.02, 0.85)


func exit() -> void:
	if boss.hurtbox and not boss.is_dead():
		boss.hurtbox.set_deferred("monitorable", true)
	telegraph_vfx.clear_telegraph()
	weapon_glow.set_signal(false, false, true)


func physics_update(delta: float) -> void:
	_elapsed += delta
	if not _burst_fired and _elapsed >= BURST_TIME:
		_fire_burst()
	if _elapsed < TOTAL_DURATION:
		return

	var player := get_player()
	if player and absf(player.global_position.x - boss.global_position.x) >= 3.2 and tokens.acquire():
		transition(&"Dash")
	else:
		tokens.release()
		transition(&"Idle", {"recovery": 0.14})


func _fire_burst() -> void:
	_burst_fired = true
	telegraph_vfx.clear_telegraph()
	telegraph_vfx.spawn_slash(true, motion.facing, boss.global_position, boss.get_parent() as Node3D)
	var pvfx := CombatQuery.get_player_vfx(boss)
	if pvfx:
		pvfx.spawn_dust_puff(boss.global_position, float(motion.facing), 6)
		pvfx.spawn_dust_puff(boss.global_position, -float(motion.facing), 6)
	CombatQuery.play_sfx(boss, &"posture_break", -2.5, 0.02, 0.76)

	var player := get_player() as PlayerController
	if player:
		if player.time_scale:
			player.time_scale.trigger_shockwave(boss.global_position + Vector3(0.0, 1.0, 0.0), 0.044, 0.42, Color("E0283E"))
		player.request_camera_trauma(0.38)
		if absf(player.global_position.x - boss.global_position.x) < PUSH_RADIUS:
			var dir := 1.0 if player.global_position.x >= boss.global_position.x else -1.0
			player.velocity.x = dir * 8.5
