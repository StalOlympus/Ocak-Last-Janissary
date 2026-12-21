class_name BossController
extends Node3D
## Reusable component-driven boss controller delegating combat, motion, combos, and state transitions.

@export var is_boss_encounter: bool = true
@export var light_hit_flinch: bool = false
@export var boss_display_name: String = "TURNCOAT JANISSARY"
@export var boss_subtitle: String = "HAİN BÖLÜKBAŞI"
@export var move_speed: float = 2.8
@export var attack_range: float = 1.85
@export var aggro_range: float = 10.5
@export var stagger_time: float = 1.05
@export var parry_knockback_speed: float = 3.8
@export var broken_time: float = 3.0
@export var parry_posture_damage: int = 24
@export var parry_chain_poise: bool = false
@export var parry_chain_bonus_posture: int = 12
@export var execute_hp_threshold_ratio: float = 0.34
@export var critical_deathblow_ratio: float = 0.32
@export var executed_slide_speed: float = 10.5
@export var normal_death_slide_speed: float = 3.5

@export_group("Animation Clips")
@export var clip_idle: StringName = &"01_idle_base_sword"
@export var clip_taunt_flourish: StringName = &"03_taunt_flourish"
@export var clip_walk: StringName = &"04_walk_stalk"
@export var clip_run: StringName = &"05_run_chase"
@export var clip_dodge_back: StringName = &"06_dodge_back"
@export var clip_dodge_fwd: StringName = &"07_dodge_forward"
@export var clip_leap_slam: StringName = &"15_crimson_leap_slam"
@export var clip_block: StringName = &"17_block_loop"
@export var clip_parry_deflect: StringName = &"18_parry_deflect"
@export var clip_parried_break: StringName = &"19_parried_break"
@export var clip_hit_stagger: StringName = &"20_hit_stagger"
@export var clip_posture_stun: StringName = &"21_posture_stun_loop"
@export var clip_death: StringName = &"22_death"

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var model_pivot: Node3D = $ModelPivot
@onready var stepped_anim: SteppedAnimationComponent = $SteppedAnimationComponent
@onready var brain: CombatBrainComponent = get_node_or_null("CombatBrainComponent") as CombatBrainComponent
@onready var exec_ring: ExecutionMarkerComponent = $ExecRing
@onready var hp_bars: EnemyBarsComponent = $HPBar
@onready var corpse_slide: CorpseSlideComponent = $CorpseSlideComponent
@onready var motion: ArenaMotionComponent = $ArenaMotionComponent
@onready var strike: MeleeStrikeComponent = $MeleeStrikeComponent
@onready var tokens: AttackTokenComponent = $AttackTokenComponent
@onready var weapon_glow: WeaponSignalGlowComponent = $WeaponSignalGlowComponent
@onready var telegraph_vfx: EnemyTelegraphVFXComponent = $EnemyTelegraphVFXComponent
@onready var posture_decay: PostureDecayComponent = $PostureDecayComponent
@onready var hit_react: HitReactComponent = $HitReactComponent
@onready var combo_seq: ComboSequencerComponent = $ComboSequencerComponent
@onready var state_machine: StateMachine = $StateMachine

var combat_active: bool = true
var rng := RandomNumberGenerator.new()
var _spawn_pos: Vector3 = Vector3.ZERO
var _exec_push_dir: int = 1
var _was_executed: bool = false
var _parry_chain_hits: int = 0
var _phase2_triggered: bool = false


func _ready() -> void:
	add_to_group(CombatQuery.ENEMY_GROUP)
	rng.randomize()
	_spawn_pos = global_position
	if exec_ring: exec_ring.visible = false
	if hp_bars: hp_bars.is_posture_broken_func = is_posture_broken
	if posture_decay:
		posture_decay.paused_func = func() -> bool: return is_dead() or is_posture_broken()
		posture_decay.phase2_func = is_phase2
	if hit_react:
		hit_react.active_func = func() -> bool: return not is_dead()
		hit_react.suppress_offset_func = is_posture_broken
	if health:
		health.damaged.connect(_on_damaged)
		health.posture_broken.connect(trigger_posture_broken)
		health.died.connect(_on_died)
	motion.set_facing(-1)
	call_deferred("play_locomotion", clip_idle, true, 1.0, 0.0)

func _physics_process(delta: float) -> void:
	var player := CombatQuery.get_player(self)
	if brain and player and not is_dead():
		var player_vel_x := (player as CharacterBody3D).velocity.x if player is CharacterBody3D else 0.0
		brain.tick(delta, global_position, player.global_position, player_vel_x)

func get_hp_ratio() -> float:
	return 1.0 if health == null else clampf(float(health.current_hp) / maxf(1.0, float(health.max_hp)), 0.0, 1.0)

func is_phase2() -> bool: return brain.is_phase2(get_hp_ratio()) if brain else false
func is_dead() -> bool: return state_machine != null and state_machine.current_state_name == &"Dead"
func is_posture_broken() -> bool: return state_machine != null and state_machine.current_state_name == &"PostureBroken"

