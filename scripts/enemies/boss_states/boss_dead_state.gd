class_name BossDeadState
extends BossState
## Boss defeat state: disables hurtbox/bars, launches CorpseSlideComponent, plays death clip.


func enter(msg: Dictionary = {}) -> void:
	var push_dir := int(msg.get("push_dir", 1))
	var was_executed := bool(msg.get("was_executed", false))
	if boss.hurtbox:
		boss.hurtbox.set_deferred("monitorable", false)
	if boss.exec_ring:
		boss.exec_ring.visible = false
	if boss.hp_bars:
		boss.hp_bars.visible = false
	if boss.tokens:
		boss.tokens.set_registered(false)
	if boss.corpse_slide:
		boss.corpse_slide.launch(float(push_dir) * (boss.executed_slide_speed if was_executed else boss.normal_death_slide_speed))
	if boss.model_pivot:
		boss.model_pivot.position = Vector3.ZERO
	if stepped_anim:
		stepped_anim.play(boss.clip_death, false, 1.0, true, 0.08)
