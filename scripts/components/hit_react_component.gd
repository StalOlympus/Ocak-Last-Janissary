class_name HitReactComponent
extends Node
## Applies directional flinch offsets, white hit-flash, and micro-knockback on incoming hits.

@export var model_pivot_path: NodePath = ^"../ModelPivot"
@export var model_root_path: NodePath = ^"../ModelPivot"
@export var cel_applier_path: NodePath = ^"../CelMaterialApplier"
@export var motion_path: NodePath = ^"../ArenaMotionComponent"
@export var flash_duration: float = 0.10
@export var flash_white_duration: float = 0.065
@export var offset_px: float = 0.12
@export var knockback_impulse: float = 0.16
@export var flinch_cooldown: float = 0.95

var active_func: Callable
var suppress_offset_func: Callable
var _timer: float = 0.0
var _white_timer: float = 0.0
var _flinch_cd: float = 0.0
var _body_mat: ShaderMaterial
var _saved_emission_col: Color = Color.BLACK
var _saved_emission_energy: float = 0.0


func _physics_process(delta: float) -> void:
	if _flinch_cd > 0.0:
		_flinch_cd = maxf(0.0, _flinch_cd - delta)
	if _white_timer > 0.0:
		_white_timer -= delta
		if _white_timer <= 0.0 and _body_mat:
			_body_mat.set_shader_parameter("emission_color", _saved_emission_col)
			_body_mat.set_shader_parameter("emission_energy", _saved_emission_energy)
	if _timer <= 0.0:
		return
	_timer -= delta
	if _timer <= 0.0:
		var is_active := true if not active_func.is_valid() else bool(active_func.call())
		if is_active:
			var pivot := get_node_or_null(model_pivot_path) as Node3D
			if pivot:
				pivot.position.x = 0.0


func react(dir_x: float) -> void:
	_timer = flash_duration
	_trigger_white_flash()
	if suppress_offset_func.is_valid() and bool(suppress_offset_func.call()):
		return
	var pivot := get_node_or_null(model_pivot_path) as Node3D
	if pivot:
		pivot.position.x = signf(dir_x) * offset_px
	if absf(dir_x) > 0.01 and knockback_impulse > 0.0:
		var motion := get_node_or_null(motion_path) as ArenaMotionComponent
		if motion:
			motion.move_x(signf(dir_x) * knockback_impulse)


func try_consume_flinch() -> bool:
	if _flinch_cd > 0.0:
		return false
	_flinch_cd = flinch_cooldown
	return true


func cancel() -> void:
	_timer = 0.0
	_flinch_cd = 0.0
	if _white_timer > 0.0 and _body_mat:
		_white_timer = 0.0
		_body_mat.set_shader_parameter("emission_color", _saved_emission_col)
		_body_mat.set_shader_parameter("emission_energy", _saved_emission_energy)
	var pivot := get_node_or_null(model_pivot_path) as Node3D
	if pivot:
		pivot.position.x = 0.0


func _trigger_white_flash() -> void:
	if _body_mat == null:
		_cache_body_mat()
	if _body_mat == null:
		return
	if _white_timer <= 0.0:
		var ec: Variant = _body_mat.get_shader_parameter("emission_color")
		var ee: Variant = _body_mat.get_shader_parameter("emission_energy")
		_saved_emission_col = ec if ec is Color else Color.BLACK
		_saved_emission_energy = float(ee) if ee != null else 0.0
	_white_timer = flash_white_duration
	_body_mat.set_shader_parameter("emission_color", Color("FFFDF5"))
	_body_mat.set_shader_parameter("emission_energy", 1.55)


func _cache_body_mat() -> void:
	var root := get_node_or_null(model_root_path)
	if root == null:
		return
	var mi := _find_first_mesh(root)
	if mi and mi.mesh and mi.mesh.get_surface_count() > 0:
		var mat := mi.get_surface_override_material(0)
		if mat == null:
			var applier := get_node_or_null(cel_applier_path) as CelMaterialApplier
			if applier:
				applier.apply_all()
				mat = mi.get_surface_override_material(0)
		if mat is ShaderMaterial:
			_body_mat = mat as ShaderMaterial


func _find_first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child in node.get_children():
		var found := _find_first_mesh(child)
		if found:
			return found
	return null
