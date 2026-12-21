extends PlayerState
## Cinematic iaijutsu melee and cyber-musket execution state delegating FX to ExecuteFXHelper.

const MELEE_BREATH_END: float = 0.14
const MELEE_DASH_END: float = 0.23
const MELEE_FREEZE_END: float = 0.49
const MELEE_CANCEL_MIN: float = 0.68
const MELEE_TOTAL_END: float = 0.82
const MUSKET_BLAST_AT: float = 0.18
const MUSKET_CANCEL_MIN: float = 0.52
const MUSKET_TOTAL_END: float = 0.68

var _target: Node3D
var _mode: StringName = &"melee"
var _dash_dir: int = 1
var _start_x: float = 0.0
var _exit_x: float = 0.0
var _real_elapsed: float = 0.0
var _last_usec: int = 0
var _phase: int = 0
var _afterimage_step: int = 0
var _freeze_cut_spawned: bool = false
var _freeze_cut_node: Node3D
var _detonated: bool = false


func enter(msg: Dictionary = {}) -> void:
	_target = msg.get("target") as Node3D
	_mode = msg.get("mode", &"melee")
	_real_elapsed = 0.0; _last_usec = Time.get_ticks_usec()
	_phase = 0; _afterimage_step = 0; _freeze_cut_spawned = false; _detonated = false
	_free_freeze_cut()
	player.invuln_timer = 1.6; player.velocity = Vector3.ZERO
	_dash_dir = movement.facing; _start_x = player.global_position.x
	_exit_x = clampf(_start_x + float(_dash_dir) * 2.25, player.arena_min_x, player.arena_max_x)
	if _target and is_instance_valid(_target):
		_dash_dir = 1 if (_target.global_position.x - player.global_position.x) >= 0.0 else -1
		movement.set_facing(_dash_dir)
		var off := 2.25 if _mode == &"melee" else -1.15
		_exit_x = clampf(_target.global_position.x + float(_dash_dir) * off, player.arena_min_x, player.arena_max_x)
	_exit_x = ExecuteFXHelper.clamp_exit_for_walls(player, _start_x, _exit_x)
	var target_pos := _get_target_pos()
	var focus_pos := (target_pos + player.global_position + Vector3(0.0, 0.95, 0.0)) * 0.5
	if time_scale:
		time_scale.reset_immediately()
	if _mode == &"musket":
		ExecuteFXHelper.enter_musket_cinema(player, target_pos, _dash_dir, focus_pos)
	else:
		ExecuteFXHelper.enter_melee_cinema(player, _target, _dash_dir, focus_pos)


func exit() -> void:
	_free_freeze_cut()
	if time_scale:
		time_scale.set_stage_cinema(0.0, 0.0, 0.0, Vector3.ZERO)
		if not _detonated:
			time_scale.set_execution_onebit(0.0); time_scale.reset_immediately()
	if not _detonated:
		Engine.time_scale = 1.0
		if _target and is_instance_valid(_target) and _target.has_method("is_executable") and bool(_target.call("is_executable")) and _target.has_method("on_executed"):
			_target.call("on_executed", _mode, _dash_dir)
	weapons.set_mode(WeaponLoadoutComponent.WeaponMode.SWORD_COMBAT)


func update(_delta: float) -> void:
	var now_usec := Time.get_ticks_usec()
	_real_elapsed += clampf(float(now_usec - _last_usec) / 1000000.0, 0.0, 0.05)
	_last_usec = now_usec
	player.invuln_timer = maxf(player.invuln_timer, 0.6)
	if _mode == &"musket": _update_musket_beat()
	else: _update_melee_beat()


func physics_update(delta: float) -> void:
	if not _detonated:
		player.velocity = Vector3.ZERO
		return
	movement.apply_horizontal(delta, 0.0, 0.65); movement.apply_gravity(delta); movement.commit_motion()


