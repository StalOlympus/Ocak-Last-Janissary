class_name VFXPrimitives
extends RefCounted
## Shared shader/texture constants and primitive combat VFX spawners.

const SLASH_SHADER: Shader = preload("res://shaders/slash_vfx.gdshader")
const RING_SHADER: Shader = preload("res://shaders/ring_vfx.gdshader")
const TAPERED_CUT_SHADER: Shader = preload("res://shaders/tapered_cut_vfx.gdshader")

const TEX_EXPLODE_MASK: Texture2D = preload("res://assets/textures/vfx/vfx_explode_mask.png")
const TEX_SMOKE_8X8: Texture2D = preload("res://assets/textures/vfx/vfx_smoke_8x8.png")


static func spawn_tapered_cut(
	host: Node3D,
	world_pos: Vector3,
	length_m: float,
	width_m: float,
	angle_rad: float,
	outer_col: Color,
	core_col: Color,
	duration: float,
	slide_vec: Vector3 = Vector3.ZERO
) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = TAPERED_CUT_SHADER
	mat.render_priority = 3
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("outer_color", outer_col)
	mat.set_shader_parameter("core_color", core_col)
	mat.set_shader_parameter("alpha_mult", 1.0)
	mat.set_shader_parameter("taper_power", 1.35)

	var quad := QuadMesh.new()
	quad.size = Vector2(length_m, width_m)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.rotation.z = angle_rad
	mi.material_override = mat
	host.add_child(mi)
	mi.global_position = world_pos

	var tween := mi.create_tween()
	tween.set_parallel(true)
	tween.tween_property(mat, "shader_parameter/progress", 1.0, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(mat, "shader_parameter/alpha_mult", 0.0, duration * 0.25).set_delay(duration * 0.75)
	if slide_vec != Vector3.ZERO:
		tween.tween_property(mi, "position", mi.position + slide_vec, duration).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(mi.queue_free)


static func spawn_ring_quad(
	host: Node3D,
	world_pos: Vector3,
	size_m: float,
	shape_mode: int,
	start_r: float,
	end_r: float,
	thickness: float,
	outer_col: Color,
	core_col: Color,
	duration: float,
	spin_rad: float = 0.0
) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = RING_SHADER
	mat.render_priority = 2
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("thickness", thickness)
	mat.set_shader_parameter("shape_mode", shape_mode)
	mat.set_shader_parameter("start_radius", start_r)
	mat.set_shader_parameter("end_radius", end_r)
	mat.set_shader_parameter("outer_color", outer_col)
	mat.set_shader_parameter("core_color", core_col)
	mat.set_shader_parameter("alpha_mult", 1.0)

	var quad := QuadMesh.new()
	quad.size = Vector2(size_m, size_m)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	host.add_child(mi)
	mi.global_position = world_pos

	var tween := mi.create_tween()
	tween.set_parallel(true)
	tween.tween_property(mat, "shader_parameter/progress", 1.0, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(mat, "shader_parameter/alpha_mult", 0.0, duration * 0.28).set_delay(duration * 0.72)
	if absf(spin_rad) > 0.001:
		tween.tween_property(mi, "rotation:z", spin_rad, duration)
	tween.chain().tween_callback(mi.queue_free)


static func spawn_floor_ripple(
	host: Node3D,
	floor_world_pos: Vector3,
	size_m: float,
	outer_col: Color,
	core_col: Color,
	duration: float
) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = RING_SHADER
	mat.render_priority = 2
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("thickness", 0.048)
	mat.set_shader_parameter("shape_mode", 0)
	mat.set_shader_parameter("start_radius", 0.14)
	mat.set_shader_parameter("end_radius", 0.96)
	mat.set_shader_parameter("outer_color", outer_col)
	mat.set_shader_parameter("core_color", core_col)
	mat.set_shader_parameter("alpha_mult", 1.0)

	var quad := QuadMesh.new()
	quad.size = Vector2(size_m, size_m)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.rotation.x = -PI * 0.5
	mi.material_override = mat
	host.add_child(mi)
	mi.global_position = floor_world_pos

	var tween := mi.create_tween()
	tween.set_parallel(true)
	tween.tween_property(mat, "shader_parameter/progress", 1.0, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(mat, "shader_parameter/alpha_mult", 0.0, duration * 0.25).set_delay(duration * 0.75)
	tween.chain().tween_callback(mi.queue_free)


static func spawn_bouncing_sparks(
	host: Node3D,
	world_pos: Vector3,
	main_dir: Vector3,
	count: int,
	spread_rad: float,
	speed_min: float,
	speed_max: float,
	palette: Array[Color],
	include_oil: bool = false
) -> void:
	var burst := BouncingSparkBurst.new()
	host.add_child(burst)
	burst.setup(world_pos, main_dir, count, spread_rad, speed_min, speed_max, palette, include_oil)
