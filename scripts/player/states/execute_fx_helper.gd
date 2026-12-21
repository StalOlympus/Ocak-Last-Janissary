class_name ExecuteFXHelper
extends RefCounted
## Static helpers for ExecuteState wall clamping, cinema cues, detonations, and piercing raycasts.


static func clamp_exit_for_walls(player: PlayerController, start_x: float, desired_x: float) -> float:
	var clamped := clampf(desired_x, player.arena_min_x, player.arena_max_x)
	if absf(clamped - start_x) < 0.05:
		return clamped
	var world_3d := player.get_world_3d()
	if world_3d == null:
		return clamped
	var y := player.global_position.y + 0.9
	var query := PhysicsRayQueryParameters3D.create(Vector3(start_x, y, 0.0), Vector3(clamped, y, 0.0), 1)
	query.collide_with_bodies = true
	query.collide_with_areas = false
	var res := world_3d.direct_space_state.intersect_ray(query)
	if not res.is_empty():
		var hit_pos: Vector3 = res.get("position", Vector3(clamped, y, 0.0))
		clamped = clampf(hit_pos.x - signf(clamped - start_x) * 0.55, player.arena_min_x, player.arena_max_x)
	return clamped


static func enter_melee_cinema(player: PlayerController, target: Node3D, dash_dir: int, focus_pos: Vector3) -> void:
	player.weapons.set_mode(WeaponLoadoutComponent.WeaponMode.SWORD_COMBAT)
	player.anim.play_segment(&"sword_execute", 0.15, 0.55, 1.4, true)
	if player.audio:
		player.audio.play_sfx(&"parry_stance", -1.5, 0.02, 1.24)
	if player.vfx:
		player.vfx.spawn_iaijutsu_breath_glint(player.global_position + Vector3(float(dash_dir) * 0.45, 0.95, 0.0), player.global_position)
	if target and is_instance_valid(target) and target.has_method("on_execution_pierced"):
		target.call("on_execution_pierced", dash_dir)
	if player.time_scale:
		player.time_scale.set_stage_cinema(0.86, -3.2 * float(dash_dir), 7.5, focus_pos)
		player.time_scale.set_execution_onebit(0.90, Color("18D6D0"), false, false)
	Engine.time_scale = 0.25


static func enter_musket_cinema(player: PlayerController, target_pos: Vector3, dash_dir: int, focus_pos: Vector3) -> void:
	player.weapons.set_mode(WeaponLoadoutComponent.WeaponMode.MUSKET_AIM)
	player.anim.play_segment(&"firing_rifle", 0.08, 0.85, 1.45, true)
	if player.audio:
		player.audio.play_sfx(&"musket_charge", -2.0, 0.03)
	if player.vfx:
		player.vfx.spawn_musket_charge(player.weapons.get_muzzle_world_position())
		player.vfx.spawn_execution_lock(target_pos, true)
	if player.time_scale:
		player.time_scale.set_stage_cinema(0.84, -2.6 * float(dash_dir), 7.0, focus_pos)
		player.time_scale.set_execution_onebit(0.92, Color("18D6D0"), false, false)
	Engine.time_scale = 0.30


static func detonate_melee(player: PlayerController, target: Node3D, target_pos: Vector3, dash_dir: int) -> void:
	Engine.time_scale = 1.0
	if player.time_scale:
		player.time_scale.set_stage_cinema(0.0, 0.0, 0.0, Vector3.ZERO)
		player.time_scale.trigger_slowmo(0.35, 0.055, 0.16, Color("E01E48"), 0.075, 4.2, target_pos, 0.85, 0.050)
		player.time_scale.set_execution_onebit(1.0, Color("E01E48"), true, true)
		player.time_scale.trigger_screen_slice(target_pos, deg_to_rad(-14.0) * float(dash_dir), 0.34, Color("E01E48"))
		player.time_scale.trigger_shockwave(target_pos, 0.048, 0.36, Color("E01E48"))
	if player.audio:
		player.audio.play_sfx(&"execution_kill", 2.0, 0.02, 1.0)
		player.audio.play_sfx(&"hit_heavy", -1.0, 0.02, 0.72)
	player.request_camera_trauma(0.72)
	if player.vfx:
		player.vfx.spawn_execution_detonation(target_pos, dash_dir, false)
	if target and is_instance_valid(target) and target.has_method("on_executed"):
		target.call("on_executed", &"melee", dash_dir)
	if not player.heal_hit_pip(1) and player.musket_cap:
		player.musket_cap.add_charge(0.40)


static func detonate_musket(player: PlayerController, target: Node3D, target_pos: Vector3, dash_dir: int) -> void:
	Engine.time_scale = 1.0
	if player.time_scale:
		player.time_scale.set_stage_cinema(0.0, 0.0, 0.0, Vector3.ZERO)
		player.time_scale.trigger_slowmo(0.35, 0.055, 0.16, Color("18D6D0"), 0.075, 4.2, target_pos, 0.85, 0.050)
		player.time_scale.set_execution_onebit(1.0, Color("18D6D0"), true, true)
		player.time_scale.trigger_screen_slice(target_pos, 0.0, 0.28, Color("18D6D0"))
		player.time_scale.trigger_shockwave(target_pos, 0.045, 0.34, Color("18D6D0"))
	if player.musket_cap:
		player.musket_cap.consume_shot()
	if player.audio:
		player.audio.play_sfx(&"musket_fire", 1.5, 0.02, 1.0)
	var muzzle := player.weapons.get_muzzle_world_position()
	var ray_dir := Vector3(float(dash_dir), 0.0, 0.0)
	if player.vfx:
		player.vfx.spawn_musket_shot(muzzle, ray_dir)
		player.vfx.spawn_execution_detonation(target_pos, dash_dir, true)
	pierce_execute_raycast(player, muzzle, ray_dir, dash_dir)
	if target and is_instance_valid(target) and target.has_method("on_executed"):
		target.call("on_executed", &"musket", dash_dir)
	player.velocity.x = -float(dash_dir) * 5.5
	player.request_camera_trauma(0.68)


static func pierce_execute_raycast(player: PlayerController, muzzle_world: Vector3, ray_dir: Vector3, dash_dir: int) -> void:
	var world_3d := player.get_world_3d()
	if world_3d == null or player.musket_cap == null:
		return
	var space_state := world_3d.direct_space_state
	var ray_start := Vector3(player.global_position.x, muzzle_world.y, 0.0)
	var ray_end := ray_start + ray_dir.normalized() * 14.5
	var exclude: Array[RID] = []
	for _i in range(8):
		var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end, 16, exclude)
		query.collide_with_areas = true
		query.collide_with_bodies = false
		var res := space_state.intersect_ray(query)
		if res.is_empty():
			break
		var collider := res.get("collider") as Object
		exclude.append(res["rid"])
		if collider is HurtboxComponent:
			var hit_pos: Vector3 = res.get("position", muzzle_world)
			(collider as HurtboxComponent).receive_hit(player.musket_cap.shot_damage, player.musket_cap.boss_posture_damage, hit_pos, ray_dir)
			if player.vfx:
				player.vfx.spawn_hit_sparks(hit_pos, dash_dir, true)
