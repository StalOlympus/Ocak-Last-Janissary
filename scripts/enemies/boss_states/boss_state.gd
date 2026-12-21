class_name BossState
extends State
## Base class for modular boss states delegating through BossController components.

var boss: BossController:
	get: return actor as BossController

var health: HealthComponent:
	get: return boss.health

var motion: ArenaMotionComponent:
	get: return boss.motion

var strike: MeleeStrikeComponent:
	get: return boss.strike

var brain: CombatBrainComponent:
	get: return boss.brain

var combo: ComboSequencerComponent:
	get: return boss.combo_seq

var stepped_anim: SteppedAnimationComponent:
	get: return boss.stepped_anim

var weapon_glow: WeaponSignalGlowComponent:
	get: return boss.weapon_glow

var telegraph_vfx: EnemyTelegraphVFXComponent:
	get: return boss.telegraph_vfx

var tokens: AttackTokenComponent:
	get: return boss.tokens


func get_player() -> Node3D:
	return CombatQuery.get_player(boss)


func hp_ratio() -> float:
	return boss.get_hp_ratio()


func is_p2() -> bool:
	return boss.is_phase2()


func transition(target: StringName, msg: Dictionary = {}) -> void:
	state_machine.transition_to(target, msg)
