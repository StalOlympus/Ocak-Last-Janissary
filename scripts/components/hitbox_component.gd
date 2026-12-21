class_name HitboxComponent
extends Area3D

signal hit_landed(hurtbox: HurtboxComponent, hit_pos: Vector3, damage: int)

@onready var _shape_node: CollisionShape3D = $CollisionShape3D

var _damage: int = 18
var _posture_damage: int = 8
var _facing: int = 1
var _active_timer: float = 0.0
var _is_active: bool = false
var _hit_targets: Array[HurtboxComponent] = []


func _ready() -> void:
	collision_layer = 0
	collision_mask = 16
	monitoring = false
	monitorable = false
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	if not _is_active:
		return
	if monitoring:
		_check_overlaps()
	if _active_timer > 0.0:
		_active_timer -= delta
		if _active_timer <= 0.0:
			deactivate()


func activate(
	damage: int,
	posture_damage: int,
	facing: int,
	offset: Vector3,
	box_size: Vector3,
	duration: float
) -> void:
	_damage = damage
	_posture_damage = posture_damage
	_facing = 1 if facing >= 0 else -1
	_active_timer = duration
	_is_active = true
	_hit_targets.clear()

	position = Vector3(offset.x * float(_facing), offset.y, offset.z)
	if _shape_node and _shape_node.shape is BoxShape3D:
		(_shape_node.shape as BoxShape3D).size = box_size

	set_deferred("monitoring", true)


func deactivate() -> void:
	_is_active = false
	_active_timer = 0.0
	set_deferred("monitoring", false)


func _check_overlaps() -> void:
	for area in get_overlapping_areas():
		_try_hit(area)


func _on_area_entered(area: Area3D) -> void:
	if _is_active:
		_try_hit(area)


func _try_hit(area: Area3D) -> void:
	if not (area is HurtboxComponent):
		return
	var hurtbox := area as HurtboxComponent
	if _hit_targets.has(hurtbox):
		return
	var hit_pos := (global_position + hurtbox.global_position) * 0.5
	var dir := Vector3(float(_facing), 0.0, 0.0)
	if hurtbox.receive_hit(_damage, _posture_damage, hit_pos, dir):
		_hit_targets.append(hurtbox)
		hit_landed.emit(hurtbox, hit_pos, _damage)
