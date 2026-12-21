class_name CelMaterialApplier
extends Node

const CEL_SHADER: Shader = preload("res://shaders/cel_pixel_3band.gdshader")
const OUTLINE_SHADER: Shader = preload("res://shaders/outline_hull.gdshader")

@export var target_root: NodePath
@export var apply_outline: bool = false
@export var outline_px: float = 1.0
@export var outline_color: Color = Color("0D1021")
@export var shadow_tint: Color = Color("1B2240")
@export var ambient_floor: float = 0.30
@export var shadow_lift: float = 0.0
@export var albedo_light_lift: float = 0.0
@export var rim_strength: float = 0.12
@export var albedo_darken: float = 1.0
@export var albedo_desaturate: float = 0.0
@export var specular_strength: float = 0.15
@export var rim_color: Color = Color("9CEBFF")
@export var ambient_rim_strength: float = 0.0
@export var max_emission_energy: float = 4.0
@export var texture_lod: float = 0.0
@export var light_wrap: float = 0.0
@export var apply_on_ready: bool = true


func _ready() -> void:
	if apply_on_ready:
		call_deferred("apply_all")


func apply_all() -> void:
	var root_node := get_node_or_null(target_root)
	if root_node:
		apply_to_node(root_node)


func apply_to_node(root_node: Node) -> void:
	if root_node == null:
		return
	if root_node is MeshInstance3D:
		_process_mesh_instance(root_node as MeshInstance3D)
	for child in root_node.get_children():
		apply_to_node(child)


func _process_mesh_instance(mi: MeshInstance3D) -> void:
	if mi.mesh == null:
		return
	if apply_outline:
		mi.extra_cull_margin = maxf(mi.extra_cull_margin, 3.0)
	var surf_count := mi.mesh.get_surface_count()
	for i in range(surf_count):
		var src_mat := mi.get_active_material(i)
		if src_mat is ShaderMaterial and (src_mat as ShaderMaterial).shader == CEL_SHADER:
			continue
		var cel_mat := _build_cel_material(src_mat, mi.name, i)
		mi.set_surface_override_material(i, cel_mat)


func _build_cel_material(src_mat: Material, mesh_name: String = "", surf_idx: int = 0) -> ShaderMaterial:
	var cel_mat := ShaderMaterial.new()
	cel_mat.shader = CEL_SHADER
	cel_mat.set_shader_parameter("shadow_tint", shadow_tint)
	cel_mat.set_shader_parameter("ambient_floor", ambient_floor)
	cel_mat.set_shader_parameter("shadow_lift", shadow_lift)
	cel_mat.set_shader_parameter("albedo_light_lift", albedo_light_lift)
	cel_mat.set_shader_parameter("rim_strength", rim_strength)
	cel_mat.set_shader_parameter("albedo_darken", albedo_darken)
	cel_mat.set_shader_parameter("albedo_desaturate", albedo_desaturate)
	cel_mat.set_shader_parameter("specular_strength", specular_strength)
	cel_mat.set_shader_parameter("rim_color", rim_color)
	cel_mat.set_shader_parameter("ambient_rim_strength", ambient_rim_strength)
	cel_mat.set_shader_parameter("texture_lod", texture_lod)
	cel_mat.set_shader_parameter("light_wrap", light_wrap)

	var is_emissive := false
	if src_mat is BaseMaterial3D:
		var base_mat := src_mat as BaseMaterial3D
		cel_mat.set_shader_parameter("albedo_color", base_mat.albedo_color)
		if base_mat.albedo_texture:
			cel_mat.set_shader_parameter("albedo_texture", base_mat.albedo_texture)
			cel_mat.set_shader_parameter("use_albedo_texture", 1.0)
		else:
			cel_mat.set_shader_parameter("use_albedo_texture", 0.0)
		if base_mat.emission_enabled and base_mat.emission_energy_multiplier > 0.01:
			cel_mat.set_shader_parameter("emission_color", base_mat.emission)
			cel_mat.set_shader_parameter("emission_energy", minf(base_mat.emission_energy_multiplier, max_emission_energy))
			is_emissive = base_mat.emission_energy_multiplier > 0.5
		else:
			cel_mat.set_shader_parameter("emission_energy", 0.0)
		if apply_outline:
			print("[CelApplier] %s[%d] (%s) col=%s tex=%s em=%s" % [mesh_name, surf_idx, base_mat.get_class(), base_mat.albedo_color, base_mat.albedo_texture != null, is_emissive])
	else:
		print("[CelApplier] %s[%d] non-BaseMaterial3D: %s" % [mesh_name, surf_idx, src_mat.get_class() if src_mat else "null"])
		cel_mat.set_shader_parameter("albedo_color", Color.WHITE)
		cel_mat.set_shader_parameter("use_albedo_texture", 0.0)

	if apply_outline and not is_emissive:
		var outline_mat := ShaderMaterial.new()
		outline_mat.shader = OUTLINE_SHADER
		outline_mat.set_shader_parameter("outline_color", outline_color)
		outline_mat.set_shader_parameter("outline_px", outline_px)
		outline_mat.set_shader_parameter("viewport_size", Vector2(480.0, 270.0))
		cel_mat.next_pass = outline_mat

	return cel_mat
