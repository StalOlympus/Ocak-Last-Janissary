class_name AttackTokenComponent
extends Node
## Manages coordinator registration and attack-token acquisition for an enemy.

@export var coordinator_group: StringName = &"enemy_coordinator"

var has_token: bool = false
var _registered: bool = false


func _ready() -> void:
	call_deferred("_register")


func _exit_tree() -> void:
	set_registered(false)


func set_registered(enabled: bool) -> void:
	if enabled == _registered:
		return
	var owner_node := get_parent()
	if enabled:
		_registered = true
		if owner_node and is_inside_tree():
			get_tree().call_group(coordinator_group, &"register_enemy", owner_node)
	else:
		release()
		_registered = false
		if owner_node and is_inside_tree():
			get_tree().call_group(coordinator_group, &"unregister_enemy", owner_node)


func acquire() -> bool:
	if has_token:
		return true
	if not is_inside_tree():
		return false
	var owner_node := get_parent()
	var coord := get_tree().get_first_node_in_group(coordinator_group)
	if coord == null:
		has_token = true
		return true
	if bool(coord.call("request_attack_token", owner_node)):
		has_token = true
		return true
	return false


func release() -> void:
	if not has_token:
		return
	has_token = false
	var owner_node := get_parent()
	if owner_node and is_inside_tree():
		var coord := get_tree().get_first_node_in_group(coordinator_group)
		if coord:
			coord.call("release_attack_token", owner_node)


func _register() -> void:
	var owner_node := get_parent()
	if owner_node and owner_node.get("combat_active") == false:
		return
	set_registered(true)
