class_name GuardShieldVFX
extends MeshInstance3D
## Curved amber hex energy barrier shown while a boss/elite holds active Guard.

const SHIELD_SHADER: Shader = preload("res://shaders/energy_shield_vfx.gdshader")
const HEX_TEX: Texture2D = preload("res://assets/textures/vfx/vfx_shield_hex.png")

var _mat: ShaderMaterial
var _tween: Tween
var _shattering: bool = false


func _ready() -> void:
	name = "GuardShieldVFX"
	var sphere := SphereMesh.new()
	sphere.radius = 0.72
	sphere.height = 1.65
	sphere.radial_segments = 16
	sphere.rings = 10
	mesh = sphere
	scale = Vector3(0.32, 1.0, 0.85)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_mat = ShaderMaterial.new()
	_mat.shader = SHIELD_SHADER
	_mat.render_priority = 4
	_mat.set_shader_parameter("hex_tex", HEX_TEX)
	_mat.set_shader_parameter("shield_color", Color("FFB224"))
	_mat.set_shader_parameter("core_color", Color("FFFDF5"))
	_mat.set_shader_parameter("hex_tiling", 4.0)
	_mat.set_shader_parameter("opacity", 0.0)
	_mat.set_shader_parameter("hit_ripple", 0.0)
	_mat.set_shader_parameter("shatter_progress", 0.0)
	material_override = _mat
	visible = false


func activate(facing: int) -> void:
	_kill_tween()
	_shattering = false
	position = Vector3(float(facing) * 0.56, 1.05, 0.08)
	visible = true
	_mat.set_shader_parameter("shatter_progress", 0.0)
	_mat.set_shader_parameter("hit_ripple", 0.0)
	_tween = create_tween()
	_tween.tween_property(_mat, "shader_parameter/opacity", 0.82, 0.12).set_ease(Tween.EASE_OUT)


func pulse_hit() -> void:
	if not visible or _shattering:
		return
	_kill_tween()
	_mat.set_shader_parameter("opacity", 0.96)
	_mat.set_shader_parameter("hit_ripple", 0.02)
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_mat, "shader_parameter/hit_ripple", 1.0, 0.24).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_mat, "shader_parameter/opacity", 0.82, 0.24)


func shatter() -> void:
	if not visible:
		return
	_kill_tween()
	_shattering = true
	_mat.set_shader_parameter("opacity", 1.0)
	_mat.set_shader_parameter("hit_ripple", 0.15)
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_mat, "shader_parameter/shatter_progress", 1.0, 0.26).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_mat, "shader_parameter/hit_ripple", 1.0, 0.26)
	_tween.chain().tween_callback(func() -> void:
		_shattering = false
		visible = false
	)


func deactivate() -> void:
	if _shattering:
		return
	_kill_tween()
	visible = false
	if _mat:
		_mat.set_shader_parameter("opacity", 0.0)


func _kill_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = null
