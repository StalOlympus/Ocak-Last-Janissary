extends PlayerState


func enter(msg: Dictionary = {}) -> void:
	weapons.set_mode(WeaponLoadoutComponent.WeaponMode.SWORD_COMBAT)
	var blend_time := float(msg.get("blend_time", 0.10))
	anim.play(&"jog_fwd", true, 1.1, false, blend_time)


func physics_update(delta: float) -> void:
	var move_x := input.move_axis
	movement.apply_horizontal(delta, move_x)
	movement.apply_gravity(delta)

	if input.crouch_held and input.consume_jump():
		movement.start_drop_through()
		movement.commit_motion()
		state_machine.transition_to(&"Fall")
		return

	if input.consume_jump() and (player.is_on_floor() or movement.coyote_timer > 0.0):
		movement.perform_jump()
		movement.commit_motion()
		state_machine.transition_to(&"Jump")
		return

	if try_common_combat_actions():
		movement.commit_motion()
		return

	movement.commit_motion()
	if not player.is_on_floor():
		state_machine.transition_to(&"Fall")
	elif absf(move_x) <= 0.1 and absf(player.velocity.x) < 0.2:
		state_machine.transition_to(&"Idle")
