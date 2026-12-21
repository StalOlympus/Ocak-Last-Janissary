class_name HurtboxComponent
extends Area3D

signal hit_received(damage: int, posture_damage: int, hit_pos: Vector3, from_dir: Vector3)

@export var health_path: NodePath
@export var hurtbox_layer: int = 16

var _health: HealthComponent


func _ready() -> void:
	collision_layer = hurtbox_layer
	collision_mask = 0
	monitoring = false
	monitorable = true
	if not health_path.is_empty():
		_health = get_node_or_null(health_path) as HealthComponent
	if _health == null and get_parent():
		_health = get_parent().find_child("HealthComponent", true, false) as HealthComponent


func receive_hit(damage: int, posture_damage: int, hit_pos: Vector3, from_dir: Vector3) -> bool:
	if _health and _health.is_dead:
		return false
	var owner_node := get_parent()
	if owner_node and owner_node.has_method("try_block_incoming_hit"):
		if bool(owner_node.call("try_block_incoming_hit", damage, posture_damage, hit_pos, from_dir)):
			return true
	var applied := true
	if _health:
		applied = _health.apply_damage(damage, posture_damage, from_dir)
	if applied:
		hit_received.emit(damage, posture_damage, hit_pos, from_dir)
	return applied
