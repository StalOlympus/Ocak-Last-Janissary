class_name CombatAudioComponent
extends Node

const SFX_PATHS: Dictionary = {
	&"slash_light": "res://assets/audio/sfx/slash_light.wav",
	&"slash_heavy": "res://assets/audio/sfx/slash_heavy.wav",
	&"hit_steel": "res://assets/audio/sfx/hit_steel.wav",
	&"hit_heavy": "res://assets/audio/sfx/hit_heavy.wav",
	&"parry_stance": "res://assets/audio/sfx/parry_stance.wav",
	&"parry_success": "res://assets/audio/sfx/parry_success.wav",
	&"parry_whiff": "res://assets/audio/sfx/parry_whiff.wav",
	&"dash_burst": "res://assets/audio/sfx/dash_burst.wav",
	&"dash_skid": "res://assets/audio/sfx/dash_skid.wav",
	&"musket_charge": "res://assets/audio/sfx/musket_charge.wav",
	&"musket_fire": "res://assets/audio/sfx/musket_fire.wav",
	&"telegraph_amber": "res://assets/audio/sfx/telegraph_amber.wav",
	&"telegraph_crimson": "res://assets/audio/sfx/telegraph_crimson.wav",
	&"projectile_fire": "res://assets/audio/sfx/projectile_fire.wav",
	&"projectile_deflect": "res://assets/audio/sfx/projectile_deflect.wav",
	&"posture_break": "res://assets/audio/sfx/posture_break.wav",
	&"execution_kill": "res://assets/audio/sfx/execution_kill.wav",
	&"player_hurt": "res://assets/audio/sfx/player_hurt.wav",
	&"player_death": "res://assets/audio/sfx/player_death.wav",
	&"footstep_jump": "res://assets/audio/sfx/footstep_jump.wav",
	&"footstep_land": "res://assets/audio/sfx/footstep_land.wav",
	&"scifi_musket_blast": "res://assets/audio/sfx/scifi_musket_blast.wav",
	&"scifi_plasma_bolt": "res://assets/audio/sfx/scifi_plasma_bolt.wav",
	&"scifi_energy_impact": "res://assets/audio/sfx/scifi_energy_impact.wav",
	&"scifi_overdrive_burst": "res://assets/audio/sfx/scifi_overdrive_burst.wav",
}

const POOL_SIZE: int = 10

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next_idx: int = 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group(&"combat_audio")
	_rng.randomize()
	for key in SFX_PATHS.keys():
		var path: String = SFX_PATHS[key]
		var res := load(path)
		if res is AudioStream:
			_streams[key] = res

	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SFX_%d" % i
		add_child(p)
		_pool.append(p)


func play_sfx(key: StringName, volume_db: float = -4.0, pitch_jitter: float = 0.05, base_pitch: float = 1.0) -> void:
	if not _streams.has(key) or _pool.is_empty():
		return
	var stream: AudioStream = _streams[key]
	var player := _choose_player()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = base_pitch + (_rng.randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 0.0)
	player.play()
	if key == &"musket_fire" and _streams.has(&"scifi_musket_blast"):
		play_sfx(&"scifi_musket_blast", volume_db - 4.0, 0.03, 1.0)
	elif key == &"projectile_fire" and _streams.has(&"scifi_plasma_bolt"):
		play_sfx(&"scifi_plasma_bolt", volume_db - 3.0, 0.04, 1.0)
	elif key == &"parry_success" and _streams.has(&"scifi_energy_impact"):
		play_sfx(&"scifi_energy_impact", volume_db - 8.5, 0.04, 1.32)


func _choose_player() -> AudioStreamPlayer:
	for i in range(_pool.size()):
		var idx := (_next_idx + i) % _pool.size()
		if not _pool[idx].playing:
			_next_idx = (idx + 1) % _pool.size()
			return _pool[idx]
	var fallback := _pool[_next_idx]
	_next_idx = (_next_idx + 1) % _pool.size()
	return fallback
