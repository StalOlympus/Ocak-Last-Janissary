extends PlayerState

var _switched_to_loop: bool = false


func enter(_msg: Dictionary = {}) -> void:
	_switched_to_loop = false
	weapons.set_mode(WeaponLoadoutComponent.WeaponMode.SWORD_COMBAT)
	anim.play_segment(&"jump_start", 0.08, 0.55, 1.8, true)
	vfx.spawn_dust_puff(player.global_position, -float(movement.facing), 3)
	if audio:
		audio.play_sfx(&"footstep_jump")


func physics_update(delta: float) -> void:
	if not _switched_to_loop and anim.is_finished():
		_switched_to_loop = true
		anim.play(&"jump", true, 1.0)

	if not input.jump_held:
		movement.cut_jump()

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

	movement.apply_horizontal(delta, input.move_axis)
	movement.apply_gravity(delta)
	movement.commit_motion()

	if player.is_on_floor():
		vfx.spawn_dust_puff(player.global_position, 0.0, 4)
		if audio:
			audio.play_sfx(&"footstep_land")
		state_machine.transition_to(&"Run" if absf(input.move_axis) > 0.1 else &"Idle")
	elif player.velocity.y <= 0.0:
		state_machine.transition_to(&"Fall")
