class_name BossIdleState
extends BossState
## Boss idle/patrol/chase state delegating tactical choices to CombatBrainComponent.

var _timer: float = 0.55


func enter(msg: Dictionary = {}) -> void:
	_timer = float(msg.get("recovery", 0.55))


func physics_update(delta: float) -> void:
	if motion and motion.is_airborne:
		return
	if boss.try_trigger_phase2():
		return
	_timer = maxf(0.0, _timer - delta)
	var is_moving := false
	var is_chasing := false
	var player := get_player()
	if player:
		var dx := player.global_position.x - boss.global_position.x
		var abs_dx := absf(dx)
		if abs_dx > 0.25:
			motion.face_toward(player.global_position.x, 0.25)

		var ratio := hp_ratio()
		var action := brain.decide_action(abs_dx, boss.global_position.y, player.global_position.y, ratio) if brain else &"chase"
		if action == &"chase" or action == &"stalk":
			if abs_dx <= boss.aggro_range and _timer <= 0.15:
				is_chasing = (action == &"chase")
				var spd := brain.get_chase_speed(ratio) if (is_chasing and brain) else (brain.stalk_speed if brain else boss.move_speed)
				motion.move_x(float(motion.facing) * spd * delta)
				is_moving = true
		elif _timer <= 0.0:
			if action == &"drop_down":
				transition(&"Traverse", {"mode": &"drop"})
				return
			elif action == &"vault_up":
				transition(&"Traverse", {"mode": &"vault"})
				return
			elif tokens.acquire():
				boss.dispatch_brain_action(action)
				return
		elif abs_dx > boss.attack_range * 0.92 and abs_dx <= boss.aggro_range and _timer <= 0.12:
			is_chasing = false
			var stalk_spd := brain.stalk_speed if brain else boss.move_speed * 0.85
			motion.move_x(float(motion.facing) * stalk_spd * delta)
			is_moving = true

	var sep_dx := _compute_separation()
	if absf(sep_dx) > 0.001:
		motion.move_x(sep_dx * delta * 2.4)
	if is_moving:
		boss.play_locomotion(boss.clip_run if is_chasing else boss.clip_walk, true, 1.25 if is_chasing else 1.0, 0.12)
	else:
		boss.play_locomotion(boss.clip_idle, true, 1.0, 0.18)


func _compute_separation() -> float:
	var push := 0.0
	for n in boss.get_tree().get_nodes_in_group(CombatQuery.ENEMY_GROUP):
		if n == boss or not (n is BossController):
			continue
		var other := n as BossController
		if other.is_dead() or not other.combat_active:
			continue
		if absf(other.global_position.y - boss.global_position.y) >= 0.8:
			continue
		var dx := boss.global_position.x - other.global_position.x
		var dist := absf(dx)
		if dist < 1.05:
			var dir := 1.0 if (dx > 0.001 or (absf(dx) <= 0.001 and boss.get_instance_id() > other.get_instance_id())) else -1.0
			push += dir * (1.05 - dist)
	return push
