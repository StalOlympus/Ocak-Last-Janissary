class_name PlayerController
extends CharacterBody3D

signal camera_trauma_requested(amount: float)
@warning_ignore("unused_signal")
signal player_died_reset_requested
signal flask_changed(charges: int, max_charges: int)

const COMBO_MEMORY_WINDOW: float = 0.28

@export var parry_whiff_cooldown: float = 0.38
@export var guard_breaker_unlocked: bool = true
@export var max_flask_charges: int = 2
var flask_charges: int = 2

@onready var model_pivot: Node3D = $ModelPivot
@onready var input: InputComponent = $InputComponent
@onready var movement: MovementComponent = $MovementComponent
@onready var anim: SteppedAnimationComponent = $SteppedAnimationComponent
@onready var weapons: WeaponLoadoutComponent = $WeaponLoadoutComponent
@onready var vfx: CombatVFXComponent = $CombatVFXComponent
@onready var musket_cap: MusketCapacitorComponent = $MusketCapacitorComponent
@onready var audio: CombatAudioComponent = $CombatAudioComponent
@onready var time_scale: TimeScaleComponent = $TimeScaleComponent
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $PlayerHurtbox
@onready var melee_hitbox: HitboxComponent = $MeleeHitbox
@onready var parry_sensor: Area3D = $ParrySensor
@onready var state_machine: StateMachine = $StateMachine

var last_combo_step: int = 0
var combo_memory_timer: float = 0.0
var parry_cooldown_timer: float = 0.0
var invuln_timer: float = 0.0
var is_parry_active: bool = false
var is_partial_block_active: bool = false
var is_parry_vulnerable: bool = false
var is_dash_invulnerable: bool = false
var is_dash_recovering: bool = false
var arena_min_x: float = -6.3
var arena_max_x: float = 6.3

var _last_facing: int = 1
var _spawn_position: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group(CombatQuery.PLAYER_GROUP)
	_spawn_position = global_position
	if musket_cap:
		musket_cap.snapshot_room_charge()
	if movement:
		_last_facing = movement.facing
		if model_pivot:
			model_pivot.rotation.y = (PI * 0.5) if _last_facing >= 0 else (-PI * 0.5)
			model_pivot.reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if combo_memory_timer > 0.0:
		combo_memory_timer = maxf(0.0, combo_memory_timer - delta)
		if combo_memory_timer <= 0.0:
			last_combo_step = 0

	if parry_cooldown_timer > 0.0:
		parry_cooldown_timer = maxf(0.0, parry_cooldown_timer - delta)

	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)

	if model_pivot and movement and movement.facing != _last_facing:
		_last_facing = movement.facing
		model_pivot.rotation.y = (PI * 0.5) if _last_facing >= 0 else (-PI * 0.5)
		model_pivot.reset_physics_interpolation()


func apply_enemy_hit(_damage: int, unparryable: bool, from_dir: Vector3) -> bool:
	if health == null or health.is_dead:
		return false
	if is_dash_invulnerable or invuln_timer > 0.0:
		return false
	if is_parry_active and not unparryable:
		return false
	if is_partial_block_active and not unparryable:
		if musket_cap:
			musket_cap.lose_charge(0.15)
		var push_dir := signf(from_dir.x) if absf(from_dir.x) > 0.05 else -float(movement.facing)
		velocity.x = push_dir * 3.8
		if vfx:
			vfx.spawn_hit_sparks(global_position + Vector3(float(movement.facing) * 0.45, 1.05, 0.0), -int(signf(push_dir)), false)
		if audio:
			audio.play_sfx(&"parry_success", -6.5, 0.04, 0.82)
		request_camera_trauma(0.12)
		invuln_timer = 0.22
		return true

	var hit_dmg := 2 if unparryable else 1
	health.apply_damage(hit_dmg, 0, from_dir)
	if musket_cap:
		musket_cap.lose_charge(0.25)
	if vfx:
		var dir_x := 1 if from_dir.x >= 0.0 else -1
		vfx.spawn_hit_sparks(global_position + Vector3(0.0, 1.0, 0.0), dir_x, true)
	request_camera_trauma(0.36)

	if health.is_dead:
		state_machine.transition_to(&"Death")
	else:
		state_machine.transition_to(&"Hurt", {"from_dir": from_dir})
	return true


