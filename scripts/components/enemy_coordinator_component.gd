class_name EnemyCoordinatorComponent
extends Node
## Coordinates attack tokens across active enemies so groups pressure fairly
## while single bosses/duelists bypass throttling.

@export var max_simultaneous_attackers: int = 2
@export var min_global_attack_interval: float = 0.25

var _registered: Array[Node] = []
var _attackers: Array[Node] = []
var _attack_interval_timer: float = 0.0


func _ready() -> void:
	add_to_group(&"enemy_coordinator")


func _physics_process(delta: float) -> void:
	if _attack_interval_timer > 0.0:
		_attack_interval_timer = maxf(0.0, _attack_interval_timer - delta)


func register_enemy(enemy: Node) -> void:
	_prune_invalid()
	if enemy == null or not is_instance_valid(enemy):
		return
	if not _registered.has(enemy):
		_registered.append(enemy)


func unregister_enemy(enemy: Node) -> void:
	_registered.erase(enemy)
	_attackers.erase(enemy)
	_prune_invalid()


func request_attack_token(enemy: Node) -> bool:
	_prune_invalid()
	if enemy == null or not is_instance_valid(enemy):
		return false
	if not _registered.has(enemy):
		_registered.append(enemy)

	# Single-enemy duelists (e.g. isolated bosses) never wait on group slots.
	if _registered.size() <= 1:
		if not _attackers.has(enemy):
			_attackers.append(enemy)
		return true

	if _attackers.has(enemy):
		return true

	if _attackers.size() >= max_simultaneous_attackers:
		return false
	if _attack_interval_timer > 0.0:
		return false

	_attackers.append(enemy)
	_attack_interval_timer = min_global_attack_interval
	return true


func release_attack_token(enemy: Node) -> void:
	_attackers.erase(enemy)
	_prune_invalid()


func reset_all() -> void:
	_attackers.clear()
	_attack_interval_timer = 0.0
	_prune_invalid()


func _prune_invalid() -> void:
	for i in range(_registered.size() - 1, -1, -1):
		if not is_instance_valid(_registered[i]):
			_registered.remove_at(i)
	for i in range(_attackers.size() - 1, -1, -1):
		if not is_instance_valid(_attackers[i]):
			_attackers.remove_at(i)
