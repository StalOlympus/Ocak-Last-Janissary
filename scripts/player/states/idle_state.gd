extends PlayerState


func enter(msg: Dictionary = {}) -> void:
	weapons.set_mode(WeaponLoadoutComponent.WeaponMode.SWORD_COMBAT)
	var blend_time := float(msg.get("blend_time", 0.14))
	anim.play(&"sword_idle", true, 1.0, false, blend_time)


func physics_update(delta: float) -> void:
	movement.apply_horizontal(delta, 0.0)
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

	if absf(input.move_axis) > 0.1:
		movement.commit_motion()
		state_machine.transition_to(&"Run")
		return

	movement.commit_motion()
	if not player.is_on_floor():
		state_machine.transition_to(&"Fall")
