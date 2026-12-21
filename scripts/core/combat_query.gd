class_name CombatQuery
extends RefCounted

const PLAYER_GROUP: StringName = &"player"
const ENEMY_GROUP: StringName = &"enemies"
const AUDIO_GROUP: StringName = &"combat_audio"


static func get_player(from: Node) -> Node3D:
	if from == null or not from.is_inside_tree():
		return null
	return from.get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D


static func get_player_vfx(from: Node) -> CombatVFXComponent:
	var p := get_player(from)
	return p.get_node_or_null("CombatVFXComponent") as CombatVFXComponent if p else null


static func play_sfx(from: Node, sfx_id: StringName, volume_db: float = -4.0, pitch_jitter: float = 0.05, base_pitch: float = 1.0) -> void:
	if from and from.is_inside_tree():
		from.get_tree().call_group(AUDIO_GROUP, &"play_sfx", sfx_id, volume_db, pitch_jitter, base_pitch)
