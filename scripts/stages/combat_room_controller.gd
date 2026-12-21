class_name CombatRoomController
extends Node

@export var player_path: NodePath

var _player: PlayerController


func _ready() -> void:
	_player = get_node_or_null(player_path) as PlayerController
	if _player and not _player.player_died_reset_requested.is_connected(_on_player_reset_requested):
		_player.player_died_reset_requested.connect(_on_player_reset_requested)


func _on_player_reset_requested() -> void:
	reset_room()


func reset_room() -> void:
	for proj in get_tree().get_nodes_in_group(&"projectiles"):
		if is_instance_valid(proj):
			proj.queue_free()

	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if is_instance_valid(enemy) and enemy.has_method("reset_enemy"):
			enemy.call("reset_enemy")

	if _player:
		_player.reset_for_room_restart()
