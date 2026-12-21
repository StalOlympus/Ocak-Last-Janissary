extends PlayerState


func enter(_msg: Dictionary = {}) -> void:
	player.consume_flask_charge()
	player.heal_hit_pip(2)
	weapons.set_mode(WeaponLoadoutComponent.WeaponMode.HOLSTERED)
	anim.play(&"consume", false, 1.35, true)
	vfx.spawn_flask_pulse()
	if audio:
		audio.play_sfx(&"scifi_overdrive_burst", -11.0, 0.04, 1.35)


func exit() -> void:
	weapons.set_mode(WeaponLoadoutComponent.WeaponMode.SWORD_COMBAT)


func physics_update(delta: float) -> void:
	var progress := anim.get_normalized_time()
	if progress >= 0.50 and input.consume_dash() and movement.can_dash():
		state_machine.transition_to(&"Dash")
		return

	movement.apply_horizontal(delta, 0.0)
	movement.apply_gravity(delta)
	movement.commit_motion()

	if anim.is_finished():
		if not player.is_on_floor():
			state_machine.transition_to(&"Fall")
		elif absf(input.move_axis) > 0.1:
			state_machine.transition_to(&"Run")
		else:
			state_machine.transition_to(&"Idle")
