class_name CorpseSlideComponent
extends Node

@export var friction: float = 10.5
@export var min_x: float = -6.3
@export var max_x: float = 6.3
@export var skid_speed_threshold: float = 1.2
@export var skid_interval: float = 0.06
@export var smoke_interval: float = 0.45

var active: bool = false

var _vel_x: float = 0.0
var _skid_timer: float = 0.0
var _smoke_timer: float = 0.0


func launch(vel_x: float) -> void:
	active = true
	_vel_x = vel_x
	_skid_timer = 0.02
	_smoke_timer = 0.35


func stop() -> void:
	active = false
	_vel_x = 0.0
	_skid_timer = 0.0
	_smoke_timer = 0.0


func _physics_process(delta: float) -> void:
	if not active:
		return
	var owner_node := get_parent() as Node3D
	if owner_node == null:
		return
	if absf(_vel_x) > 0.05:
		owner_node.global_position.x = clampf(owner_node.global_position.x + _vel_x * delta, min_x, max_x)
		_vel_x = move_toward(_vel_x, 0.0, friction * delta)
		if absf(_vel_x) > skid_speed_threshold:
			_skid_timer -= delta
			if _skid_timer <= 0.0:
				_skid_timer = skid_interval
				var player_vfx := CombatQuery.get_player_vfx(self)
				if player_vfx:
					player_vfx.spawn_skid_sparks(owner_node.global_position, _vel_x)
	else:
		_smoke_timer -= delta
		if _smoke_timer <= 0.0:
			_smoke_timer = smoke_interval
			var player_vfx := CombatQuery.get_player_vfx(self)
			if player_vfx:
				player_vfx.spawn_corpse_smoke_puff(owner_node.global_position)
