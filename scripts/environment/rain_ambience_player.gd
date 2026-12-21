extends AudioStreamPlayer

const RAIN_PATH: String = "res://assets/audio/sfx/rain_ambience.wav"


func _ready() -> void:
	var res := load(RAIN_PATH)
	if res is AudioStreamWAV:
		var wav := (res as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(round(wav.get_length() * wav.mix_rate))
		stream = wav
	elif res is AudioStream:
		stream = res
	volume_db = -14.0
	if stream:
		play()
