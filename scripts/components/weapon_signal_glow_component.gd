class_name WeaponSignalGlowComponent
extends Node
## Drives amber/crimson telegraph glow on weapon fuller/blade and body cel rim shader parameters.

@export var mount_path: NodePath = ^"../BoneWeaponMountComponent"
@export var model_root_path: NodePath = ^"../ModelPivot"
@export var cel_applier_path: NodePath = ^"../CelMaterialApplier"
@export var body_mesh_name: String = "tripo_node_df57f2d3"
@export var blade_surface_idx: int = 0
@export var fuller_surface_idx: int = 3
@export var amber_color: Color = Color("FFB224")
@export var crimson_color: Color = Color("FF1E42")
@export var idle_fuller_p1_color: Color = Color("E05228")
@export var idle_fuller_p2_color: Color = Color("D9243C")
@export var idle_rim_p1_color: Color = Color(0.96, 0.58, 0.22, 1.0)
@export var idle_rim_p2_color: Color = Color(0.95, 0.28, 0.28, 1.0)
@export var active_fuller_amber_energy: float = 2.6
@export var active_fuller_crimson_energy: float = 3.4
@export var active_blade_amber_energy: float = 0.45
@export var active_blade_crimson_energy: float = 0.80

@export_group("Blade Steel Neutralization")
@export var neutralize_blade_tint: bool = true
@export var blade_albedo_override: Color = Color(0.58, 0.58, 0.58, 1.0)
@export var blade_shadow_tint: Color = Color(0.24, 0.24, 0.24, 1.0)
@export var blade_rim_color: Color = Color(0.88, 0.88, 0.88, 1.0)
@export var blade_specular_strength: float = 0.10

var _blade_mat: ShaderMaterial
var _fuller_mat: ShaderMaterial
var _body_cel_mat: ShaderMaterial


func _ready() -> void:
	var mount := get_node_or_null(mount_path) as BoneWeaponMountComponent
	if mount:
		mount.weapon_equipped.connect(_on_weapon_equipped)
		if mount.weapon_instance:
			_on_weapon_equipped(mount.weapon_instance)


func set_signal(active: bool, crimson: bool, is_p2: bool = false) -> void:
	var col := crimson_color if crimson else amber_color
	var idle_fuller_col := idle_fuller_p2_color if is_p2 else idle_fuller_p1_color
	var idle_fuller_energy := 0.55 if is_p2 else 0.22
	if _fuller_mat:
		_fuller_mat.set_shader_parameter("emission_color", col if active else idle_fuller_col)
		_fuller_mat.set_shader_parameter(
			"emission_energy",
			(active_fuller_crimson_energy if crimson else active_fuller_amber_energy) if active else idle_fuller_energy
		)
	if _blade_mat:
		_blade_mat.set_shader_parameter("emission_color", col)
		_blade_mat.set_shader_parameter(
			"emission_energy",
			(active_blade_crimson_energy if crimson else active_blade_amber_energy) if active else 0.0
		)
	if _body_cel_mat:
		if active:
			_body_cel_mat.set_shader_parameter("rim_color", col)
			_body_cel_mat.set_shader_parameter("rim_strength", 0.85 if crimson else 0.65)
			_body_cel_mat.set_shader_parameter("ambient_rim_strength", 0.18 if crimson else 0.14)
		else:
			_body_cel_mat.set_shader_parameter("rim_color", idle_rim_p2_color if is_p2 else idle_rim_p1_color)
			_body_cel_mat.set_shader_parameter("rim_strength", 0.52 if is_p2 else 0.42)
			_body_cel_mat.set_shader_parameter("ambient_rim_strength", 0.12 if is_p2 else 0.10)


func _on_weapon_equipped(weapon: Node3D) -> void:
	_blade_mat = null
	_fuller_mat = null
	_cache_body_cel_material()
	if weapon:
		_cache_weapon_materials(weapon)
	if neutralize_blade_tint and _blade_mat:
		_blade_mat.set_shader_parameter("albedo_color", blade_albedo_override)
		_blade_mat.set_shader_parameter("shadow_tint", blade_shadow_tint)
		_blade_mat.set_shader_parameter("specular_strength", blade_specular_strength)
		_blade_mat.set_shader_parameter("rim_color", blade_rim_color)
		_blade_mat.set_shader_parameter("rim_strength", 0.35)
		_blade_mat.set_shader_parameter("ambient_rim_strength", 0.14)
	set_signal(false, false, false)


func _cache_weapon_materials(weapon_node: Node) -> void:
	if weapon_node is MeshInstance3D:
		var mi := weapon_node as MeshInstance3D
		if mi.mesh:
			var sc := mi.mesh.get_surface_count()
			if sc > fuller_surface_idx:
				if sc > blade_surface_idx:
					var m0 := mi.get_surface_override_material(blade_surface_idx)
					if m0 is ShaderMaterial:
						_blade_mat = m0 as ShaderMaterial
				var m3 := mi.get_surface_override_material(fuller_surface_idx)
				if m3 is ShaderMaterial:
					_fuller_mat = m3 as ShaderMaterial
				return
			elif sc > 0:
				var lower := mi.name.to_lower()
				var mat := mi.get_surface_override_material(0)
				if mat is ShaderMaterial:
					if _fuller_mat == null and (lower.contains("glow") or lower.contains("core") or lower.contains("rune")):
						_fuller_mat = mat as ShaderMaterial
					elif _blade_mat == null and (lower.contains("blade") or lower.contains("edge") or lower.contains("head")):
						_blade_mat = mat as ShaderMaterial
	for child in weapon_node.get_children():
		_cache_weapon_materials(child)
		if _fuller_mat != null and _blade_mat != null:
			return


func _cache_body_cel_material() -> void:
	var model_root := get_node_or_null(model_root_path)
	if model_root == null:
		return
	var body_mesh: MeshInstance3D = null
	if not body_mesh_name.is_empty():
		body_mesh = model_root.find_child(body_mesh_name, true, false) as MeshInstance3D
	if body_mesh == null:
		body_mesh = _find_first_mesh(model_root)
	if body_mesh and body_mesh.mesh and body_mesh.mesh.get_surface_count() > 0:
		var mat := body_mesh.get_surface_override_material(0)
		var cel_applier := get_node_or_null(cel_applier_path) as CelMaterialApplier
		if mat == null and cel_applier:
			cel_applier.apply_all()
			mat = body_mesh.get_surface_override_material(0)
		if mat is ShaderMaterial:
			_body_cel_mat = mat as ShaderMaterial


func _find_first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child in node.get_children():
		var found := _find_first_mesh(child)
		if found:
			return found
	return null
