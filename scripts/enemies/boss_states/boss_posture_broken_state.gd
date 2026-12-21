class_name BossPostureBrokenState
extends BossState
## Execution-vulnerable posture break state with glowing ExecRing.

var _timer: float = 3.0


func enter(msg: Dictionary = {}) -> void:
	_timer = float(msg.get("duration", boss.broken_time))
	if boss.exec_ring:
		boss.exec_ring.visible = true
	if boss.hp_bars:
		boss.hp_bars.refresh()
	if stepped_anim:
		stepped_anim.play(boss.clip_posture_stun, true, 1.0, true, 0.12)
	var player := get_player()
	if player:
		var ts := player.get_node_or_null("TimeScaleComponent") as TimeScaleComponent
		if ts:
			ts.trigger_impact_cut(0.065, Color("FFB224"))
			ts.trigger_shockwave(boss.global_position + Vector3(0.0, 1.0, 0.0), 0.036, 0.32, Color("FFB224"))
	CombatQuery.play_sfx(boss, &"posture_break", -2.0, 0.03)


func exit() -> void:
	if boss.exec_ring:
		boss.exec_ring.visible = false
	if boss.hp_bars:
		boss.hp_bars.refresh()


func extend(min_duration: float) -> void:
	_timer = maxf(_timer, min_duration)


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		transition(&"Idle", {"recovery": 0.45})
