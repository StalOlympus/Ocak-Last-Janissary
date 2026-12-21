extends PlayerState
## 2-tier Cyber-Musket state with real-time slow-mo draw, shockwave blast, and crisp cancel windows.

const OVERDRIVE_SLOW_SCALE: float = 0.24
const QUICK_SLOW_SCALE: float = 0.34
const OVERDRIVE_FIRE_AT: float = 0.14
const QUICK_FIRE_AT: float = 0.11
const OVERDRIVE_CANCEL_AT: float = 0.25
const QUICK_CANCEL_AT: float = 0.20
const OVERDRIVE_MOVE_AT: float = 0.34
const QUICK_MOVE_AT: float = 0.27
const OVERDRIVE_END_AT: float = 0.44
const QUICK_END_AT: float = 0.36

var _fired: bool = false
var _recoil_applied: bool = false
var _aim_up: bool = false
var _is_overdrive: bool = true
var _slow_scale: float = OVERDRIVE_SLOW_SCALE
var _real_elapsed: float = 0.0
var _last_usec: int = 0


func enter(_msg: Dictionary = {}) -> void:
	_fired = false
	_recoil_applied = false
	_real_elapsed = 0.0
	_last_usec = Time.get_ticks_usec()
	_aim_up = input.aim_up_held
	_is_overdrive = musket_cap != null and musket_cap.can_fire()
	_slow_scale = OVERDRIVE_SLOW_SCALE if _is_overdrive else QUICK_SLOW_SCALE
	if musket_cap:
		if _is_overdrive: musket_cap.consume_shot()
		else: musket_cap.consume_quick_shot()
	if absf(input.move_axis) > 0.1:
		movement.set_facing(1 if input.move_axis > 0.0 else -1)
	if not player.is_on_floor():
		player.velocity.y = minf(player.velocity.y, 0.5)
	player.invuln_timer = maxf(player.invuln_timer, 0.26 if _is_overdrive else 0.20)
	if time_scale:
		time_scale.trigger_slowmo(
			_slow_scale,
			0.24 if _is_overdrive else 0.17,
			0.18,
			Color("18D6D0"),
			0.032 if _is_overdrive else 0.020,
			3.2 if _is_overdrive else 2.0,
			player.global_position + Vector3(0.0, 1.0, 0.0),
			0.38,
			0.0
		)
	weapons.set_mode(WeaponLoadoutComponent.WeaponMode.MUSKET_AIM)
	weapons.set_musket_aim_up(_aim_up)
	anim.play_segment(&"firing_rifle", 0.08, 0.85, (1.85 if _is_overdrive else 2.35) / _slow_scale, true)
	vfx.spawn_musket_charge(weapons.get_muzzle_world_position())
	if audio:
		audio.play_sfx(&"musket_charge")


func exit() -> void:
	weapons.set_musket_aim_up(false)
	weapons.set_mode(WeaponLoadoutComponent.WeaponMode.SWORD_COMBAT)


