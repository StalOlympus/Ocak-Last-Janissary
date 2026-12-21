class_name LanternFlickerComponent
extends Node

@export var base_energy: float = 2.6
@export var flicker_amplitude: float = 0.35
@export var flicker_speed: float = 5.4
@export var phase_offset: float = 0.0

var _light: Light3D
var _time: float = 0.0


func _ready() -> void:
	_light = get_parent() as Light3D
	_time = phase_offset
	if _light:
		base_energy = _light.light_energy


func _process(delta: float) -> void:
	if _light == null:
		return
	_time += delta * flicker_speed
	var wave := sin(_time) * 0.65 + sin(_time * 2.37 + 1.1) * 0.35
	_light.light_energy = maxf(0.2, base_energy + wave * flicker_amplitude)
