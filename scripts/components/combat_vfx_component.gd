class_name CombatVFXComponent
extends Node3D
## Thin facade delegating combat VFX to modular static builders under scripts/vfx/.


func spawn_yatagan_slash(facing: int, combo_step: int) -> void:
	MeleeParryVFX.spawn_yatagan_slash(self, _get_stage_host(), facing, combo_step)


func spawn_siper_stance(facing: int) -> void:
	MeleeParryVFX.spawn_siper_stance(self, facing)


func spawn_parry_whiff(facing: int) -> void:
	MeleeParryVFX.spawn_parry_whiff(self, facing)


func spawn_siper_parry(facing: int, clash_world_pos: Vector3 = Vector3.ZERO) -> void:
	MeleeParryVFX.spawn_siper_parry(global_position, _get_stage_host(), facing, clash_world_pos)


func spawn_musket_charge(muzzle_world: Vector3) -> void:
	MusketMotionVFX.spawn_musket_charge(_get_stage_host(), muzzle_world)


func spawn_musket_shot(origin_world: Vector3, dir: Vector3) -> void:
	MusketMotionVFX.spawn_musket_shot(_get_stage_host(), origin_world, dir)


func spawn_flask_pulse() -> void:
	MusketMotionVFX.spawn_flask_pulse(self)


func spawn_dust_puff(world_pos: Vector3, dir_x: float = 0.0, count: int = 3) -> void:
	MusketMotionVFX.spawn_dust_puff(_get_stage_host(), world_pos, dir_x, count)


func spawn_dash_burst(facing: int) -> void:
	MusketMotionVFX.spawn_dash_burst(_get_stage_host(), global_position, facing)


func spawn_hit_sparks(world_pos: Vector3, dir_x: int = 1, heavy: bool = false) -> void:
	MeleeParryVFX.spawn_hit_sparks(_get_stage_host(), world_pos, dir_x, heavy)


func spawn_execution_lock(target_world_pos: Vector3, is_musket: bool = false) -> void:
	ExecutionVFX.spawn_execution_lock(_get_stage_host(), target_world_pos, is_musket)


func spawn_dash_afterimage(source_model_root: Node3D, tint_col: Color, duration: float = 0.28, dash_dir: int = 1) -> void:
	MusketMotionVFX.spawn_dash_afterimage(_get_stage_host(), source_model_root, tint_col, duration, dash_dir)


func spawn_iaijutsu_breath_glint(world_pos: Vector3, floor_pos: Vector3) -> void:
	ExecutionVFX.spawn_iaijutsu_breath_glint(_get_stage_host(), world_pos, floor_pos)


func spawn_iaijutsu_freeze_cut(target_world_pos: Vector3, dash_dir: int) -> Node3D:
	return ExecutionVFX.spawn_iaijutsu_freeze_cut(_get_stage_host(), target_world_pos, dash_dir)


func spawn_execution_detonation(target_world_pos: Vector3, dash_dir: int, is_musket: bool = false) -> void:
	ExecutionVFX.spawn_execution_detonation(_get_stage_host(), target_world_pos, dash_dir, is_musket)


func spawn_execution_thrust(target_world_pos: Vector3, facing: int, is_musket: bool = false) -> void:
	spawn_execution_detonation(target_world_pos, facing, is_musket)


func spawn_execution_cleave(target_world_pos: Vector3, facing: int) -> void:
	spawn_execution_detonation(target_world_pos, facing, false)


func spawn_impact_light(_world_pos: Vector3, _col: Color, _energy: float = 7.5, _range_m: float = 6.5, _duration: float = 0.28) -> void:
	# Transient OmniLight3D instances are intentionally disabled to preserve the 8-omni GL Compatibility cap.
	pass


func spawn_bouncing_sparks(
	world_pos: Vector3, main_dir: Vector3, count: int, spread_rad: float,
	speed_min: float, speed_max: float, palette: Array[Color], include_oil: bool = false
) -> void:
	VFXPrimitives.spawn_bouncing_sparks(_get_stage_host(), world_pos, main_dir, count, spread_rad, speed_min, speed_max, palette, include_oil)


func spawn_skid_sparks(world_pos: Vector3, dir_x: float) -> void:
	spawn_bouncing_sparks(Vector3(world_pos.x, 0.14, world_pos.z), Vector3(-signf(dir_x), 0.35, 0.0), 3, 0.40, 2.4, 5.0, [Color("FFFDF5"), Color("F5A623")], false)


func spawn_guard_shatter(world_pos: Vector3, facing: int) -> void:
	MeleeParryVFX.spawn_guard_shatter(_get_stage_host(), world_pos, facing)


func spawn_corpse_smoke_puff(world_pos: Vector3) -> void:
	MusketMotionVFX.spawn_corpse_smoke_puff(_get_stage_host(), world_pos)


func _get_stage_host() -> Node3D:
	var stage := get_parent().get_parent() if get_parent() else null
	return (stage as Node3D) if stage is Node3D else self