func heal_hit_pip(amount: int = 1) -> bool:
	if health == null or health.is_dead or health.current_hp >= health.max_hp:
		return false
	health.current_hp = mini(health.max_hp, health.current_hp + amount)
	health.health_changed.emit(health.current_hp, health.max_hp)
	return true


func can_use_flask() -> bool:
	return flask_charges > 0 and health != null and not health.is_dead and health.current_hp < health.max_hp


func consume_flask_charge() -> bool:
	if flask_charges <= 0:
		return false
	flask_charges -= 1
	flask_changed.emit(flask_charges, max_flask_charges)
	return true


func refill_flasks() -> void:
	flask_charges = max_flask_charges
	flask_changed.emit(flask_charges, max_flask_charges)


func set_checkpoint(pos: Vector3) -> void:
	_spawn_position = pos
	if musket_cap:
		musket_cap.snapshot_room_charge()


func set_arena_bounds(p_min_x: float, p_max_x: float) -> void:
	arena_min_x = p_min_x
	arena_max_x = p_max_x


func get_hp_display() -> String:
	if health == null:
		return "♥♥♥♥♥♥"
	var cur := maxi(0, health.current_hp)
	var lost := maxi(0, health.max_hp - cur)
	return "♥".repeat(cur) + "♡".repeat(lost)


func find_executable_enemy(max_dist: float = 2.6) -> Node3D:
	var best: Node3D = null
	var best_dx := max_dist
	for n in get_tree().get_nodes_in_group(&"enemies"):
		if not (n is Node3D):
			continue
		var enemy := n as Node3D
		if not enemy.has_method("is_executable") or not bool(enemy.call("is_executable")):
			continue
		var dx := absf(enemy.global_position.x - global_position.x)
		var dy := absf(enemy.global_position.y - global_position.y)
		if dx <= best_dx and dy <= 1.4:
			best_dx = dx
			best = enemy
	return best


func reset_for_room_restart() -> void:
	if time_scale:
		time_scale.reset_immediately()
	global_position = _spawn_position
	velocity = Vector3.ZERO
	if health:
		health.reset()
	refill_flasks()
	if musket_cap:
		musket_cap.restore_room_charge()
	invuln_timer = 0.25
	parry_cooldown_timer = 0.0
	is_parry_active = false
	is_partial_block_active = false
	is_parry_vulnerable = false
	is_dash_invulnerable = false
	is_dash_recovering = false
	if movement:
		movement.dash_cooldown_timer = 0.0
		movement.air_dash_used = false
		movement.set_facing(1)
	if model_pivot:
		model_pivot.reset_physics_interpolation()
	if state_machine:
		state_machine.transition_to(&"Idle")


func can_parry() -> bool:
	return parry_cooldown_timer <= 0.0


func start_parry_whiff_cooldown() -> void:
	parry_cooldown_timer = parry_whiff_cooldown


func reset_parry_cooldown() -> void:
	parry_cooldown_timer = 0.0


func record_combo_hit(step: int) -> void:
	last_combo_step = step
	combo_memory_timer = COMBO_MEMORY_WINDOW


func get_next_combo_step() -> int:
	if combo_memory_timer > 0.0 and last_combo_step > 0 and last_combo_step < 3:
		return last_combo_step + 1
	return 1


func request_camera_trauma(amount: float) -> void:
	camera_trauma_requested.emit(amount)


func get_state_name() -> String:
	var s := String(state_machine.current_state_name) if state_machine else ""
	if is_parry_vulnerable:
		return "Parry (WHIFF)"
	if is_dash_recovering:
		return "Dash (SKID)"
	return s


func get_weapon_mode_name() -> String:
	return weapons.get_mode_name() if weapons else ""


func get_musket_pips_display() -> String:
	return musket_cap.get_pips_display() if musket_cap else "[SESSİZLİK 0%]"
