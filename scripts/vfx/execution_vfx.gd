class_name ExecutionVFX
extends RefCounted
## Static builders for iaijutsu execution locks, breath glints, freeze cuts, and detonations.


static func spawn_execution_lock(host: Node3D, target_world_pos: Vector3, is_musket: bool = false) -> void:
	var outer_col := Color("18D6D0") if is_musket else Color("F5A623")
	VFXPrimitives.spawn_ring_quad(
		host, Vector3(target_world_pos.x, target_world_pos.y, 0.18),
		1.25, 3, 0.15, 0.95, 0.04, outer_col, Color("FFFDF5"), 0.14, 0.0
	)


static func spawn_iaijutsu_breath_glint(host: Node3D, world_pos: Vector3, floor_pos: Vector3) -> void:
	VFXPrimitives.spawn_ring_quad(
		host, Vector3(world_pos.x, world_pos.y, 0.24),
		0.95, 3, 0.12, 0.96, 0.04, Color("F5A623"), Color("FFFDF5"), 0.13, 0.0
	)
	VFXPrimitives.spawn_floor_ripple(
		host, Vector3(floor_pos.x, 0.035, floor_pos.z),
		1.9, Color("F5A623"), Color("FFFDF5"), 0.18
	)


static func spawn_iaijutsu_freeze_cut(host: Node3D, target_world_pos: Vector3, dash_dir: int) -> Node3D:
	var mat := ShaderMaterial.new()
	mat.shader = VFXPrimitives.TAPERED_CUT_SHADER
	mat.render_priority = 4
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("outer_color", Color("E01E48"))
	mat.set_shader_parameter("core_color", Color("FFFDF5"))
	mat.set_shader_parameter("alpha_mult", 1.0)
	mat.set_shader_parameter("taper_power", 0.85)

	var quad := QuadMesh.new()
	quad.size = Vector2(4.8, 0.09)
	var mi := MeshInstance3D.new()
	mi.name = "IaijutsuFreezeCut"
	mi.mesh = quad
	mi.rotation.z = deg_to_rad(-8.0) * float(dash_dir)
	mi.material_override = mat
	host.add_child(mi)
	mi.global_position = Vector3(target_world_pos.x, target_world_pos.y, 0.24)
	mi.create_tween().tween_property(mat, "shader_parameter/progress", 0.36, 0.055).set_ease(Tween.EASE_OUT)
	return mi


static func spawn_execution_detonation(host: Node3D, target_world_pos: Vector3, dash_dir: int, is_musket: bool = false) -> void:
	var accent_col := Color("18D6D0") if is_musket else Color("E01E48")

	var wreck := WreckageShatterBurst.new()
	host.add_child(wreck)
	wreck.setup(target_world_pos, dash_dir, 10, accent_col)

	VFXPrimitives.spawn_floor_ripple(host, Vector3(target_world_pos.x, 0.035, target_world_pos.z), 3.8, accent_col, Color("FFFDF5"), 0.24)

	var cut_angle := 0.0 if is_musket else (deg_to_rad(-14.0) if dash_dir >= 0 else (PI + deg_to_rad(14.0)))
	VFXPrimitives.spawn_tapered_cut(
		host, Vector3(target_world_pos.x, target_world_pos.y, 0.22),
		4.4, 0.34, cut_angle, accent_col, Color("FFFDF5"), 0.24, Vector3(float(dash_dir) * 0.45, -0.05, 0.0)
	)
	VFXFactory.spawn_dissolve_burst(
		host, Vector3(target_world_pos.x, target_world_pos.y, 0.24),
		VFXPrimitives.TEX_EXPLODE_MASK, 1.65, accent_col, Color("FFFDF5"), 0.28, 0.0, 1.55, 1
	)
	VFXPrimitives.spawn_bouncing_sparks(
		host, target_world_pos, Vector3(float(dash_dir), 0.24, 0.0),
		22, 0.72, 6.5, 14.5, [Color("FFFDF5"), accent_col, Color("F5A623")], true
	)

	var skid_mat := VFXFactory.make_unshaded_material(Color("0D1021") if is_musket else Color("6E0E24"))
	var skid_quad := QuadMesh.new()
	skid_quad.size = Vector2(2.6, 0.36)
	var skid := MeshInstance3D.new()
	skid.mesh = skid_quad
	skid.rotation.x = -PI * 0.5
	skid.material_override = skid_mat
	host.add_child(skid)
	skid.global_position = Vector3(target_world_pos.x + float(dash_dir) * 0.9, 0.03, target_world_pos.z)

	var skid_tw := skid.create_tween()
	skid_tw.set_parallel(true)
	skid_tw.tween_property(skid, "scale:x", 1.35, 0.22).set_ease(Tween.EASE_OUT)
	skid_tw.tween_property(skid_mat, "albedo_color:a", 0.0, 0.9).set_delay(0.7)
	skid_tw.chain().tween_callback(skid.queue_free)
