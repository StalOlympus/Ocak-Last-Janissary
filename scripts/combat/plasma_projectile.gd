class_name PlasmaProjectile
extends Area3D

const TEX_FLARE_CROSS: Texture2D = preload("res://assets/textures/vfx/vfx_flare_cross.png")
const TEX_EXPLODE_MASK: Texture2D = preload("res://assets/textures/vfx/vfx_explode_mask.png")

var direction: Vector3 = Vector3.LEFT
var speed: float = 9.2
var damage: int = 60
var posture_damage: int = 40

var _deflected: bool = false
var _lifetime: float = 3.2
var _shooter: Node3D
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _flare_mat: StandardMaterial3D


func setup(origin_pos: Vector3, dir: Vector3, shooter: Node3D = null, spd: float = 9.2) -> void:
	direction = dir.normalized()
	_shooter = shooter
	speed = spd
	if is_inside_tree():
		global_position = origin_pos
	else:
		position = origin_pos
	if _mesh:
		_mesh.rotation.z = atan2(direction.y, direction.x)


func _ready() -> void:
	add_to_group(&"projectiles")
	collision_layer = 8
	collision_mask = 33
	monitoring = true
	monitorable = true

	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.22
	shape.shape = sphere
	add_child(shape)

	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = Color("18D6D0")
	_mat.emission_enabled = true
	_mat.emission = Color("18D6D0")
	_mat.emission_energy_multiplier = 3.0

	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.46, 0.12, 0.12)
	_mesh.mesh = box
	_mesh.material_override = _mat
	_mesh.rotation.z = atan2(direction.y, direction.x)
	add_child(_mesh)

	_flare_mat = StandardMaterial3D.new()
	_flare_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flare_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flare_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flare_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_flare_mat.albedo_texture = TEX_FLARE_CROSS
	_flare_mat.albedo_color = Color("18D6D0")
	var flare := MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(0.58, 0.58)
	flare.mesh = fq
	flare.material_override = _flare_mat
	flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.add_child(flare)

	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	_lifetime -= delta
	if _lifetime <= 0.0:
		queue_free()


func is_parryable() -> bool:
	return not _deflected


func on_parried_by(_player: Node3D, facing: int) -> void:
	if _deflected:
		return
	_deflected = true
	_lifetime = 2.2
	if _shooter and is_instance_valid(_shooter):
		var target_pos := _shooter.global_position + Vector3(0.0, 0.35, 0.0)
		var aim := target_pos - global_position
		aim.z = 0.0
		if aim.length_squared() > 0.01:
			direction = aim.normalized()
		else:
			direction = Vector3(float(facing), 0.0, 0.0)
	else:
		direction = Vector3(float(facing), 0.0, 0.0)

	speed *= 1.6
	collision_layer = 0
	set_deferred("collision_mask", 17)
	if _mesh:
		_mesh.rotation.z = atan2(direction.y, direction.x)
		_mesh.scale = Vector3(1.35, 1.35, 1.35)
	if _mat:
		_mat.albedo_color = Color("F59E2D")
		_mat.emission = Color("F59E2D")
		_mat.emission_energy_multiplier = 3.6
	if _flare_mat:
		_flare_mat.albedo_color = Color("F59E2D")


func _on_area_entered(area: Area3D) -> void:
	if not _deflected:
		var owner_node := area.get_parent()
		if owner_node and owner_node.has_method("apply_enemy_hit"):
			if bool(owner_node.call("apply_enemy_hit", 1, false, direction)):
				_spawn_impact_burst(Color("18D6D0"))
				queue_free()
	else:
		if area is HurtboxComponent:
			(area as HurtboxComponent).receive_hit(damage, posture_damage, global_position, direction)
			CombatQuery.play_sfx(self, &"hit_heavy", -3.0)
			_spawn_impact_burst(Color("F59E2D"))
			queue_free()


func _on_body_entered(_body: Node3D) -> void:
	_spawn_impact_burst(Color("F59E2D") if _deflected else Color("18D6D0"))
	queue_free()


func _spawn_impact_burst(col: Color) -> void:
	var host := get_parent() as Node3D
	if host:
		VFXFactory.spawn_dissolve_burst(host, global_position + Vector3(0.0, 0.0, 0.16), TEX_EXPLODE_MASK, 0.72, col, Color("FFFDF5"), 0.16, 0.0, 1.35)
