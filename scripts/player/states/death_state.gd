extends PlayerState

const COLLAPSE_DURATION: float = 0.22

var _timer: float = 0.0
var _reset_emitted: bool = false


func enter(_msg: Dictionary = {}) -> void:
	_timer = COLLAPSE_DURATION
	_reset_emitted = false
	player.velocity = Vector3(-float(movement.facing) * 2.0, 0.0, 0.0)
	anim.play_segment(&"hit_knockback", 0.05, 0.60, 2.2, true)
	if audio:
		audio.play_sfx(&"player_death")
	player.request_camera_trauma(0.55)


func physics_update(delta: float) -> void:
	_timer -= delta
	movement.apply_horizontal(delta, 0.0, 0.5)
	movement.apply_gravity(delta)
	movement.commit_motion()

	if _timer <= 0.0 and not _reset_emitted:
		_reset_emitted = true
		player.player_died_reset_requested.emit()
