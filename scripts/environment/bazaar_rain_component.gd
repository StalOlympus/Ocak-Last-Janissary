class_name BazaarRainComponent
extends GPUParticles3D

@export var follow_target_path: NodePath

var _follow_target: Node3D


func _ready() -> void:
	if not follow_target_path.is_empty():
		_follow_target = get_node_or_null(follow_target_path) as Node3D
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	amount = 110
	lifetime = 1.15
	preprocess = 0.6
	visibility_aabb = AABB(Vector3(-9.0, -2.0, -5.0), Vector3(18.0, 9.0, 8.0))

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(7.5, 0.25, 2.2)
	proc.direction = Vector3(-0.14, -1.0, 0.0)
	proc.spread = 3.0
	proc.initial_velocity_min = 9.0
	proc.initial_velocity_max = 12.0
	proc.gravity = Vector3.ZERO
	process_material = proc

	var streak := QuadMesh.new()
	streak.size = Vector2(0.018, 0.48)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.55, 0.82, 0.92, 0.28)
	streak.material = mat
	draw_pass_1 = streak


func _process(_delta: float) -> void:
	if _follow_target and is_instance_valid(_follow_target):
		global_position.x = _follow_target.global_position.x