func is_current_attack_parryable() -> bool:
	if state_machine == null or state_machine.current_state == null:
		return false
	var sname := state_machine.current_state_name
	if sname == &"Telegraph" or sname == &"Strike":
		return not bool(state_machine.current_state.get("is_crimson"))
	return false

func is_executable() -> bool:
	return is_posture_broken() and health != null and not health.is_dead

func play_locomotion(clip_name: StringName, loop: bool, speed: float, blend_time: float) -> void:
	if stepped_anim: stepped_anim.play(clip_name, loop, speed, false, blend_time)

func dispatch_brain_action(action: StringName) -> void:
	_parry_chain_hits = 0
	combo_seq.clear()
	match action:
		&"leap_slam": state_machine.transition_to(&"Leap")
		&"dash_pursuit": state_machine.transition_to(&"Dash")
		&"backstep_reset": state_machine.transition_to(&"Backstep")
		&"close_punish", &"crimson_lunge":
			combo_seq.enqueue_category(action, is_phase2(), false)
			start_next_combo()
		_:
			combo_seq.enqueue_category(&"combo", is_phase2(), not is_boss_encounter)
			start_next_combo()

func start_next_combo(min_telegraph: float = 0.0) -> void:
	if combo_seq.pop_next(is_phase2(), min_telegraph).is_empty():
		tokens.release()
		state_machine.transition_to(&"Idle", {"recovery": 0.24})
		return
	state_machine.transition_to(&"Telegraph")

func try_execute_pending_reaction() -> bool:
	if brain == null or is_dead() or is_posture_broken(): return false
	var reaction := brain.consume_pending_reaction()
	if reaction == &"" or reaction == &"none": return false
	match reaction:
		&"guard":
			tokens.release(); brain.consume_guard_cd()
			state_machine.transition_to(&"Guard")
			return true
		&"counter_shove":
			if not tokens.acquire(): return false
			brain.consume_guard_cd(); combo_seq.clear()
			combo_seq.enqueue_category(&"counter_shove", is_phase2(), false)
			start_next_combo()
			return true
		&"backstep":
			tokens.release(); state_machine.transition_to(&"Backstep")
			return true
	return false

func try_trigger_phase2() -> bool:
	if _phase2_triggered or not is_boss_encounter or not is_phase2() or is_dead() or is_posture_broken(): return false
	if state_machine == null or not state_machine.has_node("Phase2Transition"): return false
	_phase2_triggered = true
	if brain: brain.consume_pending_reaction()
	_cancel_active_offense()
	state_machine.transition_to(&"Phase2Transition")
	return true

func try_block_incoming_hit(_damage: int, posture_damage: int, hit_pos: Vector3, from_dir: Vector3) -> bool:
	if state_machine and state_machine.current_state_name == &"Guard":
		return bool(state_machine.current_state.call("on_blocked", posture_damage, hit_pos, from_dir))
	return false

func on_parried_by(player: Node3D = null, p_facing: int = 1) -> void:
	if is_dead(): return
	var can_chain := parry_chain_poise and not combo_seq.is_empty()
	var post_dmg := parry_posture_damage + (parry_chain_bonus_posture if (not can_chain and _parry_chain_hits > 0) else 0)
	if brain: brain.consume_pending_reaction()
	if health:
		posture_decay.reset_decay()
		health.current_posture += post_dmg
		if health.current_posture >= health.max_posture:
			health.current_posture = 0; _parry_chain_hits = 0
			_cancel_active_offense(); trigger_posture_broken()
			return
	var push_dir := (1 if global_position.x >= player.global_position.x else -1) if player != null else (1 if p_facing >= 0 else -1)
	if can_chain:
		_parry_chain_hits += 1
		strike.disable(); telegraph_vfx.clear_telegraph(); weapon_glow.set_signal(false, false, is_phase2())
		motion.move_x(float(push_dir) * 0.20)
		start_next_combo(0.36)
		return
	_parry_chain_hits = 0; _cancel_active_offense()
	state_machine.transition_to(&"Stagger", {"duration": stagger_time * (0.88 if is_phase2() else 1.0), "vel_x": float(push_dir) * parry_knockback_speed, "clip": clip_parried_break, "speed": 0.85, "blend": 0.06})

func on_parried() -> void: on_parried_by(null, 1)

func on_execution_pierced(p_facing: int) -> void:
	if health == null or health.is_dead: return
	if state_machine and state_machine.current_state_name == &"PostureBroken": state_machine.current_state.call("extend", 2.0)
	_cancel_active_offense()
	if exec_ring: exec_ring.visible = false
	weapon_glow.set_signal(true, true, is_phase2())
	if model_pivot: model_pivot.position.x = float(p_facing) * 0.12

func on_execution_tremble(phase_t: float) -> void:
	if not is_dead() and model_pivot: model_pivot.position.x = sin(phase_t * 95.0) * 0.045

