class_name MusicDirectorComponent
extends Node
## Adaptive crossfading music director, pause ducker, stings, and UI menu SFX.

enum TrackState { NONE, TITLE, COMBAT, BOSS_PHASE2, VICTORY_IDLE }

const BGM_PATHS: Dictionary = {
	TrackState.TITLE: "res://assets/audio/music/bgm_title_ethnic.wav",
	TrackState.COMBAT: "res://assets/audio/music/bgm_combat_duel.wav",
	TrackState.BOSS_PHASE2: "res://assets/audio/music/bgm_boss_phase2.wav",
	TrackState.VICTORY_IDLE: "res://assets/audio/music/bgm_title_ethnic.wav",
}
const BGM_BASE_DB: Dictionary = {
	TrackState.TITLE: -11.0,
	TrackState.COMBAT: -10.0,
	TrackState.BOSS_PHASE2: -9.0,
	TrackState.VICTORY_IDLE: -11.0,
}
const STING_PATHS: Dictionary = {
	&"victory": "res://assets/audio/music/sting_victory.wav",
	&"defeat": "res://assets/audio/music/sting_defeat.wav",
}
const UI_SFX_PATHS: Dictionary = {
	&"hover": "res://assets/audio/sfx/parry_stance.wav",
	&"confirm": "res://assets/audio/sfx/hit_steel.wav",
	&"pause": "res://assets/audio/sfx/parry_stance.wav",
}

const SILENT_DB: float = -60.0

var _track_state: TrackState = TrackState.NONE
var _streams: Dictionary = {}
var _stings: Dictionary = {}
var _ui_sfx: Dictionary = {}
var _deck_a: AudioStreamPlayer
var _deck_b: AudioStreamPlayer
var _active_deck: AudioStreamPlayer
var _fade_deck: AudioStreamPlayer
var _sting_player: AudioStreamPlayer
var _ui_player: AudioStreamPlayer
var _fade_elapsed: float = 0.0
var _fade_duration: float = 1.0
var _fading: bool = false
var _target_db: float = -10.0
var _fade_start_db: float = -10.0
var _duck_target_db: float = 0.0
var _duck_db: float = 0.0
var _stage_root: Node
var _boss: BossController
var _boss_victory_played: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_deck_a = _make_player("DeckA")
	_deck_b = _make_player("DeckB")
	_active_deck = _deck_a
	_fade_deck = _deck_b
	_sting_player = _make_player("StingPlayer")
	_ui_player = _make_player("UISfxPlayer")
	for k in BGM_PATHS.keys():
		var path_str: String = BGM_PATHS[k]
		var loop_s := _load_looping_wav(path_str)
		if loop_s:
			_streams[k] = loop_s
	for k in STING_PATHS.keys():
		var res := load(STING_PATHS[k])
		if res is AudioStream:
			_stings[k] = res
	for k in UI_SFX_PATHS.keys():
		var res := load(UI_SFX_PATHS[k])
		if res is AudioStream:
			_ui_sfx[k] = res


func bind_stage(stage_root: Node) -> void:
	_stage_root = stage_root
	if _stage_root == null:
		return
	var player := _stage_root.find_child("Player", true, false) as PlayerController
	if player and player.health and not player.health.died.is_connected(_on_player_died):
		player.health.died.connect(_on_player_died)
	_find_boss()


func set_track_state(next_state: TrackState, fade_sec: float = 1.0) -> void:
	if next_state == _track_state or next_state == TrackState.NONE:
		return
	_track_state = next_state
	var next_stream: AudioStream = _streams.get(next_state)
	if next_stream == null:
		return
	_target_db = float(BGM_BASE_DB.get(next_state, -10.0))
	if _active_deck.stream == next_stream and _active_deck.playing:
		return
	var old_deck := _active_deck
	_active_deck = _fade_deck
	_fade_deck = old_deck
	_active_deck.stream = next_stream
	_active_deck.volume_db = SILENT_DB if fade_sec > 0.0 else (_target_db + _duck_db)
	_active_deck.play()
	_fade_start_db = _fade_deck.volume_db
	_fade_duration = maxf(0.05, fade_sec)
	_fade_elapsed = 0.0
	_fading = fade_sec > 0.0 and _fade_deck.playing
	if not _fading:
		_fade_deck.stop()


