class_name EnergyBarrierGate
extends StaticBody3D
## Lockable Neo-Ottoman hex energy barrier sealing room transitions until cleared.

const SHIELD_SHADER: Shader = preload("res://shaders/energy_shield_vfx.gdshader")
const HEX_TEX: Texture2D = preload("res://assets/textures/vfx/vfx_shield_hex.png")

@export var starts_locked: bool = false
@export var barrier_height: float = 4.2
@export var locked_color: Color = Color("FF3248")
@export var core_color: Color = Color("FFFDF5")

var _locked: bool = false
var _col_shape: CollisionShape3D
var _wall_mesh: MeshInstance3D
var _wall_mat: ShaderMaterial
var _tween: Tween


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_build_visuals()
	if starts_locked:
		lock(false)
	else:
		unlock(false)


func is_locked() -> bool:
	return _locked


func lock(play_fx: bool = true) -> void:
	_locked = true
	_kill_tween()
	if _col_shape:
		_col_shape.set_deferred("disabled", false)
	if _wall_mesh and _wall_mat:
		_wall_mesh.visible = true
		_wall_mat.set_shader_parameter("shatter_progress", 0.0)
		_wall_mat.set_shader_parameter("hit_ripple", 0.0)
		if play_fx:
			_wall_mat.set_shader_parameter("opacity", 0.0)
			_tween = create_tween()
			_tween.tween_property(_wall_mat, "shader_parameter/opacity", 0.78, 0.22).set_ease(Tween.EASE_OUT)
			CombatQuery.play_sfx(self, &"scifi_energy_impact", -8.0, 0.04, 0.72)
		else:
			_wall_mat.set_shader_parameter("opacity", 0.78)


func unlock(play_fx: bool = true) -> void:
	_locked = false
	_kill_tween()
	if _col_shape:
		_col_shape.set_deferred("disabled", true)
	if _wall_mesh == null or _wall_mat == null:
		return
	if play_fx and _wall_mesh.visible:
		_wall_mat.set_shader_parameter("opacity", 0.95)
		_wall_mat.set_shader_parameter("hit_ripple", 0.15)
		_tween = create_tween()
		_tween.set_parallel(true)
		_tween.tween_property(_wall_mat, "shader_parameter/shatter_progress", 1.0, 0.32).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_wall_mat, "shader_parameter/hit_ripple", 1.0, 0.32)
		_tween.chain().tween_callback(func() -> void:
			if not _locked and _wall_mesh:
				_wall_mesh.visible = false
		)
		var pvfx := CombatQuery.get_player_vfx(self)
		if pvfx:
			pvfx.spawn_bouncing_sparks(global_position + Vector3(0.0, 1.4, 0.0), Vector3.UP, 10, PI * 0.7, 4.0, 9.0, [core_color, locked_color, Color("FFB224")], false)
		CombatQuery.play_sfx(self, &"posture_break", -5.0, 0.04, 1.15)
	else:
		_wall_mesh.visible = false
		_wall_mat.set_shader_parameter("opacity", 0.0)


func reset_gate() -> void:
	if starts_locked:
		lock(false)
	else:
		unlock(false)


func _build_visuals() -> void:
	_col_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.45, barrier_height, 3.6)
	_col_shape.shape = box
	_col_shape.position = Vector3(0.0, barrier_height * 0.5, 0.0)
	add_child(_col_shape)

	var bronze_mat := StandardMaterial3D.new()
	bronze_mat.albedo_color = Color(0.28, 0.20, 0.11, 1.0)
	bronze_mat.metallic = 0.65
	bronze_mat.roughness = 0.55

	var trim_mat := VFXFactory.make_unshaded_material(Color("B8863E"), 1)
	var pylon_mesh := BoxMesh.new()
	pylon_mesh.size = Vector3(0.56, 0.22, 1.9)
	var base := MeshInstance3D.new()
	base.mesh = pylon_mesh
	base.position = Vector3(0.0, 0.11, 0.0)
	base.material_override = bronze_mat
	add_child(base)

	var cap := MeshInstance3D.new()
	cap.mesh = pylon_mesh
	cap.position = Vector3(0.0, barrier_height - 0.11, 0.0)
	cap.material_override = bronze_mat
	add_child(cap)

	var strip_mesh := BoxMesh.new()
	strip_mesh.size = Vector3(0.18, 0.05, 1.95)
	for py in [0.22, barrier_height - 0.22]:
		var strip := MeshInstance3D.new()
		strip.mesh = strip_mesh
		strip.position = Vector3(0.0, py, 0.0)
		strip.material_override = trim_mat
		add_child(strip)

	_wall_mat = ShaderMaterial.new()
	_wall_mat.shader = SHIELD_SHADER
	_wall_mat.render_priority = 3
	_wall_mat.set_shader_parameter("hex_tex", HEX_TEX)
	_wall_mat.set_shader_parameter("shield_color", locked_color)
	_wall_mat.set_shader_parameter("core_color", core_color)
	_wall_mat.set_shader_parameter("hex_tiling", 6.0)
	_wall_mat.set_shader_parameter("opacity", 0.0)
	_wall_mat.set_shader_parameter("hit_ripple", 0.0)
	_wall_mat.set_shader_parameter("shatter_progress", 0.0)

	var wbox := BoxMesh.new()
	wbox.size = Vector3(0.14, barrier_height - 0.44, 1.65)
	_wall_mesh = MeshInstance3D.new()
	_wall_mesh.name = "BarrierEnergyWall"
	_wall_mesh.mesh = wbox
	_wall_mesh.position = Vector3(0.0, barrier_height * 0.5, 0.0)
	_wall_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wall_mesh.material_override = _wall_mat
	add_child(_wall_mesh)


func _kill_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = null
