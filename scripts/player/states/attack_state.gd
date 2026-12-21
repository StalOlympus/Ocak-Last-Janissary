extends PlayerState

var _combo_step: int = 1
var _is_riposte: bool = false
var _is_dash_strike: bool = false
var _is_pogo: bool = false
var _pogo_bounced: bool = false
var _vfx_spawned: bool = false
var _combo_queued: bool = false
var _vfx_threshold: float = 0.30


func enter(msg: Dictionary = {}) -> void:
	_combo_step = clampi(int(msg.get("combo_step", 1)), 1, 3)
	_is_riposte = bool(msg.get("riposte", false))
	_is_dash_strike = bool(msg.get("dash_strike", false))
	_is_pogo = bool(msg.get("pogo", false))
	_pogo_bounced = false
	_vfx_spawned = false
	_combo_queued = false

	weapons.set_mode(WeaponLoadoutComponent.WeaponMode.SWORD_COMBAT)
	if absf(input.move_axis) > 0.1:
		movement.set_facing(1 if input.move_axis > 0.0 else -1)

	if not _is_pogo:
		player.record_combo_hit(_combo_step)
	if melee_hitbox and not melee_hitbox.hit_landed.is_connected(_on_melee_hit_landed):
		melee_hitbox.hit_landed.connect(_on_melee_hit_landed)

	var speed_mult := musket_cap.get_melee_speed_mult() if musket_cap else 1.0
	if _is_riposte:
		_vfx_threshold = 0.24
		player.velocity.x = float(movement.facing) * 6.5
		anim.play_segment(&"sword_attack", 0.18, 0.72, 2.25 * speed_mult, true)
	elif _is_dash_strike:
		_vfx_threshold = 0.22
		player.velocity.x = float(movement.facing) * 7.4
		anim.play_segment(&"sword_attack", 0.18, 0.72, 2.15 * speed_mult, true)
	elif _is_pogo:
		_vfx_threshold = 0.24
		anim.play_segment(&"sword_heavy_combo", 1.48, 2.05, 2.2 * speed_mult, true, 0.04)
	elif _combo_step == 1:
		_vfx_threshold = 0.30
		player.velocity.x = float(movement.facing) * 3.6
		anim.play_segment(&"sword_attack", 0.18, 0.72, 1.95 * speed_mult, true)
	elif _combo_step == 2:
		_vfx_threshold = 0.36
		player.velocity.x = float(movement.facing) * 4.0
		anim.play_segment(&"sword_heavy_combo", 1.48, 2.10, 2.05 * speed_mult, true, 0.06)
	else:
		_vfx_threshold = 0.34
		player.velocity.x = float(movement.facing) * 5.6
		anim.play_segment(&"sword_heavy_combo", 2.24, 3.05, 1.85 * speed_mult, true, 0.06)


func exit() -> void:
	if melee_hitbox:
		melee_hitbox.deactivate()
		if melee_hitbox.hit_landed.is_connected(_on_melee_hit_landed):
			melee_hitbox.hit_landed.disconnect(_on_melee_hit_landed)


func physics_update(delta: float) -> void:
	var progress := anim.get_normalized_time()

	if not _vfx_spawned and progress >= _vfx_threshold:
		_vfx_spawned = true
		var vfx_step := 3 if _is_riposte else (2 if (_is_dash_strike or _is_pogo) else _combo_step)
		vfx.spawn_yatagan_slash(movement.facing, vfx_step)
		if audio:
			audio.play_sfx(&"slash_heavy" if (_is_riposte or _combo_step == 3) else &"slash_light")
		if melee_hitbox:
			var dmg := 30 if _is_riposte else (21 if _is_dash_strike else (19 if _is_pogo else (32 if _combo_step == 3 else (20 if _combo_step == 2 else 16))))
			var posture := 25 if _is_riposte else (12 if (_is_dash_strike or _is_pogo) else (19 if _combo_step == 3 else (9 if _combo_step == 2 else 7)))
			var offset := Vector3(0.25, -0.55, 0.0) if _is_pogo else (Vector3(1.15, 1.05, 0.0) if (_is_riposte or _combo_step == 3) else Vector3(0.95, 1.05, 0.0))
			var box_size := Vector3(1.5, 1.5, 1.2) if _is_pogo else (Vector3(1.7, 1.6, 1.2) if (_is_riposte or _combo_step == 3) else Vector3(1.35, 1.4, 1.2))
			melee_hitbox.activate(dmg, posture, movement.facing, offset, box_size, 0.14)

	if player.can_parry() and input.consume_parry():
		state_machine.transition_to(&"Parry")
		return

	if progress >= 0.10 and input.consume_dash() and movement.can_dash():
		state_machine.transition_to(&"Dash")
		return

	var exec_target := player.find_executable_enemy()
	if exec_target != null and input.has_attack_buffered() and input.consume_attack():
		state_machine.transition_to(&"Execute", {"target": exec_target, "mode": &"melee"})
		return

	if _combo_step < 3 and not _is_pogo and progress >= 0.08 and input.consume_attack():
		_combo_queued = true

	if player.guard_breaker_unlocked and progress >= 0.30 and input.consume_guard_break():
		state_machine.transition_to(&"GuardBreak")
		return

	if not player.is_on_floor():
		movement.apply_horizontal(delta, input.move_axis, 0.65)
		var grav_scale := 0.45 if player.velocity.y <= 0.0 else 1.0
		movement.apply_gravity(delta, grav_scale)
	else:
		movement.apply_horizontal(delta, 0.0)
		movement.apply_gravity(delta)
	movement.commit_motion()

	if _combo_queued and _combo_step < 3 and progress >= 0.58:
		state_machine.transition_to(&"Attack", {"combo_step": _combo_step + 1})
		return

	if not _combo_queued and progress >= 0.74:
		if input.consume_jump() and player.is_on_floor():
			movement.perform_jump()
			state_machine.transition_to(&"Jump")
			return
		if absf(input.move_axis) > 0.15:
			state_machine.transition_to(&"Run" if player.is_on_floor() else &"Fall", {"blend_time": 0.14})
			return

	if anim.is_finished():
		if not player.is_on_floor():
			state_machine.transition_to(&"Fall")
		elif absf(input.move_axis) > 0.1:
			state_machine.transition_to(&"Run", {"blend_time": 0.14})
		else:
			state_machine.transition_to(&"Idle", {"blend_time": 0.24})


func _on_melee_hit_landed(_hurtbox: HurtboxComponent, hit_pos: Vector3, _damage: int) -> void:
	var heavy := _is_riposte or _combo_step == 3
	if musket_cap:
		musket_cap.add_charge(0.12 if _is_riposte else (0.11 if _combo_step == 3 else (0.08 if (_is_dash_strike or _is_pogo) else 0.06)))
	if _is_pogo and not _pogo_bounced:
		_pogo_bounced = true
		player.velocity.y = 11.4
		movement.air_dash_used = false
	if audio:
		audio.play_sfx(&"hit_heavy" if heavy else &"hit_steel")
	if vfx:
		vfx.spawn_hit_sparks(hit_pos, movement.facing, heavy)
	if time_scale:
		time_scale.trigger_hitstop(0.065 if heavy else (0.045 if (_is_dash_strike or _is_pogo) else 0.035))
	player.request_camera_trauma(0.26 if _is_riposte else (0.30 if _combo_step == 3 else (0.20 if (_is_dash_strike or _is_pogo) else 0.14)))
