class_name MeleeStrikeComponent
extends Node
## Manages enemy melee AttackArea hit/parry windows, lunge deceleration, and player hit checks.

@export var attack_area_path: NodePath = ^"../AttackArea"
@export var motion_path: NodePath = ^"../ArenaMotionComponent"
@export var collision_layer: int = 8
@export var collision_mask: int = 32
@export var player_block_dist: float = 0.75
@export var lunge_decel: float = 18.0

var current_lunge_speed: float = 0.0
var hit_player_this_swing: bool = false


func _ready() -> void:
	var area := _get_area()
	if area:
		area.collision_layer = collision_layer
		area.collision_mask = collision_mask
		area.monitoring = false
		area.set_deferred("monitorable", false)


func prime(lunge_speed: float) -> void:
	current_lunge_speed = lunge_speed
	hit_player_this_swing = false


func open_parry_window() -> void:
	var area := _get_area()
	if area:
		area.set_deferred("monitorable", true)


func begin_strike(crimson: bool) -> void:
	hit_player_this_swing = false
	var area := _get_area()
	if area:
		area.set_deferred("monitoring", true)
		area.set_deferred("monitorable", not crimson)


func check_hit(crimson: bool, facing: int, damage: int = 1) -> bool:
	var area := _get_area()
	if hit_player_this_swing or area == null or not area.monitoring:
		return false
	for overlap in area.get_overlapping_areas():
		var owner_node := overlap.get_parent()
		if owner_node and owner_node.has_method("apply_enemy_hit"):
			if bool(owner_node.call("apply_enemy_hit", damage, crimson, Vector3(float(facing), 0.0, 0.0))):
				hit_player_this_swing = true
				return true
	return false


func check_radius_hit(
	player: Node3D,
	origin_pos: Vector3,
	radius_x: float = 2.25,
	radius_y: float = 1.35,
	unparryable: bool = true,
	damage: int = 1
) -> bool:
	if hit_player_this_swing or player == null:
		return false
	var dx := player.global_position.x - origin_pos.x
	var dy := player.global_position.y - origin_pos.y
	if absf(dx) <= radius_x and absf(dy) <= radius_y and player.has_method("apply_enemy_hit"):
		var hit_dir := 1.0 if absf(dx) < 0.05 else signf(dx)
		if bool(player.call("apply_enemy_hit", damage, unparryable, Vector3(hit_dir, 0.0, 0.0))):
			hit_player_this_swing = true
			return true
	return false


func advance_lunge(delta: float, player: Node3D, facing: int) -> void:
	var body := get_parent() as Node3D
	if body == null:
		return
	var blocked_by_player := false
	if player:
		var dx := player.global_position.x - body.global_position.x
		if absf(dx) < player_block_dist and signf(dx) == float(facing):
			blocked_by_player = true
	if not blocked_by_player and current_lunge_speed > 0.05:
		var motion := get_node_or_null(motion_path) as ArenaMotionComponent
		if motion:
			motion.move_x(float(facing) * current_lunge_speed * delta)
		else:
			body.global_position.x += float(facing) * current_lunge_speed * delta
	current_lunge_speed = move_toward(current_lunge_speed, 0.0, lunge_decel * delta)


func disable() -> void:
	var area := _get_area()
	if area:
		area.set_deferred("monitoring", false)
		area.set_deferred("monitorable", false)


func _get_area() -> Area3D:
	return get_node_or_null(attack_area_path) as Area3D