func update(_delta: float) -> void:
	var now_usec := Time.get_ticks_usec()
	_real_elapsed += clampf(float(now_usec - _last_usec) / 1000000.0, 0.0, 0.05); _last_usec = now_usec
	_aim_up = input.aim_up_held
	if not _fired: weapons.set_musket_aim_up(_aim_up)
	var fire_at := OVERDRIVE_FIRE_AT if _is_overdrive else QUICK_FIRE_AT
	var recoil_at := fire_at + (0.045 if _is_overdrive else 0.025)
	var cancel_at := OVERDRIVE_CANCEL_AT if _is_overdrive else QUICK_CANCEL_AT
	var move_at := OVERDRIVE_MOVE_AT if _is_overdrive else QUICK_MOVE_AT
	var end_at := OVERDRIVE_END_AT if _is_overdrive else QUICK_END_AT
	if not _fired and _real_elapsed >= fire_at: _fire_shot()
	if _fired and not _recoil_applied and _real_elapsed >= recoil_at:
		_recoil_applied = true
		player.velocity.x = -float(movement.facing) * (3.4 if _is_overdrive else 2.1)
		if not player.is_on_floor(): player.velocity.y = minf(player.velocity.y, 0.0)
	if _real_elapsed >= cancel_at:
		if player.can_parry() and input.consume_parry():
			state_machine.transition_to(&"Parry"); return
		if input.consume_dash() and movement.can_dash():
			state_machine.transition_to(&"Dash"); return
	if _real_elapsed >= move_at:
		if input.consume_jump() and player.is_on_floor():
			movement.perform_jump(); state_machine.transition_to(&"Jump"); return
		if absf(input.move_axis) > 0.15:
			state_machine.transition_to(&"Run" if player.is_on_floor() else &"Fall"); return
	if _real_elapsed >= end_at:
		if not player.is_on_floor(): state_machine.transition_to(&"Fall")
		elif absf(input.move_axis) > 0.1: state_machine.transition_to(&"Run")
		else: state_machine.transition_to(&"Idle")


func physics_update(delta: float) -> void:
	if _fired and not _recoil_applied:
		return
	if not player.is_on_floor():
		movement.apply_horizontal(delta, input.move_axis, 0.35)
		movement.apply_gravity(delta, 0.25 if player.velocity.y <= 0.0 else 1.0)
	else:
		movement.apply_horizontal(delta, 0.0)
		movement.apply_gravity(delta)
	movement.commit_motion()


func _fire_shot() -> void:
	_fired = true
	var dir := Vector3(float(movement.facing) * 0.82, 0.57, 0.0) if _aim_up else Vector3(float(movement.facing), 0.0, 0.0)
	var muzzle_world := weapons.get_muzzle_world_position()
	vfx.spawn_musket_shot(muzzle_world, dir)
	if audio:
		audio.play_sfx(&"musket_fire", -4.0 if _is_overdrive else -7.0, 0.04, 1.0 if _is_overdrive else 1.18)
	_fire_piercing_raycast(muzzle_world, dir)
	if time_scale:
		time_scale.trigger_shockwave(muzzle_world, 0.034 if _is_overdrive else 0.022, 0.28, Color("18D6D0"))
		time_scale.trigger_impact_cut(0.045 if _is_overdrive else 0.022, Color("18D6D0"))
	player.velocity.x = 0.0
	if not player.is_on_floor():
		player.velocity.y = minf(player.velocity.y, 0.0)
	player.request_camera_trauma(0.46 if _is_overdrive else 0.28)


func _fire_piercing_raycast(muzzle_world: Vector3, dir: Vector3) -> void:
	if musket_cap == null: return
	var world_3d := player.get_world_3d()
	if world_3d == null: return
	var space_state := world_3d.direct_space_state
	var ray_dir := dir.normalized()
	var ray_start := Vector3(player.global_position.x, muzzle_world.y, 0.0)
	var ray_end := ray_start + ray_dir * 14.5
	var exclude: Array[RID] = []
	var max_hits := 8 if _is_overdrive else 2
	var dmg := musket_cap.shot_damage if _is_overdrive else musket_cap.quick_shot_damage
	var posture := musket_cap.boss_posture_damage if _is_overdrive else musket_cap.quick_shot_posture
	for _hit_i in range(max_hits):
		var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end, 16, exclude)
		query.collide_with_areas = true; query.collide_with_bodies = false
		var res := space_state.intersect_ray(query)
		if res.is_empty(): break
		var collider := res.get("collider") as Object
		exclude.append(res["rid"])
		if collider is HurtboxComponent:
			var hit_pos: Vector3 = res.get("position", muzzle_world)
			(collider as HurtboxComponent).receive_hit(dmg, posture, hit_pos, ray_dir)
			vfx.spawn_hit_sparks(hit_pos, movement.facing, _is_overdrive)
