extends PlayerState

const ACTIVE_WINDOW: float = 0.19
const PARTIAL_BLOCK_END: float = 0.38
const WHIFF_TOTAL_DURATION: float = 0.28
const SUCCESS_HITSTOP: float = 0.015
const SUCCESS_RECOVERY: float = 0.28

var _elapsed: float = 0.0
var _whiff_elapsed: float = 0.0
var _parry_triggered: bool = false
var _whiff_marked: bool = false
var _hitstop_timer: float = 0.0
var _post_success_timer: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_elapsed = 0.0
	_whiff_elapsed = 0.0
	_parry_triggered = false
	_whiff_marked = false
	_hitstop_timer = 0.0
	_post_success_timer = 0.0
	player.is_parry_active = true
	player.is_partial_block_active = false
	player.is_parry_vulnerable = false

	weapons.set_mode(WeaponLoadoutComponent.WeaponMode.SWORD_COMBAT)
	if absf(input.move_axis) > 0.1:
		movement.set_facing(1 if input.move_axis > 0.0 else -1)
	anim.play_segment(&"sword_block", 0.08, 0.56, 1.6, true)
	vfx.spawn_siper_stance(movement.facing)
	if audio:
		audio.play_sfx(&"parry_stance")
	player.request_camera_trauma(0.04)


func exit() -> void:
	player.is_parry_active = false
	player.is_partial_block_active = false
	player.is_parry_vulnerable = false


func physics_update(delta: float) -> void:
	if _parry_triggered:
		if _hitstop_timer > 0.0:
			_hitstop_timer -= delta
			return
		_post_success_timer += delta
		movement.apply_horizontal(delta, 0.0)
		movement.apply_gravity(delta)
		movement.commit_motion()

		var exec_target := player.find_executable_enemy()
		if exec_target != null:
			if input.has_attack_buffered() and input.consume_attack():
				state_machine.transition_to(&"Execute", {"target": exec_target, "mode": &"melee"})
				return
			if musket_cap and musket_cap.can_fire() and input.consume_musket():
				state_machine.transition_to(&"Execute", {"target": exec_target, "mode": &"musket"})
				return
		if player.guard_breaker_unlocked and input.consume_guard_break():
			state_machine.transition_to(&"GuardBreak")
			return
		if musket_cap and musket_cap.can_quick_fire() and input.consume_musket():
			state_machine.transition_to(&"Musket")
			return
		if input.consume_attack():
			state_machine.transition_to(&"Attack", {"combo_step": 1, "riposte": true})
			return
		if input.consume_dash() and movement.can_dash():
			state_machine.transition_to(&"Dash")
			return
		if player.can_parry() and input.consume_parry():
			state_machine.transition_to(&"Parry")
			return

		if _post_success_timer >= SUCCESS_RECOVERY:
			_exit_to_locomotion()
		return

	_elapsed += delta

	if _elapsed <= ACTIVE_WINDOW and parry_sensor:
		if _check_parry_overlap():
			return
	elif not _whiff_marked:
		if input.parry_held and _elapsed <= PARTIAL_BLOCK_END:
			player.is_parry_active = false
			player.is_partial_block_active = true
			if input.consume_dash() and movement.can_dash():
				state_machine.transition_to(&"Dash")
				return
			movement.apply_horizontal(delta, 0.0)
			movement.apply_gravity(delta)
			movement.commit_motion()
			return
		_whiff_marked = true
		_whiff_elapsed = 0.0
		player.is_parry_active = false
		player.is_partial_block_active = false
		player.is_parry_vulnerable = true
		player.start_parry_whiff_cooldown()
		vfx.spawn_parry_whiff(movement.facing)
		if audio:
			audio.play_sfx(&"parry_whiff")
	else:
		_whiff_elapsed += delta
		if input.consume_dash() and movement.can_dash():
			state_machine.transition_to(&"Dash")
			return

	movement.apply_horizontal(delta, 0.0)
	movement.apply_gravity(delta)
	movement.commit_motion()

	if _whiff_marked and _whiff_elapsed >= WHIFF_TOTAL_DURATION:
		player.is_parry_vulnerable = false
		_exit_to_locomotion()


func _exit_to_locomotion() -> void:
	if not player.is_on_floor():
		state_machine.transition_to(&"Fall")
	elif absf(input.move_axis) > 0.1:
		state_machine.transition_to(&"Run")
	else:
		state_machine.transition_to(&"Idle")


func _is_area_unparryable(area: Area3D) -> bool:
	if area.has_method("is_parryable") and not bool(area.call("is_parryable")):
		return true
	var owner_node := area.get_parent()
	if owner_node and owner_node.has_method("is_current_attack_parryable") and not bool(owner_node.call("is_current_attack_parryable")):
		return true
	return false


func _check_parry_overlap() -> bool:
	for area in parry_sensor.get_overlapping_areas():
		if _is_area_unparryable(area):
			continue
		var owner_node := area.get_parent()
		var is_projectile := area.has_method("on_parried_by") or area.has_method("on_parried")
		var is_melee_owner := (not is_projectile) and owner_node != null and (owner_node.has_method("on_parried_by") or owner_node.has_method("on_parried"))
		if not is_projectile and not is_melee_owner:
			continue

		_parry_triggered = true
		player.is_parry_active = false
		player.is_partial_block_active = false
		_hitstop_timer = SUCCESS_HITSTOP
		_post_success_timer = 0.0
		player.reset_parry_cooldown()

		var attacker_x := area.global_position.x
		if is_melee_owner and owner_node is Node3D:
			attacker_x = (owner_node as Node3D).global_position.x
		if absf(attacker_x - player.global_position.x) > 0.05:
			movement.set_facing(1 if attacker_x >= player.global_position.x else -1)

		if is_projectile:
			if area.has_method("on_parried_by"):
				area.call("on_parried_by", player, movement.facing)
			else:
				area.call("on_parried")
			if audio:
				audio.play_sfx(&"projectile_deflect")
		else:
			if owner_node.has_method("on_parried_by"):
				owner_node.call("on_parried_by", player, movement.facing)
			else:
				owner_node.call("on_parried")
			if audio:
				audio.play_sfx(&"parry_success")

		if musket_cap:
			musket_cap.add_charge(0.20)
		var clash_pos := (player.global_position + area.global_position) * 0.5 + Vector3(0.0, 0.85, 0.0)
		vfx.spawn_siper_parry(movement.facing, clash_pos)
		vfx.spawn_dust_puff(player.global_position, -float(movement.facing), 2)
		if time_scale:
			time_scale.trigger_slowmo(0.20, 0.28, 0.22, Color("18D6D0"), 0.032, 4.8, clash_pos, 0.72, 0.045)
			time_scale.trigger_shockwave(clash_pos, 0.030, 0.30, Color("18D6D0"))
		player.request_camera_trauma(0.32)
		return true
	return false