func on_executed(mode: StringName, p_facing: int) -> void:
	if health == null or health.is_dead: return
	var lethal_threshold := int(float(health.max_hp) * execute_hp_threshold_ratio)
	if health.current_hp <= lethal_threshold:
		_was_executed = true; _exec_push_dir = 1 if p_facing >= 0 else -1
		health.apply_damage(999, 0, Vector3(float(p_facing), 0.0, 0.0))
	else:
		_was_executed = false
		var crit_dmg := maxi(1, mini(health.current_hp - 1, int(float(health.max_hp) * (0.12 if mode == &"musket" else critical_deathblow_ratio))))
		health.current_posture = 0; posture_decay.reset_decay()
		if exec_ring: exec_ring.visible = false
		health.apply_damage(crit_dmg, 0, Vector3(float(p_facing), 0.0, 0.0))
		motion.move_x(float(p_facing) * 0.75); weapon_glow.set_signal(false, false, is_phase2())
		state_machine.transition_to(&"Stagger", {"duration": 0.75, "vel_x": 0.0, "clip": clip_hit_stagger, "speed": 1.0, "blend": 0.06})

func reset_enemy() -> void:
	if corpse_slide: corpse_slide.stop()
	_was_executed = false; _parry_chain_hits = 0; _phase2_triggered = false
	hit_react.cancel(); motion.reset_to(_spawn_pos, -1); combo_seq.reset()
	strike.hit_player_this_swing = false; posture_decay.reset_decay(); _cancel_active_offense()
	if brain: brain.reset()
	if exec_ring: exec_ring.visible = false
	if health: health.reset()
	if hurtbox: hurtbox.set_deferred("monitorable", true)
	if model_pivot: model_pivot.visible = true; model_pivot.position = Vector3.ZERO
	if hp_bars: hp_bars.visible = combat_active
	if tokens: tokens.set_registered(combat_active)
	state_machine.transition_to(&"Idle", {"recovery": 0.55})
	play_locomotion(clip_idle, true, 1.0, 0.05)

func set_arena_bounds(p_min_x: float, p_max_x: float) -> void:
	if motion: motion.min_x = p_min_x; motion.max_x = p_max_x
	if corpse_slide: corpse_slide.min_x = p_min_x; corpse_slide.max_x = p_max_x

func set_combat_active(active: bool) -> void:
	combat_active = active
	set_physics_process(active)
	if state_machine: state_machine.set_physics_process(active)
	if tokens: tokens.set_registered(active and not is_dead())
	if hp_bars: hp_bars.visible = active and not is_dead()
	if not active and not is_dead():
		_cancel_active_offense()
		state_machine.transition_to(&"Idle", {"recovery": 0.55})
		play_locomotion(clip_idle, true, 1.0, 0.05)

func trigger_posture_broken() -> void:
	if is_dead(): return
	if brain: brain.consume_pending_reaction()
	_cancel_active_offense()
	state_machine.transition_to(&"PostureBroken", {"duration": broken_time})

func _cancel_active_offense() -> void:
	combo_seq.clear(); tokens.release(); strike.disable()
	telegraph_vfx.clear_telegraph(); weapon_glow.set_signal(false, false, is_phase2())

func _on_damaged(_amount: int, posture_dmg: int, from_dir: Vector3) -> void:
	if is_dead(): return
	if posture_dmg > 0: posture_decay.reset_decay()
	if absf(from_dir.x) > 0.01: _exec_push_dir = 1 if from_dir.x >= 0.0 else -1
	hit_react.react(from_dir.x)
	if hp_bars: hp_bars.refresh()
	if state_machine.current_state_name == &"Stagger" and posture_dmg >= 35:
		var kb := signf(from_dir.x) * 2.4 if absf(from_dir.x) > 0.01 else NAN
		state_machine.current_state.call("extend", 0.22, kb)
	elif light_hit_flinch and not is_dead() and not is_posture_broken() and state_machine.current_state_name in [&"Idle", &"Dash", &"Backstep"] and (hit_react == null or hit_react.try_consume_flinch()):
		state_machine.transition_to(&"Stagger", {"duration": 0.22, "vel_x": signf(from_dir.x) * 2.8, "clip": clip_hit_stagger, "speed": 1.25, "blend": 0.04})
		return
	if not is_dead() and not is_posture_broken() and state_machine.current_state_name in [&"Idle", &"Guard"] and try_trigger_phase2():
		return
	if not is_dead() and not is_posture_broken() and state_machine.current_state_name != &"Stagger" and brain:
		brain.on_damaged(get_hp_ratio())
		if state_machine.current_state_name == &"Idle": try_execute_pending_reaction()

func _on_died() -> void:
	if brain: brain.consume_pending_reaction()
	_cancel_active_offense()
	state_machine.transition_to(&"Dead", {"push_dir": _exec_push_dir, "was_executed": _was_executed})
