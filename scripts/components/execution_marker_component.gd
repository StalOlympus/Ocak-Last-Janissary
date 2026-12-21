class_name ExecutionMarkerComponent
extends MeshInstance3D

@export var pulse_speed: float = 12.0
@export var pulse_amount: float = 0.18

var _t: float = 0.0
var _base_scale: Vector3 = Vector3.ONE


func _ready() -> void:
	_base_scale = scale
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	scale = _base_scale * (1.0 + sin(_t * pulse_speed) * pulse_amount)
