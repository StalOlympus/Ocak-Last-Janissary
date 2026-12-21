class_name MusketMotionVFX
extends RefCounted
## Static builders for cyber-musket shots, flask pulses, dash trails, dust, and corpse smoke.


static func spawn_musket_charge(host: Node3D, muzzle_world: Vector3) -> void:
	var root := Node3D.new()
	host.add_child(root)
	root.global_position = muzzle_world
	var tween := root.create_tween()
	tween.set_parallel(true)

	var ring_mesh := TorusMesh.new(); ring_mesh.inner_radius = 0.22; ring_mesh.outer_radius = 0.28; ring_mesh.rings = 10; ring_mesh.ring_segments = 4
	var ring := MeshInstance3D.new(); ring.mesh = ring_mesh; ring.rotation.x = PI * 0.5; ring.scale = Vector3(1.6, 1.6, 1.6)
	ring.material_override = VFXFactory.make_unshaded_material(Color("18D6D0")); root.add_child(ring)
	tween.tween_property(ring, "scale", Vector3.ZERO, 0.14).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	var core_mat := VFXFactory.make_unshaded_material(Color("FFFDF5"))
	var core := _make_box_mesh(Vector3(0.14, 0.14, 0.14), Color("FFFDF5")); core.scale = Vector3(0.2, 0.2, 0.2); core.material_override = core_mat; root.add_child(core)
	tween.tween_property(core, "scale", Vector3(1.15, 1.15, 1.15), 0.08)
	tween.tween_property(core_mat, "albedo_color:a", 0.0, 0.07).set_delay(0.07)
	tween.chain().tween_callback(root.queue_free)


static func spawn_musket_shot(host: Node3D, origin_world: Vector3, dir: Vector3) -> void:
	var shot_dir := dir.normalized()
	var shot_root := Node3D.new()
	host.add_child(shot_root)
	shot_root.global_position = origin_world
	var shot_angle := atan2(shot_dir.y, shot_dir.x)
	var tween := shot_root.create_tween()
	tween.set_parallel(true)

	VFXFactory.spawn_dissolve_burst(host, origin_world + Vector3(0.0, 0.0, 0.20), VFXPrimitives.TEX_EXPLODE_MASK, 0.78, Color("F5A623"), Color("FFFDF5"), 0.16, shot_angle, 1.5, 2)
	for r_idx in range(2):
		var ring_mesh := TorusMesh.new(); ring_mesh.rings = 12; ring_mesh.ring_segments = 4
		ring_mesh.inner_radius = 0.22 if r_idx == 0 else 0.14; ring_mesh.outer_radius = 0.28 if r_idx == 0 else 0.19
		var ring := MeshInstance3D.new(); ring.mesh = ring_mesh; ring.rotation.z = shot_angle + PI * 0.5; ring.scale = Vector3(0.3, 0.3, 0.3)
		ring.material_override = VFXFactory.make_unshaded_material(Color("18D6D0") if r_idx == 0 else Color("F5A623")); shot_root.add_child(ring)
		var end_s := 1.65 if r_idx == 0 else 1.25
		tween.tween_property(ring, "scale", Vector3(end_s, end_s, end_s), 0.14)
		tween.tween_property(ring, "scale", Vector3.ZERO, 0.04).set_delay(0.14)

	_add_beam(shot_root, tween, Vector3(14.0, 0.18, 0.12), shot_dir * 7.0, shot_angle, Color("18D6D0"), 0.22)
	_add_beam(shot_root, tween, Vector3(14.0, 0.075, 0.08), shot_dir * 7.0 + Vector3(0.0, 0.0, 0.02), shot_angle, Color("FFFDF5"), 0.15)
	for i in range(6):
		var sa := shot_angle + lerpf(deg_to_rad(-26.0), deg_to_rad(26.0), float(i) / 5.0)
		var sdir := Vector3(cos(sa), sin(sa), 0.0)
		var spark := _make_box_mesh(Vector3(0.28, 0.032, 0.032), Color("FFFDF5") if i % 2 == 0 else Color("18D6D0"))
		spark.position = sdir * 0.15; spark.rotation.z = sa
		shot_root.add_child(spark)
		tween.tween_property(spark, "position", sdir * (1.8 + float(i % 3) * 0.45), 0.16).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark, "scale", Vector3.ZERO, 0.16)
	for p in range(2):
		var puff_pos := origin_world + shot_dir * (0.18 * float(p)) + Vector3(0.0, 0.12 * float(p), 0.10)
		var puff := VFXFactory.spawn_flipbook_burst(host, puff_pos, VFXPrimitives.TEX_SMOKE_8X8, 8, 8, 0.52 + 0.14 * float(p), Color(0.56, 0.60, 0.70, 0.78), Color(0.84, 0.86, 0.92, 0.85), 0.36)
		puff.create_tween().tween_property(puff, "global_position", puff_pos + Vector3(shot_dir.x * 0.35, 0.42 + float(p) * 0.14, 0.04), 0.36).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(shot_root.queue_free)


