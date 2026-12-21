class_name EvidentLightGlowComponent
extends Node3D

const LIGHT_CONE_SHADER: Shader = preload("res://shaders/light_cone_vfx.gdshader")

@export var glow_color: Color = Color("FF8C24")
@export var core_color: Color = Color("FFF5D6")
@export var halo_size: float = 1.45
@export var halo_intensity: float = 0.72
@export var halo_z_offset: float = -0.10
@export var spawn_cone: bool = true
@export var cone_size: Vector2 = Vector2(2.6, 3.3)
@export var cone_intensity: float = 0.26
@export var spawn_floor_pool: bool = true
@export var floor_pool_size: Vector2 = Vector2(3.2, 2.2)
@export var floor_pool_intensity: float = 0.34
@export var core_bulb_size: float = 0.22
@export var spawn_upward_plume: bool = false
@export var plume_color: Color = Color("18D6D0")
@export var plume_size: Vector2 = Vector2(1.4, 1.3)
@export var plume_offset_y: float = 0.45
@export var plume_offset_z: float = -0.10
@export var plume_intensity: float = 0.48

var _parent_light: Light3D
var _ref_energy: float = 1.0
var _entries: Array[Dictionary] = []


func _ready() -> void:
	_parent_light = get_parent() as Light3D
	if _parent_light:
		_ref_energy = maxf(0.1, _parent_light.light_energy)

	if core_bulb_size > 0.005:
		var flame_sz := core_bulb_size * 2.1
		_add_glow_quad(
			"FlameCore",
			Vector2(flame_sz, flame_sz),
			Vector3(0.0, 0.0, 0.08),
			Vector3.ZERO,
			0,
			glow_color,
			core_color,
			0.85,
			2
		)

	if halo_size > 0.05 and halo_intensity > 0.005:
		_add_glow_quad(
			"RadialHalo",
			Vector2(halo_size, halo_size),
			Vector3(0.0, 0.0, halo_z_offset),
			Vector3.ZERO,
			0,
			glow_color,
			core_color,
			halo_intensity,
			0
		)

	if spawn_cone and cone_intensity > 0.005:
		_add_glow_quad(
			"LightCone",
			cone_size,
			Vector3(0.0, -cone_size.y * 0.48, -0.06),
			Vector3.ZERO,
			1,
			glow_color,
			core_color,
			cone_intensity,
			1
		)

	if spawn_floor_pool and floor_pool_intensity > 0.005:
		_add_glow_quad(
			"FloorLightPool",
			floor_pool_size,
			Vector3(0.0, 0.025 - global_position.y, 0.35),
			Vector3(-PI * 0.5, 0.0, 0.0),
			0,
			glow_color,
			core_color,
			floor_pool_intensity,
			1
		)

	if spawn_upward_plume:
		_add_glow_quad(
			"UpwardPlume",
			plume_size,
			Vector3(0.0, plume_offset_y, plume_offset_z),
			Vector3.ZERO,
			2,
			plume_color,
			Color("FFFDF5"),
			plume_intensity,
			1
		)


func _process(_delta: float) -> void:
	if _parent_light == null or _entries.is_empty():
		return
	var ratio := clampf(_parent_light.light_energy / _ref_energy, 0.25, 1.8)
	for e in _entries:
		var mat: ShaderMaterial = e["mat"]
		var base_i := float(e["base_intensity"])
		mat.set_shader_parameter("intensity", base_i * ratio)


func _add_glow_quad(
	node_name: String,
	size_v: Vector2,
	local_pos: Vector3,
	local_rot: Vector3,
	mode: int,
	g_col: Color,
	c_col: Color,
	base_intensity: float,
	priority: int
) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = LIGHT_CONE_SHADER
	mat.render_priority = priority
	mat.set_shader_parameter("glow_color", g_col)
	mat.set_shader_parameter("core_color", c_col)
	mat.set_shader_parameter("intensity", base_intensity)
	mat.set_shader_parameter("glow_mode", mode)

	var quad := QuadMesh.new()
	quad.size = size_v
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = quad
	mi.position = local_pos
	mi.rotation = local_rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = mat
	add_child(mi)

	_entries.append({
		"mat": mat,
		"base_intensity": base_intensity,
	})