func set_paused_duck(is_paused: bool) -> void:
	_duck_target_db = -6.5 if is_paused else 0.0


func on_arena_restarted() -> void:
	_boss_victory_played = false
	_find_boss()
	set_track_state(TrackState.COMBAT, 0.5)


func play_sting(sting_id: StringName) -> void:
	var clip: AudioStream = _stings.get(sting_id)
	if clip == null or _sting_player == null:
		return
	_sting_player.stream = clip
	_sting_player.volume_db = -7.0
	_sting_player.play()


func play_ui_sfx(sfx_id: StringName) -> void:
	var clip: AudioStream = _ui_sfx.get(sfx_id)
	if clip == null or _ui_player == null:
		return
	_ui_player.stream = clip
	match sfx_id:
		&"hover":
			_ui_player.volume_db = -19.0
			_ui_player.pitch_scale = 1.85
		&"confirm":
			_ui_player.volume_db = -13.0
			_ui_player.pitch_scale = 1.45
		&"pause":
			_ui_player.volume_db = -14.0
			_ui_player.pitch_scale = 0.82
		_:
			_ui_player.volume_db = -14.0
			_ui_player.pitch_scale = 1.0
	_ui_player.play()


func get_current_state() -> TrackState:
	return _track_state


func get_state_name() -> String:
	return TrackState.keys()[_track_state]


func is_ducked() -> bool:
	return _duck_target_db < -0.5


func _process(delta: float) -> void:
	_duck_db = lerpf(_duck_db, _duck_target_db, clampf(delta * 8.0, 0.0, 1.0))
	if _fading:
		_fade_elapsed += delta
		var ratio := clampf(_fade_elapsed / _fade_duration, 0.0, 1.0)
		_active_deck.volume_db = lerpf(SILENT_DB, _target_db + _duck_db, ratio)
		_fade_deck.volume_db = lerpf(_fade_start_db, SILENT_DB, ratio)
		if ratio >= 1.0:
			_fading = false
			_fade_deck.stop()
	elif _active_deck.playing:
		_active_deck.volume_db = _target_db + _duck_db

	if _track_state == TrackState.COMBAT or _track_state == TrackState.BOSS_PHASE2:
		if _boss == null or not is_instance_valid(_boss):
			_find_boss()
		if _boss != null and (_boss.combat_active or _boss.is_dead()):
			if _boss.is_dead() and not _boss_victory_played:
				_boss_victory_played = true
				play_sting(&"victory")
				set_track_state(TrackState.VICTORY_IDLE, 1.4)
			elif _boss.is_phase2() and _track_state == TrackState.COMBAT:
				set_track_state(TrackState.BOSS_PHASE2, 1.0)


func _on_player_died() -> void:
	play_sting(&"defeat")


func _find_boss() -> void:
	if _stage_root == null:
		return
	for node in get_tree().get_nodes_in_group(CombatQuery.ENEMY_GROUP):
		if node is BossController and (node as BossController).is_boss_encounter:
			_boss = node as BossController
			return


func _make_player(node_name: String) -> AudioStreamPlayer:
	var ap := AudioStreamPlayer.new()
	ap.name = node_name
	add_child(ap)
	return ap


func _load_looping_wav(path: String) -> AudioStream:
	var res := load(path)
	if res is AudioStreamWAV:
		var wav := (res as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = maxi(1, int(floor(wav.get_length() * float(wav.mix_rate))))
		return wav
	if res is AudioStream:
		return res as AudioStream
	return null
