extends PlayerState

const STRIKE_TIME: float = 0.16

var _elapsed: float = 0.0
var _hit_triggered: bool = false


func enter(_msg: Dictionary = {}) -> void:
	_elapsed = 0.0
	_hit_triggered = false
	weapons.set_mode(WeaponLoadoutComponent.WeaponMode.SWORD_COMBAT)
	if absf(input.move_axis) > 0.1:
		movement.set_facing(1 if input.move_axis > 0.0 else -1)
	if melee_hitbox and not melee_hitbox.hit_landed.is_connected(_on_guard_break_hit_landed):
		melee_hitbox.hit_landed.connect(_on_guard_break_hit_landed)
	player.velocity.x = float(movement.facing) * 2.0
	anim.play_segment(&"sword_guard_break", 0.24, 1.38, 2.2, true)


func exit() -> void:
	if melee_hitbox:
		melee_hitbox.deactivate()
		if melee_hitbox.hit_landed.is_connected(_on_guard_break_hit_landed):
			melee_hitbox.hit_landed.disconnect(_on_guard_break_hit_landed)


func physics_update(delta: float) -> void:
	_elapsed += delta
	var progress := anim.get_normalized_time()

	if not _hit_triggered and _elapsed >= STRIKE_TIME:
		_hit_triggered = true
		player.velocity.x = float(movement.facing) * 6.8
		vfx.spawn_yatagan_slash(movement.facing, 3)
		if audio:
			audio.play_sfx(&"slash_heavy")
		if melee_hitbox:
			melee_hitbox.activate(30, 42, movement.facing, Vector3(1.1, 1.05, 0.0), Vector3(1.75, 1.5, 1.2), 0.16)

	if _elapsed < STRIKE_TIME * 0.85 or progress >= 0.48:
		if player.can_parry() and input.consume_parry():
			state_machine.transition_to(&"Parry")
			return
		if input.consume_dash() and movement.can_dash():
			state_machine.transition_to(&"Dash")
			return

	movement.apply_horizontal(delta, 0.0, 0.65)
	movement.apply_gravity(delta)
	movement.commit_motion()

	if anim.is_finished():
		if not player.is_on_floor():
			state_machine.transition_to(&"Fall")
		elif absf(input.move_axis) > 0.1:
			state_machine.transition_to(&"Run", {"blend_time": 0.14})
		else:
			state_machine.transition_to(&"Idle", {"blend_time": 0.26})


func _on_guard_break_hit_landed(_hurtbox: HurtboxComponent, hit_pos: Vector3, _damage: int) -> void:
	if musket_cap:
		musket_cap.add_charge(0.14)
	if audio:
		audio.play_sfx(&"hit_heavy")
	if vfx:
		vfx.spawn_hit_sparks(hit_pos, movement.facing, true)
	if time_scale:
		time_scale.trigger_hitstop(0.080)
		time_scale.trigger_shockwave(hit_pos, 0.022, 0.24, Color("F5A623"))
	player.request_camera_trauma(0.32)
