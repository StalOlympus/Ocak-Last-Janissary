class_name ChapterController
extends CombatRoomController
## Multi-room chapter progression, dynamic camera framing, checkpoints, and victory trigger.

signal banner_requested(title: String, subtitle: String, accent: Color)
signal advance_hint_changed(show: bool)
signal whisper_requested(speaker: String, text: String, accent: Color)
signal chapter_completed(chapter_title: String, elapsed_sec: float)

@export var chapter_title: String = "CHAPTER I  ◆  KAPALIÇARŞI VAULTS"
@export var camera_rig_path: NodePath
@export var zones_root_path: NodePath
@export var shrines_root_path: NodePath
@export var start_spawn_x: float = -4.8
@export var full_min_x: float = -4.2
@export var full_max_x: float = 47.4

var _camera_rig: CameraRigComponent
var _zones: Array[EncounterZone] = []
var _shrines: Array[OcakShrineCheckpoint] = []
var _active_zone: EncounterZone
var _elapsed_sec: float = 0.0
var _chapter_won: bool = false
var _checkpoint_reached: bool = false
var _shown_whispers: Dictionary = {}


func _ready() -> void:
	super._ready()
	if not camera_rig_path.is_empty():
		_camera_rig = get_node_or_null(camera_rig_path) as CameraRigComponent
	var zones_root := get_node_or_null(zones_root_path)
	if zones_root:
		for child in zones_root.get_children():
			if child is EncounterZone:
				var z := child as EncounterZone
				_zones.append(z)
				z.zone_entered.connect(_on_zone_entered)
				z.wave_started.connect(_on_wave_started)
				z.zone_cleared.connect(_on_zone_cleared)
	var shrines_root := get_node_or_null(shrines_root_path)
	if shrines_root:
		for child in shrines_root.get_children():
			if child is OcakShrineCheckpoint:
				var s := child as OcakShrineCheckpoint
				_shrines.append(s)
				s.checkpoint_activated.connect(_on_checkpoint_activated)
	if _player:
		_player.set_checkpoint(Vector3(start_spawn_x, 0.02, 0.0))
	if _camera_rig and not _zones.is_empty():
		_camera_rig.set_horizontal_bounds(_zones[0].cam_min_x, _zones[0].cam_max_x, true)
	_sync_player_arena_bounds()


func _process(delta: float) -> void:
	if not _chapter_won and _player != null:
		_elapsed_sec += delta


func reset_room() -> void:
	for proj in get_tree().get_nodes_in_group(&"projectiles"):
		if is_instance_valid(proj):
			proj.queue_free()
	var coord := get_tree().get_first_node_in_group(&"enemy_coordinator")
	if coord and coord.has_method("reset_all"):
		coord.call("reset_all")
	_active_zone = null
	for z in _zones:
		z.reset_zone(false)
	advance_hint_changed.emit(false)
	if _player:
		_player.reset_for_room_restart()
	_sync_player_arena_bounds()
	_sync_camera_to_next_uncleared(true)


func restart_chapter_from_start() -> void:
	_elapsed_sec = 0.0
	_chapter_won = false
	_checkpoint_reached = false
	_shown_whispers.clear()
	_active_zone = null
	for proj in get_tree().get_nodes_in_group(&"projectiles"):
		if is_instance_valid(proj):
			proj.queue_free()
	var coord := get_tree().get_first_node_in_group(&"enemy_coordinator")
	if coord and coord.has_method("reset_all"):
		coord.call("reset_all")
	for s in _shrines:
		s.reset_shrine()
	for z in _zones:
		z.reset_zone(true)
	if _player:
		_player.set_checkpoint(Vector3(start_spawn_x, 0.02, 0.0))
		_player.reset_for_room_restart()
	if _camera_rig and not _zones.is_empty():
		_camera_rig.set_horizontal_bounds(_zones[0].cam_min_x, _zones[0].cam_max_x, true)
	_sync_player_arena_bounds()
	advance_hint_changed.emit(false)


func _on_zone_entered(zone: EncounterZone) -> void:
	_active_zone = zone
	_sync_player_arena_bounds()
	advance_hint_changed.emit(false)
	if _camera_rig:
		_camera_rig.set_horizontal_bounds(zone.cam_min_x, zone.cam_max_x, false)
	var col := OttomanUIStyle.CRIMSON if zone.is_boss_zone else OttomanUIStyle.BRASS_BRIGHT
	banner_requested.emit(zone.zone_title, zone.zone_subtitle, col)
	_emit_whisper(zone.zone_title)


func _on_wave_started(zone: EncounterZone, _wave_num: int) -> void:
	banner_requested.emit("REINFORCEMENTS", zone.zone_title + "  ◆  WAVE II", OttomanUIStyle.CRIMSON)


func _on_zone_cleared(zone: EncounterZone) -> void:
	if _active_zone == zone:
		_active_zone = null
	if zone.is_boss_zone:
		_chapter_won = true
		advance_hint_changed.emit(false)
		banner_requested.emit("TURNCOAT FALLEN", "KAPALIÇARŞI SANCTUM LIBERATED", OttomanUIStyle.AMBER)
		_emit_whisper(&"boss_fallen")
		var timer := get_tree().create_timer(2.0)
		timer.timeout.connect(func() -> void:
			if _chapter_won:
				chapter_completed.emit(chapter_title, _elapsed_sec)
		)
	else:
		_sync_player_arena_bounds()
		_sync_camera_to_next_uncleared(false)
		banner_requested.emit("PASSAGE UNSEALED", "ADVANCE DEEPER INTO THE VAULTS  ▶", OttomanUIStyle.TURQUOISE_BRIGHT)
		advance_hint_changed.emit(true)


func _on_checkpoint_activated(shrine: OcakShrineCheckpoint) -> void:
	_checkpoint_reached = true
	banner_requested.emit(shrine.shrine_title, shrine.shrine_subtitle, OttomanUIStyle.TURQUOISE_BRIGHT)


func _emit_whisper(key: Variant) -> void:
	if _shown_whispers.has(key):
		return
	var w := Chapter01Story.get_whisper(key)
	if not w.is_empty():
		_shown_whispers[key] = true
		whisper_requested.emit(String(w["speaker"]), String(w["text"]), w["accent"] as Color)


func _sync_player_arena_bounds() -> void:
	if _player == null:
		return
	if _active_zone != null:
		_player.set_arena_bounds(_active_zone.min_x, _active_zone.max_x)
		return
	var left_x := _zones[0].min_x if not _zones.is_empty() else -6.3
	var right_x := _zones[-1].max_x if not _zones.is_empty() else 6.3
	for z in _zones:
		if not z.cleared:
			right_x = z.max_x
			break
	_player.set_arena_bounds(left_x, right_x)


func _sync_camera_to_next_uncleared(instant: bool) -> void:
	if _camera_rig == null:
		return
	var left_bound := full_min_x
	var right_bound := full_max_x
	for z in _zones:
		if not z.cleared:
			right_bound = z.cam_max_x
			break
	if _zones.size() > 0:
		left_bound = _zones[0].cam_min_x
	_camera_rig.set_horizontal_bounds(left_bound, right_bound, instant)
