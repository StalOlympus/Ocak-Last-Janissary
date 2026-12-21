class_name EnemyTelegraphVFXComponent
extends Node3D
## Spawns amber/crimson telegraph eye-glints and crescent slash VFX for enemies.

const RING_VFX_SHADER: Shader = preload("res://shaders/ring_vfx.gdshader")
const SLASH_VFX_SHADER: Shader = preload("res://shaders/slash_vfx.gdshader")

@export var amber_color: Color = Color("FFB224")
@export var crimson_color: Color = Color("FF1E42")
@export var amber_core_color: Color = Color("FFFDF5")
@export var crimson_core_color: Color = Color("FFF0F5")

var _telegraph_vfx_root: Node3D


func clear_telegraph() -> void:
	if _telegraph_vfx_root and is_instance_valid(_telegraph_vfx_root):
		_telegraph_vfx_root.queue_free()
	_telegraph_vfx_root = null


func spawn_telegraph(crimson: bool, facing: int) -> void:
	clear_telegraph()
	var root := Node3D.new()
	root.name = "TelegraphVFX"
	add_child(root)
	_telegraph_vfx_root = root

	var dur := 0.24 if crimson else 0.18
	var col := crimson_color if crimson else amber_color
	var core := crimson_core_color if crimson else amber_core_color
	var anchor := Vector3(float(facing) * 0.42, 1.38, 0.34)
	var size_m := 0.68 if crimson else 0.54

	_add_ring_quad(root, anchor, size_m, 3, 0.0, 0.0, 0.045, col, core, dur, true)

	var tween := root.create_tween()
	tween.tween_interval(dur + 0.04)
	tween.tween_callback(root.queue_free)


func spawn_parry_window_flash(facing: int) -> void:
	var root := Node3D.new()
	add_child(root)
	var anchor := Vector3(float(facing) * 0.48, 1.34, 0.36)
	_add_ring_quad(root, anchor, 0.42, 3, 0.0, 0.0, 0.05, Color("F5A623"), Color("FFFDF5"), 0.10, true)
	var tween := root.create_tween()
	tween.tween_interval(0.14)
	tween.tween_callback(root.queue_free)


func spawn_slash(crimson: bool, facing: int, origin_pos: Vector3, host: Node3D = null) -> void:
	var target_host := host
	if target_host == null and get_parent():
		target_host = get_parent().get_parent() as Node3D
	if target_host == null:
		return

	var vfx_root := Node3D.new()
	target_host.add_child(vfx_root)
	vfx_root.global_position = origin_pos + Vector3(float(facing) * 0.90, 1.20, 0.30)
	vfx_root.scale = Vector3(float(facing), 1.0, 1.0) * (1.22 if crimson else 1.05)
	vfx_root.rotation.z = -0.22 if crimson else 0.18

	var outer_col := crimson_color if crimson else amber_color
	var slash_mat := ShaderMaterial.new()
	slash_mat.shader = SLASH_VFX_SHADER
	slash_mat.render_priority = 3
	VFXFactory.apply_slash_streaks(slash_mat, 0.65)
	slash_mat.set_shader_parameter("progress", 0.0)
	slash_mat.set_shader_parameter("sweep_dir", 1.0)
	slash_mat.set_shader_parameter("outer_color", outer_col)
	slash_mat.set_shader_parameter("mid_color", outer_col)
	slash_mat.set_shader_parameter("core_color", amber_core_color)
	slash_mat.set_shader_parameter("alpha_mult", 1.0)

	var arc := MeshInstance3D.new()
	arc.mesh = VFXFactory.build_crescent_mesh(0.50, 1.58, deg_to_rad(-88.0), deg_to_rad(88.0), 20)
	arc.material_override = slash_mat
	vfx_root.add_child(arc)

	var tween := vfx_root.create_tween()
	tween.set_parallel(true)
	tween.tween_property(slash_mat, "shader_parameter/progress", 1.0, 0.20).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(slash_mat, "shader_parameter/alpha_mult", 0.0, 0.07).set_delay(0.15)
	tween.chain().tween_callback(vfx_root.queue_free)


func _add_ring_quad(
	parent: Node3D,
	local_pos: Vector3,
	size_m: float,
	shape_mode: int,
	start_r: float,
	end_r: float,
	thickness: float,
	outer_col: Color,
	core_col: Color,
	duration: float,
	pulse_scale: bool
) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = RING_VFX_SHADER
	mat.render_priority = 3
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
	mi.position = local_pos
	mi.material_override = mat
	parent.add_child(mi)

	var tween := mi.create_tween()
	tween.set_parallel(true)
	tween.tween_property(mat, "shader_parameter/progress", 1.0, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	if pulse_scale:
		mi.scale = Vector3(0.45, 0.45, 1.0)
		tween.tween_property(mi, "scale", Vector3(1.18, 1.18, 1.0), duration * 0.28).set_ease(Tween.EASE_OUT)
		tween.tween_property(mi, "scale", Vector3(0.92, 0.92, 1.0), duration * 0.35).set_delay(duration * 0.28)
		tween.tween_property(mi, "scale", Vector3(1.15, 1.15, 1.0), duration * 0.35).set_delay(duration * 0.63)
