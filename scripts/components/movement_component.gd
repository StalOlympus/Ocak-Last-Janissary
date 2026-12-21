class_name MovementComponent
extends Node

@export var body_path: NodePath
@export var run_speed: float = 6.4
@export var ground_accel: float = 68.0
@export var ground_decel: float = 62.0
@export var turn_accel_mult: float = 1.65
@export var air_accel: float = 42.0
@export var air_decel: float = 22.0
@export var jump_velocity: float = 12.6
@export var gravity: float = 28.0
@export var fall_gravity_mult: float = 1.55
@export var apex_gravity_mult: float = 0.65
@export var jump_cut_mult: float = 0.45
@export var dash_speed: float = 15.0
@export var dash_duration: float = 0.17
@export var dash_cooldown: float = 0.42
@export var dash_recovery: float = 0.09
var air_dash_used: bool = false
@export var coyote_time: float = 0.12
@export var drop_through_duration: float = 0.22
@export var catwalk_collision_layer: int = 2
@export var catwalk_pass_min_y: float = 2.04

var body: CharacterBody3D
var facing: int = 1
var coyote_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var drop_through_timer: float = 0.0


func _ready() -> void:
	if not body_path.is_empty():
		body = get_node_or_null(body_path) as CharacterBody3D
	if body == null:
		body = get_parent() as CharacterBody3D


func _physics_process(delta: float) -> void:
	if body == null:
		return
	if body.is_on_floor():
		coyote_timer = coyote_time
		air_dash_used = false
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)
	dash_cooldown_timer = maxf(0.0, dash_cooldown_timer - delta)
	drop_through_timer = maxf(0.0, drop_through_timer - delta)


func apply_horizontal(delta: float, input_x: float, speed_mult: float = 1.0) -> void:
	if body == null:
		return
	var target_vx := input_x * run_speed * speed_mult
	var is_grounded := body.is_on_floor()
	var rate: float
	if is_grounded:
		if absf(input_x) > 0.05:
			var is_turning := (body.velocity.x * input_x) < -0.05
			rate = ground_accel * (turn_accel_mult if is_turning else 1.0)
		else:
			rate = ground_decel
	else:
		rate = air_accel if absf(input_x) > 0.05 else air_decel

	body.velocity.x = move_toward(body.velocity.x, target_vx, rate * delta)
	if absf(input_x) > 0.15:
		set_facing(1 if input_x > 0.0 else -1)


func apply_gravity(delta: float, gravity_scale: float = 1.0) -> void:
	if body == null or body.is_on_floor():
		return
	var mult := apex_gravity_mult if absf(body.velocity.y) < 1.8 else (fall_gravity_mult if body.velocity.y < 0.0 else 1.0)
	body.velocity.y = maxf(body.velocity.y - gravity * mult * gravity_scale * delta, -24.0)


func perform_jump() -> void:
	if body == null:
		return
	body.velocity.y = jump_velocity
	coyote_timer = 0.0


func cut_jump() -> void:
	if body and body.velocity.y > 0.0:
		body.velocity.y *= jump_cut_mult


func start_drop_through() -> void:
	drop_through_timer = drop_through_duration
	coyote_timer = 0.0
	if body:
		body.set_collision_mask_value(catwalk_collision_layer, false)
		body.velocity.y = minf(body.velocity.y, -2.2)


func can_dash() -> bool:
	return dash_cooldown_timer <= 0.0 and ((body != null and body.is_on_floor()) or not air_dash_used)


func start_dash_cooldown() -> void:
	dash_cooldown_timer = dash_cooldown
	if body != null and not body.is_on_floor():
		air_dash_used = true


func set_facing(dir: int) -> void:
	if dir != 0:
		facing = 1 if dir > 0 else -1


func commit_motion() -> void:
	if body == null:
		return
	var allow_catwalk := (
		drop_through_timer <= 0.0
		and body.velocity.y <= 0.08
		and body.global_position.y >= catwalk_pass_min_y
	)
	body.set_collision_mask_value(catwalk_collision_layer, allow_catwalk)
	body.velocity.z = 0.0
	body.move_and_slide()
	if absf(body.global_position.z) > 0.0001:
		body.global_position.z = 0.0
