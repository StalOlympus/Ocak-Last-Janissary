class_name PostureDecayComponent
extends Node
## Decays enemy posture after a configurable delay out of combat pressure and refreshes bars.

@export var health_path: NodePath = ^"../HealthComponent"
@export var bars_path: NodePath = ^"../HPBar"
@export var delay: float = 3.8
@export var rate: float = 6.5
@export var phase2_mult: float = 0.5

var paused_func: Callable
var phase2_func: Callable
var regen_timer: float = 0.0
var decay_accum: float = 0.0


func _physics_process(delta: float) -> void:
	var bars := get_node_or_null(bars_path) as EnemyBarsComponent
	if paused_func.is_valid() and bool(paused_func.call()):
		if bars:
			bars.refresh()
		return
	var health := get_node_or_null(health_path) as HealthComponent
	if health != null and health.current_posture > 0:
		if regen_timer > 0.0:
			regen_timer = maxf(0.0, regen_timer - delta)
		else:
			var decay_mult := phase2_mult if (phase2_func.is_valid() and bool(phase2_func.call())) else 1.0
			decay_accum += rate * decay_mult * delta
			if decay_accum >= 1.0:
				var drop := int(decay_accum)
				decay_accum -= float(drop)
				health.current_posture = maxi(0, health.current_posture - drop)
	if bars:
		bars.refresh()


func reset_decay(clear_delay: bool = false) -> void:
	regen_timer = 0.0 if clear_delay else delay
	decay_accum = 0.0
