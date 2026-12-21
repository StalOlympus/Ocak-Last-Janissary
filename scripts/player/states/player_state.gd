class_name PlayerState
extends State

var player: PlayerController:
	get:
		return actor as PlayerController

var input: InputComponent:
	get:
		return (actor as PlayerController).input if actor else null

var movement: MovementComponent:
	get:
		return (actor as PlayerController).movement if actor else null

var anim: SteppedAnimationComponent:
	get:
		return (actor as PlayerController).anim if actor else null

var weapons: WeaponLoadoutComponent:
	get:
		return (actor as PlayerController).weapons if actor else null

var vfx: CombatVFXComponent:
	get:
		return (actor as PlayerController).vfx if actor else null

var musket_cap: MusketCapacitorComponent:
	get:
		return (actor as PlayerController).musket_cap if actor else null

var audio: CombatAudioComponent:
	get:
		return (actor as PlayerController).audio if actor else null

var time_scale: TimeScaleComponent:
	get:
		return (actor as PlayerController).time_scale if actor else null

var melee_hitbox: HitboxComponent:
	get:
		return (actor as PlayerController).melee_hitbox if actor else null

var parry_sensor: Area3D:
	get:
		return (actor as PlayerController).parry_sensor if actor else null


func try_common_combat_actions() -> bool:
	if player.can_parry() and input.consume_parry():
		state_machine.transition_to(&"Parry")
		return true
	if input.consume_dash() and movement.can_dash():
		state_machine.transition_to(&"Dash")
		return true

	var exec_target := player.find_executable_enemy()
	if exec_target != null:
		if input.has_attack_buffered() and input.consume_attack():
			state_machine.transition_to(&"Execute", {"target": exec_target, "mode": &"melee"})
			return true
		if musket_cap and musket_cap.can_fire() and input.consume_musket():
			state_machine.transition_to(&"Execute", {"target": exec_target, "mode": &"musket"})
			return true

	if player.guard_breaker_unlocked and input.consume_guard_break():
		state_machine.transition_to(&"GuardBreak")
		return true
	if input.consume_attack():
		state_machine.transition_to(&"Attack", {"combo_step": player.get_next_combo_step()})
		return true
	if musket_cap and musket_cap.can_quick_fire() and input.consume_musket():
		state_machine.transition_to(&"Musket")
		return true
	if player.can_use_flask() and input.consume_flask():
		state_machine.transition_to(&"Flask")
		return true
	return false
