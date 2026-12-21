class_name ArenaMotionComponent
extends Node
## 2.5D arena floor/gravity solver, horizontal clamping, parabolic leaps, and facing controller.

enum FacingMode { ROTATE_Y, SCALE_X }

@export var min_x: float = -6.3
@export var max_x: float = 6.3
@export var ground_y: float = 0.0
@export var catwalk_y: float = 2.095
@export var catwalk_threshold_y: float = 1.35
@export var gravity_up: float = 48.0
@export var gravity_down: float = 72.0
@export var max_fall_speed: float = 26.0
@export var facing_mode: FacingMode = FacingMode.ROTATE_Y
@export var model_pivot_path: NodePath = ^"../ModelPivot"
@export var attack_area_path: NodePath = ^"../AttackArea"
@export var attack_area_offset_x: float = 1.05

var facing: int = -1
var vel_x: float = 0.0
var vel_y: float = 0.0
var target_floor_y: float = 0.0
var is_airborne: bool = false


func _ready() -> void:
	var body := get_parent() as Node3D
	if body:
		target_floor_y = body.global_position.y
	set_facing(facing)


func _physics_process(delta: float) -> void:
	var body := get_parent() as Node3D
	if body == null:
		return
	if is_airborne or absf(body.global_position.y - target_floor_y) > 0.02:
		var grav := gravity_up if vel_y > 0.0 else gravity_down
		vel_y = maxf(vel_y - grav * delta, -max_fall_speed)
		body.global_position.y += vel_y * delta
		if vel_y <= 0.0 and body.global_position.y <= target_floor_y:
			body.global_position.y = target_floor_y
			vel_y = 0.0
			is_airborne = false
	if body.global_position.y < ground_y:
		body.global_position.y = ground_y
		if vel_y < 0.0:
			vel_y = 0.0
		is_airborne = false


func floor_for(y: float) -> float:
	return catwalk_y if y > catwalk_threshold_y else ground_y


func clamp_x(x: float) -> float:
	return clampf(x, min_x, max_x)


func move_x(dx: float) -> void:
	var body := get_parent() as Node3D
	if body:
		body.global_position.x = clampf(body.global_position.x + dx, min_x, max_x)


func step_x(delta: float) -> void:
	move_x(vel_x * delta)


func set_facing(dir: int) -> void:
	facing = 1 if dir >= 0 else -1
	var model_pivot := get_node_or_null(model_pivot_path) as Node3D
	if model_pivot:
		if facing_mode == FacingMode.ROTATE_Y:
			model_pivot.rotation.y = (PI * 0.5) if facing > 0 else (-PI * 0.5)
		else:
			model_pivot.scale.x = float(facing) * absf(model_pivot.scale.x)
	var attack_area := get_node_or_null(attack_area_path) as Node3D
	if attack_area:
		attack_area.position.x = attack_area_offset_x * float(facing)


func face_toward(target_x: float, deadzone: float = 0.0) -> void:
	var body := get_parent() as Node3D
	if body == null:
		return
	var dx := target_x - body.global_position.x
	if absf(dx) > deadzone:
		set_facing(1 if dx > 0.0 else -1)


func launch_arc(target_x: float, dest_floor_y: float, apex_y: float, max_vx: float = 9.5) -> float:
	var body := get_parent() as Node3D
	if body == null:
		return 0.2
	vel_y = sqrt(2.0 * gravity_up * maxf(0.25, apex_y - body.global_position.y))
	var t_up := vel_y / gravity_up
	var t_down := sqrt(2.0 * maxf(0.05, apex_y - dest_floor_y) / gravity_down)
	var flight_t := t_up + t_down
	var clamped_tx := clampf(target_x, min_x, max_x)
	vel_x = clampf((clamped_tx - body.global_position.x) / maxf(0.18, flight_t), -max_vx, max_vx)
	target_floor_y = dest_floor_y
	is_airborne = true
	return flight_t


func land(land_y: float) -> void:
	var body := get_parent() as Node3D
	if body:
		body.global_position.y = land_y
	target_floor_y = land_y
	vel_x = 0.0
	vel_y = 0.0
	is_airborne = false


func reset_to(pos: Vector3, dir: int = -1) -> void:
	var body := get_parent() as Node3D
	if body:
		body.global_position = pos
	land(pos.y)
	set_facing(dir)
