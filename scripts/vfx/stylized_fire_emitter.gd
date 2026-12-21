class_name StylizedFireEmitter
extends Node3D
## Stepped 15 FPS looping hearth flame emitter using a 6x6 flipbook texture (zero OmniLight3Ds).

const FLIPBOOK_SHADER: Shader = preload("res://shaders/vfx_flipbook_cel.gdshader")
const FLAME_TEX: Texture2D = preload("res://assets/textures/vfx/vfx_flame_6x6.png")

@export var flame_scale: float = 1.0
@export var tint_color: Color = Color(1.0, 0.88, 0.68, 1.0)
@export var loop_fps: float = 15.0


func _ready() -> void:
	_spawn_flame_quad(Vector3(0.0, 0.30 * flame_scale, 0.0), Vector2(0.62, 0.72) * flame_scale, 0.0, 2)
	_spawn_flame_quad(Vector3(0.08 * flame_scale, 0.24 * flame_scale, 0.06), Vector2(0.44, 0.54) * flame_scale, 0.25, 3)


func _spawn_flame_quad(local_pos: Vector3, quad_size: Vector2, phase_offset: float, priority: int) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = FLIPBOOK_SHADER
	mat.render_priority = priority
	mat.set_shader_parameter("flipbook_tex", FLAME_TEX)
	mat.set_shader_parameter("cols", 6)
	mat.set_shader_parameter("rows", 6)
	mat.set_shader_parameter("progress", -1.0)
	mat.set_shader_parameter("loop_fps", loop_fps)
	mat.set_shader_parameter("outer_color", tint_color)
	mat.set_shader_parameter("core_color", Color("FFFDF5"))
	mat.set_shader_parameter("alpha_mult", 0.92)
	mat.set_shader_parameter("alpha_cutoff", 0.14)
	mat.set_shader_parameter("use_luma_alpha", false)
	mat.set_shader_parameter("use_tex_color", true)
	mat.set_shader_parameter("billboard_enabled", true)
	mat.set_shader_parameter("spin_rad", phase_offset)

	var quad := QuadMesh.new()
	quad.size = quad_size
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.position = local_pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
