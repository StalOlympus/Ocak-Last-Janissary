extends PlayerState

var _prev_vy: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_prev_vy = player.velocity.y if player else 0.0
	weapons.set_mode(WeaponLoadoutComponent.WeaponMode.SWORD_COMBAT)
	anim.play(&"jump", true, 1.0)


func physics_update(delta: float) -> void:
	if movement.coyote_timer > 0.0 and input.consume_jump():
		movement.perform_jump()
		movement.commit_motion()
		state_machine.transition_to(&"Jump")
		return

	if player.can_parry() and input.consume_parry():
		state_machine.transition_to(&"Parry")
		return
	if input.consume_dash() and movement.can_dash():
		state_machine.transition_to(&"Dash")
		return
	if input.consume_attack():
		if input.crouch_held:
			state_machine.transition_to(&"Attack", {"combo_step": 1, "pogo": true})
		else:
			state_machine.transition_to(&"Attack", {"combo_step": player.get_next_combo_step()})
		return
	if musket_cap and musket_cap.can_quick_fire() and input.consume_musket():
		state_machine.transition_to(&"Musket")
		return

	_prev_vy = player.velocity.y
	movement.apply_horizontal(delta, input.move_axis)
	movement.apply_gravity(delta)
	movement.commit_motion()

	if player.is_on_floor():
		vfx.spawn_dust_puff(player.global_position, 0.0, 4)
		if audio:
			audio.play_sfx(&"footstep_land")
		if _prev_vy < -11.0:
			player.request_camera_trauma(0.08)
		state_machine.transition_to(&"Run" if absf(input.move_axis) > 0.1 else &"Idle")
