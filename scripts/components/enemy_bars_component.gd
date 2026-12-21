class_name EnemyBarsComponent
extends Node3D

@export var health_path: NodePath = ^"../HealthComponent"
@export var fill_path: NodePath = ^"Fill"
@export var posture_fill_path: NodePath = ^"PostureFill"
@export var half_width: float = 0.45

var is_posture_broken_func: Callable
var _health: HealthComponent
var _fill: MeshInstance3D
var _posture_fill: MeshInstance3D


func _ready() -> void:
	_health = get_node_or_null(health_path) as HealthComponent
	_fill = get_node_or_null(fill_path) as MeshInstance3D
	_posture_fill = get_node_or_null(posture_fill_path) as MeshInstance3D
	if _health:
		_health.health_changed.connect(func(_hp: int, _m: int) -> void: refresh())
		_health.damaged.connect(func(_a: int, _p: int, _d: Vector3) -> void: refresh())
	refresh()


func _process(_delta: float) -> void:
	if not visible:
		return
	if _health and _health.is_dead:
		visible = false
		return
	var cam := get_viewport().get_camera_3d()
	var in_view := cam == null or absf(global_position.x - cam.global_position.x) <= 6.2
	for child in get_children():
		if child is Node3D:
			(child as Node3D).visible = in_view


func refresh() -> void:
	if _health == null:
		return
	if _fill:
		var ratio := clampf(float(_health.current_hp) / maxf(1.0, float(_health.max_hp)), 0.001, 1.0)
		_fill.scale.x = ratio
		_fill.position.x = (ratio - 1.0) * half_width
	if _posture_fill:
		var broken := is_posture_broken_func.is_valid() and bool(is_posture_broken_func.call())
		var pratio := 1.0 if broken else clampf(float(_health.current_posture) / maxf(1.0, float(_health.max_posture)), 0.001, 1.0)
		_posture_fill.scale.x = pratio
		_posture_fill.position.x = (pratio - 1.0) * half_width