static func spawn_flask_pulse(parent: Node3D) -> void:
	var pulse_mat := VFXFactory.make_unshaded_material(Color("F5A623"))
	var torus := TorusMesh.new(); torus.inner_radius = 0.34; torus.outer_radius = 0.44; torus.rings = 14; torus.ring_segments = 6
	var ring := MeshInstance3D.new(); ring.mesh = torus; ring.position = Vector3(0.0, 0.35, 0.0); ring.material_override = pulse_mat; parent.add_child(ring)
	var tween := ring.create_tween(); tween.set_parallel(true)
	tween.tween_property(ring, "position:y", 1.75, 0.36)
	tween.tween_property(ring, "scale", Vector3(1.35, 1.35, 1.35), 0.36)
	tween.tween_property(pulse_mat, "albedo_color:a", 0.0, 0.36)
	tween.chain().tween_callback(ring.queue_free)


static func spawn_dust_puff(host: Node3D, world_pos: Vector3, dir_x: float = 0.0, count: int = 3) -> void:
	var puff_cnt := mini(count, 3)
	for i in range(puff_cnt):
		var spread := float(i - (puff_cnt - 1) * 0.5) * 0.22
		var start_p := world_pos + Vector3(spread * 0.35, 0.12, 0.14)
		var puff := VFXFactory.spawn_flipbook_burst(host, start_p, VFXPrimitives.TEX_SMOKE_8X8, 8, 8, 0.38, Color(0.68, 0.72, 0.80, 0.68), Color(0.88, 0.90, 0.95, 0.76), 0.28, float(i) * 0.8, false, true, 2)
		puff.create_tween().tween_property(puff, "global_position", start_p + Vector3(dir_x * 0.35 + spread, 0.24 + float(i % 2) * 0.08, 0.02), 0.28).set_ease(Tween.EASE_OUT)


static func spawn_dash_burst(host: Node3D, origin_pos: Vector3, facing: int) -> void:
	var burst_root := Node3D.new()
	host.add_child(burst_root)
	burst_root.global_position = origin_pos + Vector3(-facing * 0.25, 0.92, 0.18)
	var tween := burst_root.create_tween()
	tween.set_parallel(true)
	for i in range(4):
		var streak := _make_box_mesh(Vector3(0.42, 0.036, 0.04), Color("18D6D0") if i % 2 == 0 else Color("FFFDF5"))
		streak.position = Vector3(0.0, float(i - 1.5) * 0.24, 0.0)
		burst_root.add_child(streak)
		tween.tween_property(streak, "position:x", -float(facing) * 0.85, 0.15).set_ease(Tween.EASE_OUT)
		tween.tween_property(streak, "scale", Vector3.ZERO, 0.15)
	tween.chain().tween_callback(burst_root.queue_free)


static func spawn_dash_afterimage(host: Node3D, source_model_root: Node3D, tint_col: Color, duration: float = 0.28, dash_dir: int = 1) -> void:
	if source_model_root == null: return
	var dir_f := 1.0 if dash_dir >= 0 else -1.0
	var ghost_root := Node3D.new()
	host.add_child(ghost_root)
	ghost_root.global_position = source_model_root.global_position
	ghost_root.rotation.z = deg_to_rad(-16.0) * dir_f
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 1; mat.albedo_color = Color(tint_col.r, tint_col.g, tint_col.b, 0.80)
	for p in [[Vector3(0.42, 0.92, 0.12), Vector3(0.0, 0.86, 0.0)], [Vector3(0.24, 0.48, 0.10), Vector3(0.08 * dir_f, 1.50, 0.0)], [Vector3(0.55, 0.42, 0.10), Vector3(-0.22 * dir_f, 0.34, 0.0)]]:
		ghost_root.add_child(_make_ghost_box(p[0], p[1], mat))
	for sy in [0.55, 1.00, 1.42]:
		ghost_root.add_child(_make_ghost_box(Vector3(0.65, 0.04, 0.04), Vector3(-0.42 * dir_f, sy, 0.02), mat))
	var tween := ghost_root.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, maxf(0.08, duration)).set_ease(Tween.EASE_OUT)
	tween.tween_callback(ghost_root.queue_free)


static func spawn_corpse_smoke_puff(host: Node3D, world_pos: Vector3) -> void:
	var start_p := Vector3(world_pos.x, 0.28, 0.15)
	var puff := VFXFactory.spawn_flipbook_burst(host, start_p, VFXPrimitives.TEX_SMOKE_8X8, 8, 8, 0.58, Color(0.32, 0.36, 0.46, 0.62), Color(0.56, 0.60, 0.72, 0.68), 0.62, 0.0, false, true, 2)
	puff.create_tween().tween_property(puff, "global_position", start_p + Vector3(0.08, 0.56, 0.04), 0.62).set_ease(Tween.EASE_OUT)


static func _add_beam(root: Node3D, tween: Tween, sz: Vector3, pos: Vector3, ang: float, col: Color, dur: float) -> void:
	var beam := _make_box_mesh(sz, col)
	beam.position = pos; beam.rotation.z = ang
	root.add_child(beam)
	tween.tween_property(beam, "scale", Vector3(1.0, 0.0, 0.0), dur).set_ease(Tween.EASE_OUT)


static func _make_box_mesh(sz: Vector3, col: Color) -> MeshInstance3D:
	var box := BoxMesh.new(); box.size = sz
	var mi := MeshInstance3D.new(); mi.mesh = box; mi.material_override = VFXFactory.make_unshaded_material(col)
	return mi


static func _make_ghost_box(sz: Vector3, pos: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var box := BoxMesh.new(); box.size = sz
	var mi := MeshInstance3D.new(); mi.mesh = box; mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.material_override = mat
	return mi
