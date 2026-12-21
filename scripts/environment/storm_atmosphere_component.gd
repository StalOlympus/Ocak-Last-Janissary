class_name StormAtmosphereComponent
extends Node
## Drives directional moonlight lightning flashes and delayed thunder audio.

const FAR_PATHS: Array[String] = [
	"res://assets/audio/sfx/thunder/thunder_far_01.wav",
	"res://assets/audio/sfx/thunder/thunder_far_02.wav",
]
const MED_PATHS: Array[String] = [
	"res://assets/audio/sfx/thunder/thunder_med_01.wav",
	"res://assets/audio/sfx/thunder/thunder_med_02.wav",
]
const NEAR_PATHS: Array[String] = [
	"res://assets/audio/sfx/thunder/thunder_near_01.wav",
]

@export var moon_light_path: NodePath
@export var world_env_path: NodePath
@export var min_interval_sec: float = 9.0
@export var max_interval_sec: float = 19.0
@export var thunder_volume_db: float = -10.0

var _moon_light: DirectionalLight3D
var _world_env: WorldEnvironment
var _base_moon_energy: float = 0.48
var _base_sky_energy: float = 0.45
var _far_clips: Array[AudioStream] = []
var _med_clips: Array[AudioStream] = []
var _near_clips: Array[AudioStream] = []
var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0
var _rng := RandomNumberGenerator.new()

var _next_strike_timer: float = 7.0
var _flash_time: float = -1.0
var _flash_peak: float = 0.0
var _thunder_countdown: float = -1.0
var _pending_thunder_stream: AudioStream
var _pending_thunder_vol: float = -10.0


func _ready() -> void:
	_rng.randomize()
	_moon_light = get_node_or_null(moon_light_path) as DirectionalLight3D
	_world_env = get_node_or_null(world_env_path) as WorldEnvironment
	if _moon_light:
		_base_moon_energy = _moon_light.light_energy
	if _world_env and _world_env.environment:
		_base_sky_energy = _world_env.environment.background_energy_multiplier
	_load_clips(FAR_PATHS, _far_clips)
	_load_clips(MED_PATHS, _med_clips)
	_load_clips(NEAR_PATHS, _near_clips)
	for i in range(2):
		var ap := AudioStreamPlayer.new()
		ap.name = "ThunderPlayer_%d" % i
		add_child(ap)
		_players.append(ap)
	_next_strike_timer = _rng.randf_range(min_interval_sec * 0.6, max_interval_sec * 0.85)


func _process(delta: float) -> void:
	_next_strike_timer -= delta
	if _next_strike_timer <= 0.0:
		var roll := _rng.randf()
		var tier: StringName = &"far" if roll < 0.50 else (&"med" if roll < 0.82 else &"near")
		trigger_lightning_now(tier)
		_next_strike_timer = _rng.randf_range(min_interval_sec, max_interval_sec)

	if _thunder_countdown >= 0.0:
		_thunder_countdown -= delta
		if _thunder_countdown <= 0.0:
			_thunder_countdown = -1.0
			_play_thunder(_pending_thunder_stream, _pending_thunder_vol)
			_pending_thunder_stream = null

	if _flash_time >= 0.0:
		_flash_time += delta
		var pulse := _eval_flash_envelope(_flash_time)
		_apply_flash(pulse * _flash_peak)
		if _flash_time >= 0.32:
			_flash_time = -1.0
			_apply_flash(0.0)


func trigger_lightning_now(tier: StringName = &"near") -> void:
	_flash_time = 0.0
	match tier:
		&"far":
			_flash_peak = 0.35
			_queue_thunder(_far_clips, 0.90, thunder_volume_db - 4.0)
		&"med":
			_flash_peak = 0.65
			_queue_thunder(_med_clips, 0.42, thunder_volume_db - 1.5)
		_:
			_flash_peak = 1.05
			_queue_thunder(_near_clips, 0.12, thunder_volume_db + 1.5)


func _load_clips(paths: Array[String], target: Array[AudioStream]) -> void:
	for p in paths:
		var res := load(p)
		if res is AudioStream:
			target.append(res as AudioStream)


func _queue_thunder(clips: Array[AudioStream], delay_sec: float, vol_db: float) -> void:
	if clips.is_empty():
		return
	_pending_thunder_stream = clips[_rng.randi_range(0, clips.size() - 1)]
	_pending_thunder_vol = vol_db
	_thunder_countdown = delay_sec


func _play_thunder(clip: AudioStream, vol_db: float) -> void:
	if clip == null or _players.is_empty():
		return
	var ap := _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _players.size()
	ap.stream = clip
	ap.volume_db = vol_db
	ap.pitch_scale = _rng.randf_range(0.92, 1.06)
	ap.play()


func _eval_flash_envelope(t: float) -> float:
	if t < 0.04:
		return t / 0.04
	if t < 0.10:
		return lerpf(1.0, 0.18, (t - 0.04) / 0.06)
	if t < 0.14:
		return lerpf(0.18, 0.72, (t - 0.10) / 0.04)
	return maxf(0.0, 0.72 * (1.0 - (t - 0.14) / 0.18))


func _apply_flash(amount: float) -> void:
	if _moon_light:
		_moon_light.light_energy = _base_moon_energy + amount * 1.15
	if _world_env and _world_env.environment:
		_world_env.environment.background_energy_multiplier = _base_sky_energy + amount * 0.55
