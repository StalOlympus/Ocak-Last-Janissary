extends PlayerState

const DURATION: float = 0.24

var _timer: float = 0.0


func enter(msg: Dictionary = {}) -> void:
	_timer = DURATION
	player.invuln_timer = 0.65
	weapons.set_mode(WeaponLoadoutComponent.WeaponMode.SWORD_COMBAT)
	var from_dir: Vector3 = msg.get("from_dir", Vector3(-float(movement.facing), 0.0, 0.0))
	var push_dir := signf(from_dir.x)
	if is_zero_approx(push_dir):
		push_dir = -float(movement.facing)
	player.velocity = Vector3(push_dir * 4.5, 2.5, 0.0)
	anim.play_segment(&"hit_chest", 0.06, 0.48, 1.8, true)
	if audio:
		audio.play_sfx(&"player_hurt")


func physics_update(delta: float) -> void:
	_timer -= delta
	movement.apply_horizontal(delta, 0.0, 0.35)
	movement.apply_gravity(delta)
	movement.commit_motion()

	if _timer <= 0.0:
		if not player.is_on_floor():
			state_machine.transition_to(&"Fall")
		elif absf(input.move_axis) > 0.1:
			state_machine.transition_to(&"Run")
		else:
			state_machine.transition_to(&"Idle")