func _update_melee_beat() -> void:
	var target_pos := _get_target_pos()
	if _phase == 0 and _real_elapsed >= MELEE_BREATH_END:
		_phase = 1; Engine.time_scale = 1.0
		if audio: audio.play_sfx(&"dash_burst", -1.0, 0.04, 1.0); audio.play_sfx(&"slash_heavy", 0.0, 0.02, 1.12)
		anim.play_segment(&"sword_execute", 0.55, 1.85, 2.2, true)
	if _phase == 1:
		var t := clampf((_real_elapsed - MELEE_BREATH_END) / (MELEE_DASH_END - MELEE_BREATH_END), 0.0, 1.0)
		player.global_position.x = lerpf(_start_x, _exit_x, 1.0 - (1.0 - t) * (1.0 - t))
		player.reset_physics_interpolation()
		if vfx and player.model_pivot:
			if _afterimage_step == 0 and t >= 0.25: _afterimage_step = 1; vfx.spawn_dash_afterimage(player.model_pivot, Color("18D6D0"), 0.28, _dash_dir)
			if _afterimage_step == 1 and t >= 0.55: _afterimage_step = 2; vfx.spawn_dash_afterimage(player.model_pivot, Color("F5A623"), 0.28, _dash_dir)
			if _afterimage_step == 2 and t >= 0.85: _afterimage_step = 3; vfx.spawn_dash_afterimage(player.model_pivot, Color("FFFDF5"), 0.28, _dash_dir)
		if not _freeze_cut_spawned and t >= 0.50:
			_freeze_cut_spawned = true
			if vfx: _freeze_cut_node = vfx.spawn_iaijutsu_freeze_cut(target_pos, _dash_dir)
		if _real_elapsed >= MELEE_DASH_END:
			player.global_position.x = _exit_x; player.reset_physics_interpolation()
			if _afterimage_step < 3 and vfx and player.model_pivot: _afterimage_step = 3; vfx.spawn_dash_afterimage(player.model_pivot, Color("FFFDF5"), 0.28, _dash_dir)
			if not _freeze_cut_spawned and vfx: _freeze_cut_spawned = true; _freeze_cut_node = vfx.spawn_iaijutsu_freeze_cut(target_pos, _dash_dir)
			_phase = 2; Engine.time_scale = 0.05
			if time_scale:
				time_scale.set_stage_cinema(0.88, -3.2 * float(_dash_dir), 7.8, (target_pos + player.global_position + Vector3(0.0, 0.95, 0.0)) * 0.5)
				time_scale.trigger_impact_cut(0.075, Color("18D6D0")); time_scale.set_execution_onebit(1.0, Color("18D6D0"), false, false)
	if _phase == 2:
		if _target and is_instance_valid(_target) and _target.has_method("on_execution_tremble"): _target.call("on_execution_tremble", _real_elapsed)
		if _real_elapsed >= MELEE_FREEZE_END:
			_phase = 3; _detonated = true; _free_freeze_cut()
			ExecuteFXHelper.detonate_melee(player, _target, target_pos, _dash_dir)
	if _phase >= 3:
		if _real_elapsed >= MELEE_CANCEL_MIN and _try_early_cancel(): return
		if _real_elapsed >= MELEE_TOTAL_END: _exit_to_locomotion()


func _update_musket_beat() -> void:
	if _phase == 0:
		player.global_position.x = lerpf(_start_x, _exit_x, clampf(_real_elapsed / MUSKET_BLAST_AT, 0.0, 1.0))
		player.reset_physics_interpolation()
		if _real_elapsed >= MUSKET_BLAST_AT:
			_phase = 3; _detonated = true
			ExecuteFXHelper.detonate_musket(player, _target, _get_target_pos(), _dash_dir)
		return
	if _real_elapsed >= MUSKET_CANCEL_MIN and _try_early_cancel(): return
	if _real_elapsed >= MUSKET_TOTAL_END: _exit_to_locomotion()


func _try_early_cancel() -> bool:
	if input.consume_dash() and movement.can_dash(): state_machine.transition_to(&"Dash"); return true
	if absf(input.move_axis) > 0.15 and player.is_on_floor(): state_machine.transition_to(&"Run"); return true
	if input.consume_jump() and player.is_on_floor(): movement.perform_jump(); state_machine.transition_to(&"Jump"); return true
	return false


func _exit_to_locomotion() -> void:
	if not player.is_on_floor(): state_machine.transition_to(&"Fall")
	elif absf(input.move_axis) > 0.1: state_machine.transition_to(&"Run")
	else: state_machine.transition_to(&"Idle")


func _free_freeze_cut() -> void:
	if _freeze_cut_node and is_instance_valid(_freeze_cut_node): _freeze_cut_node.queue_free()
	_freeze_cut_node = null


func _get_target_pos() -> Vector3:
	if _target and is_instance_valid(_target): return _target.global_position + Vector3(0.0, 1.02, 0.0)
	return player.global_position + Vector3(float(_dash_dir) * 1.08, 1.02, 0.0)
