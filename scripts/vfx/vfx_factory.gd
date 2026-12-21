class_name VFXFactory
extends RefCounted

const FLIPBOOK_SHADER: Shader = preload("res://shaders/vfx_flipbook_cel.gdshader")
const BURST_DISSOLVE_SHADER: Shader = preload("res://shaders/vfx_burst_dissolve.gdshader")
const SLASH_STREAK_TEX: Texture2D = preload("res://assets/textures/vfx/vfx_slash_streaks.png")


static func make_unshaded_material(col: Color, priority: int = 2) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.render_priority = priority
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = col
	return mat


static func apply_slash_streaks(slash_mat: ShaderMaterial, strength: float = 0.65) -> void:
	slash_mat.set_shader_parameter("streak_tex", SLASH_STREAK_TEX)
	slash_mat.set_shader_parameter("streak_strength", strength)


static func spawn_flipbook_burst(
	host: Node3D,
	world_pos: Vector3,
	tex: Texture2D,
	cols: int,
	rows: int,
	size_m: float,
	outer_col: Color,
	core_col: Color,
	duration: float,
	angle_rad: float = 0.0,
	use_luma_alpha: bool = false,
	billboard: bool = true,
	priority: int = 3
) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = FLIPBOOK_SHADER
	mat.render_priority = priority
	mat.set_shader_parameter("flipbook_tex", tex)
	mat.set_shader_parameter("cols", cols)
	mat.set_shader_parameter("rows", rows)
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("outer_color", outer_col)
	mat.set_shader_parameter("core_color", core_col)
	mat.set_shader_parameter("alpha_mult", 1.0)
	mat.set_shader_parameter("use_luma_alpha", use_luma_alpha)
	mat.set_shader_parameter("use_tex_color", false)
	mat.set_shader_parameter("billboard_enabled", billboard)
	mat.set_shader_parameter("spin_rad", angle_rad)

	var quad := QuadMesh.new()
	quad.size = Vector2(size_m, size_m)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	mi.global_position = world_pos

	var tween := mi.create_tween()
	tween.set_parallel(true)
	tween.tween_property(mat, "shader_parameter/progress", 0.999, maxf(0.05, duration))
	tween.tween_property(mat, "shader_parameter/alpha_mult", 0.0, duration * 0.28).set_delay(duration * 0.72)
	tween.chain().tween_callback(mi.queue_free)
	return mi


static func spawn_dissolve_burst(
	host: Node3D,
	world_pos: Vector3,
	tex: Texture2D,
	size_m: float,
	outer_col: Color,
	core_col: Color,
	duration: float,
	angle_rad: float = 0.0,
	scale_end: float = 1.45,
	priority: int = 3
) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = BURST_DISSOLVE_SHADER
	mat.render_priority = priority
	mat.set_shader_parameter("mask_tex", tex)
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("outer_color", outer_col)
	mat.set_shader_parameter("core_color", core_col)
	mat.set_shader_parameter("alpha_mult", 1.0)
	mat.set_shader_parameter("billboard_enabled", true)
	mat.set_shader_parameter("spin_rad", angle_rad)

	var quad := QuadMesh.new()
	quad.size = Vector2(size_m, size_m)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	mi.global_position = world_pos

	var tween := mi.create_tween()
	tween.set_parallel(true)
	tween.tween_property(mat, "shader_parameter/progress", 1.0, maxf(0.05, duration)).set_ease(Tween.EASE_OUT)
	tween.tween_property(mi, "scale", Vector3(scale_end, scale_end, 1.0), maxf(0.05, duration)).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(mi.queue_free)
	return mi


static func build_crescent_mesh(inner_r: float, outer_r: float, start_a: float, end_a: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a0 := lerpf(start_a, end_a, t0)
		var a1 := lerpf(start_a, end_a, t1)
		var w0 := sin(t0 * PI)
		var w1 := sin(t1 * PI)
		var r_in0 := lerpf(outer_r, inner_r, w0)
		var r_in1 := lerpf(outer_r, inner_r, w1)

		var p0 := Vector3(cos(a0) * r_in0, sin(a0) * r_in0, 0.0)
		var p1 := Vector3(cos(a0) * outer_r, sin(a0) * outer_r, 0.0)
		var p2 := Vector3(cos(a1) * outer_r, sin(a1) * outer_r, 0.0)
		var p3 := Vector3(cos(a1) * r_in1, sin(a1) * r_in1, 0.0)

		st.set_uv(Vector2(t0, 0.0))
		st.add_vertex(p0)
		st.set_uv(Vector2(t0, 1.0))
		st.add_vertex(p1)
		st.set_uv(Vector2(t1, 1.0))
		st.add_vertex(p2)

		st.set_uv(Vector2(t0, 0.0))
		st.add_vertex(p0)
		st.set_uv(Vector2(t1, 1.0))
		st.add_vertex(p2)
		st.set_uv(Vector2(t1, 0.0))
		st.add_vertex(p3)
	st.generate_normals()
	return st.commit()
