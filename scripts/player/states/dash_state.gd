extends PlayerState

var _burst_timer: float = 0.0
var _recovery_timer: float = 0.0
var _in_recovery: bool = false
var _dash_strike_queued: bool = false


func enter(_msg: Dictionary = {}) -> void:
	_burst_timer = movement.dash_duration
	_recovery_timer = movement.dash_recovery
	_in_recovery = false
	_dash_strike_queued = false
	player.is_dash_invulnerable = true
	player.is_dash_recovering = false
	movement.start_dash_cooldown()
	weapons.set_mode(WeaponLoadoutComponent.WeaponMode.SWORD_COMBAT)
	if absf(input.move_axis) > 0.1:
		movement.set_facing(1 if input.move_axis > 0.0 else -1)
	player.velocity = Vector3(float(movement.facing) * movement.dash_speed, 0.0, 0.0)
	anim.play_segment(&"sword_dash", 0.14, 0.72, 2.2, true)
	vfx.spawn_dash_burst(movement.facing)
	if audio:
		audio.play_sfx(&"dash_burst")


func exit() -> void:
	player.is_dash_invulnerable = false
	player.is_dash_recovering = false


func physics_update(delta: float) -> void:
	if player.can_parry() and input.consume_parry():
		state_machine.transition_to(&"Parry")
		return

	if _in_recovery:
		_recovery_timer -= delta
		if input.consume_attack():
			state_machine.transition_to(&"Attack", {"combo_step": 1, "dash_strike": true})
			return

		movement.apply_horizontal(delta, 0.0)
		movement.apply_gravity(delta)
		movement.commit_motion()

		if _recovery_timer <= 0.0:
			if not player.is_on_floor():
				state_machine.transition_to(&"Fall")
			elif absf(input.move_axis) > 0.1:
				state_machine.transition_to(&"Run")
			else:
				state_machine.transition_to(&"Idle")
		return

	_burst_timer -= delta
	var progress := clampf(1.0 - (_burst_timer / maxf(0.01, movement.dash_duration)), 0.0, 1.0)

	if progress >= 0.45 and input.consume_attack():
		_dash_strike_queued = true

	player.velocity.y = 0.0
	player.velocity.x = float(movement.facing) * movement.dash_speed
	movement.commit_motion()

	if _burst_timer <= 0.0:
		if _dash_strike_queued:
			state_machine.transition_to(&"Attack", {"combo_step": 1, "dash_strike": true})
			return
		_in_recovery = true
		player.is_dash_invulnerable = false
		player.is_dash_recovering = true
		player.velocity.x *= 0.38
		if player.is_on_floor():
			vfx.spawn_dust_puff(player.global_position, float(movement.facing), 3)
			if audio:
				audio.play_sfx(&"dash_skid")
