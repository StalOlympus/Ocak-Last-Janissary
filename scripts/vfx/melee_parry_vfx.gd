class_name MeleeParryVFX
extends RefCounted
## Static builders for player Yatağan slashes, Siper parry bursts, hit sparks, and guard shatter.


static func spawn_yatagan_slash(parent: Node3D, host: Node3D, facing: int, combo_step: int) -> void:
	var vfx_root := Node3D.new()
	var height := 1.12 + float(combo_step == 2) * 0.08
	vfx_root.position = Vector3(facing * 0.62, height, 0.24)
	vfx_root.scale.x = float(facing)
	if combo_step == 2:
		vfx_root.rotation.x = 0.24; vfx_root.rotation.z = -0.36
	elif combo_step == 3:
		vfx_root.scale *= 1.28; vfx_root.rotation.z = 0.06
	else:
		vfx_root.rotation.z = 0.22
	parent.add_child(vfx_root)

	var sweep_dir := -1.0 if combo_step == 2 else 1.0
	var duration := 0.22 if combo_step == 3 else 0.17
	var accent := Color("E01E48") if combo_step == 3 else (Color("F5A623") if combo_step == 2 else Color("18D6D0"))

	var slash_mat := ShaderMaterial.new()
	slash_mat.shader = VFXPrimitives.SLASH_SHADER
	slash_mat.render_priority = 3
	VFXFactory.apply_slash_streaks(slash_mat, 0.65)
	slash_mat.set_shader_parameter("progress", 0.0)
	slash_mat.set_shader_parameter("sweep_dir", sweep_dir)
	slash_mat.set_shader_parameter("alpha_mult", 1.0)
	slash_mat.set_shader_parameter("core_color", Color("FFFDF5"))
	slash_mat.set_shader_parameter("outer_color", accent)
	slash_mat.set_shader_parameter("mid_color", accent)

	var arc := MeshInstance3D.new()
	arc.mesh = VFXFactory.build_crescent_mesh(0.42, 1.42, deg_to_rad(-88.0), deg_to_rad(88.0), 20)
	arc.material_override = slash_mat
	vfx_root.add_child(arc)

	var tween := vfx_root.create_tween()
	tween.set_parallel(true)
	tween.tween_property(slash_mat, "shader_parameter/progress", 1.0, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(slash_mat, "shader_parameter/alpha_mult", 0.0, duration * 0.25).set_delay(duration * 0.75)

	if combo_step == 3:
		_add_finisher_wave(vfx_root, tween, Vector3(0.45, -0.78, 0.04), Vector3(1.38, 0.055, 0.05), Color("E01E48"), 1.80, 0.18)
		_add_finisher_wave(vfx_root, tween, Vector3(0.45, -0.78, 0.05), Vector3(1.32, 0.025, 0.05), Color("FFFDF5"), 1.75, 0.15)
	tween.chain().tween_callback(vfx_root.queue_free)

	var spark_count := 6 if combo_step == 3 else 3
	VFXPrimitives.spawn_bouncing_sparks(
		host, parent.global_position + Vector3(float(facing) * 0.85, height, 0.0),
		Vector3(float(facing), 0.12 if combo_step == 2 else -0.08, 0.0),
		spark_count, 0.42, 5.2, 9.5 if combo_step == 3 else 7.6, [Color("FFFDF5"), accent], false
	)


static func _add_finisher_wave(root: Node3D, tween: Tween, pos: Vector3, sz: Vector3, col: Color, end_sx: float, dur: float) -> void:
	var mat := VFXFactory.make_unshaded_material(col)
	var wave := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = sz
	wave.mesh = box
	wave.position = pos
	wave.material_override = mat
	root.add_child(wave)
	tween.tween_property(wave, "scale:x", end_sx, dur)
	tween.tween_property(mat, "albedo_color:a", 0.0, dur)


static func spawn_siper_stance(parent: Node3D, facing: int) -> void:
	var stance_root := Node3D.new()
	stance_root.position = Vector3(facing * 0.56, 1.15, 0.22)
	parent.add_child(stance_root)
	var tween := stance_root.create_tween()
	tween.set_parallel(true)
	for cfg in [[Color("18D6D0"), Vector3(0.06, 0.64, 0.05), 0.0], [Color("FFFDF5"), Vector3(0.025, 0.58, 0.05), 0.01]]:
		var bar := MeshInstance3D.new()
		var bbox := BoxMesh.new()
		bbox.size = cfg[1]
		bar.mesh = bbox
		bar.position = Vector3(0.0, 0.0, cfg[2])
		bar.rotation.z = -0.18 * float(facing)
		bar.material_override = VFXFactory.make_unshaded_material(cfg[0])
		stance_root.add_child(bar)
		tween.tween_property(bar, "scale", Vector3(0.0, 1.15, 1.0), 0.14)
	tween.chain().tween_callback(stance_root.queue_free)


static func spawn_parry_whiff(parent: Node3D, facing: int) -> void:
	var whiff_root := Node3D.new()
	whiff_root.position = Vector3(facing * 0.52, 1.05, 0.20)
	parent.add_child(whiff_root)
	var mat := VFXFactory.make_unshaded_material(Color(0.55, 0.24, 0.30, 0.75))
	var puff := MeshInstance3D.new()
	var pbox := BoxMesh.new()
	pbox.size = Vector3(0.28, 0.14, 0.08)
	puff.mesh = pbox
	puff.material_override = mat
	whiff_root.add_child(puff)
	var tween := whiff_root.create_tween()
	tween.set_parallel(true)
	tween.tween_property(puff, "position:y", -0.28, 0.22)
	tween.tween_property(puff, "scale", Vector3(1.25, 0.35, 1.0), 0.22)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tween.chain().tween_callback(whiff_root.queue_free)


static func spawn_siper_parry(origin_pos: Vector3, host: Node3D, facing: int, clash_world_pos: Vector3 = Vector3.ZERO) -> void:
	var clash_pos := clash_world_pos if clash_world_pos != Vector3.ZERO else (origin_pos + Vector3(float(facing) * 0.62, 1.15, 0.0))
	VFXPrimitives.spawn_floor_ripple(host, Vector3(clash_pos.x, 0.035, clash_pos.z), 2.2, Color("18D6D0"), Color("FFFDF5"), 0.20)
	VFXPrimitives.spawn_ring_quad(host, Vector3(clash_pos.x, clash_pos.y, 0.18), 1.85, 0, 0.16, 0.96, 0.034, Color("18D6D0"), Color("FFFDF5"), 0.19, 0.0)
	VFXPrimitives.spawn_ring_quad(host, Vector3(clash_pos.x, clash_pos.y, 0.20), 1.45, 3, 0.15, 0.95, 0.04, Color("18D6D0"), Color("FFFDF5"), 0.14, 0.0)
	var deflect_angle := (0.0 if facing >= 0 else PI) + deg_to_rad(-24.0) * float(facing)
	VFXPrimitives.spawn_tapered_cut(host, Vector3(clash_pos.x, clash_pos.y, 0.21), 1.55, 0.11, deflect_angle, Color("F5A623"), Color("FFFDF5"), 0.16)
	VFXPrimitives.spawn_bouncing_sparks(
		host, clash_pos, Vector3(float(facing), 0.22, 0.0), 14, 0.62, 7.5, 13.5,
		[Color("FFFDF5"), Color("F5A623"), Color("18D6D0")], false
	)


static func spawn_hit_sparks(host: Node3D, world_pos: Vector3, dir_x: int = 1, heavy: bool = false) -> void:
	var cut_len := 1.15 if heavy else 0.78
	var cut_wid := 0.13 if heavy else 0.095
	var base_ang := (0.0 if dir_x >= 0 else PI) + deg_to_rad(28.0 if heavy else -22.0) * float(dir_x)
	var cut_col := Color("F5A623") if heavy else Color("18D6D0")
	VFXPrimitives.spawn_tapered_cut(host, world_pos + Vector3(0.0, 0.0, 0.22), cut_len, cut_wid, base_ang, cut_col, Color("FFFDF5"), 0.15 if heavy else 0.12)
	VFXPrimitives.spawn_bouncing_sparks(
		host, world_pos, Vector3(float(dir_x), 0.22, 0.0), 9 if heavy else 5,
		0.65, 4.8, 9.2 if heavy else 7.0, [Color("FFFDF5"), cut_col], heavy
	)


static func spawn_guard_shatter(host: Node3D, world_pos: Vector3, facing: int) -> void:
	VFXFactory.spawn_dissolve_burst(host, world_pos + Vector3(0.0, 0.0, 0.24), VFXPrimitives.TEX_EXPLODE_MASK, 1.55, Color("FFB224"), Color("FFFDF5"), 0.26, 0.0, 1.48, 2)
	VFXPrimitives.spawn_bouncing_sparks(
		host, world_pos, Vector3(float(facing), 0.25, 0.0), 12, 0.65, 5.5, 11.5, [Color("FFFDF5"), Color("FFB224")], false
	)
