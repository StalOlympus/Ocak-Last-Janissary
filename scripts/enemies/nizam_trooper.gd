class_name NizamTrooper
extends Node3D

@export var move_speed: float = 2.6
@export var attack_range: float = 1.65
@export var aggro_range: float = 9.0
@export var amber_telegraph_time: float = 0.52
@export var crimson_telegraph_time: float = 0.68
@export var strike_time: float = 0.20
@export var stagger_time: float = 1.15
@export var broken_time: float = 2.8

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var attack_area: Area3D = $AttackArea
@onready var body_pivot: Node3D = $BodyPivot
@onready var arm_pivot: Node3D = $BodyPivot/ArmPivot
@onready var baton_mesh: MeshInstance3D = $BodyPivot/ArmPivot/BatonMesh
@onready var visor_mesh: MeshInstance3D = $BodyPivot/VisorMesh
@onready var strike_flash: MeshInstance3D = $BodyPivot/ArmPivot/StrikeArc
@onready var exec_ring: ExecutionMarkerComponent = $ExecRing
@onready var hp_bars: EnemyBarsComponent = $HPBar
@onready var corpse_slide: CorpseSlideComponent = $CorpseSlideComponent

enum TrooperState { IDLE_PATROL, TELEGRAPH_AMBER, STRIKE_AMBER, TELEGRAPH_CRIMSON, STRIKE_CRIMSON, STAGGERED, POSTURE_BROKEN, DEAD }

var _state: TrooperState = TrooperState.IDLE_PATROL
var _timer: float = 0.8
var _facing: int = -1
var _spawn_pos: Vector3 = Vector3.ZERO
var _hit_player_this_swing: bool = false
var _swing_index: int = 0
var _hit_flash_timer: float = 0.0
var _stagger_vel_x: float = 0.0
var _exec_push_dir: int = 1
var _was_executed: bool = false
var _pulse_time: float = 0.0
var _baton_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _strike_mat: StandardMaterial3D


func _ready() -> void:
	add_to_group(&"enemies")
	_spawn_pos = global_position
	if baton_mesh and baton_mesh.get_surface_override_material(0) == null:
		var bmat := StandardMaterial3D.new()
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		bmat.albedo_color = Color("F59E2D")
		baton_mesh.material_override = bmat
		_baton_mat = bmat
	if visor_mesh:
		var vmat := StandardMaterial3D.new()
		vmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		vmat.albedo_color = Color("B81D3A")
		visor_mesh.material_override = vmat
		_visor_mat = vmat
	if strike_flash:
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.albedo_color = Color("F59E2D")
		strike_flash.material_override = smat
		_strike_mat = smat
		strike_flash.visible = false
	if exec_ring:
		exec_ring.visible = false

	if attack_area:
		attack_area.collision_layer = 8
		attack_area.collision_mask = 32
		attack_area.monitoring = false
		attack_area.set_deferred("monitorable", false)

	if hp_bars:
		hp_bars.is_posture_broken_func = func() -> bool: return _state == TrooperState.POSTURE_BROKEN
	if health:
		health.damaged.connect(_on_damaged)
		health.posture_broken.connect(_on_posture_broken)
		health.died.connect(_on_died)

	_apply_facing(-1)


func _physics_process(delta: float) -> void:
	_pulse_time += delta
	if _hit_flash_timer > 0.0:
		_hit_flash_timer -= delta
		if _hit_flash_timer <= 0.0 and body_pivot:
			body_pivot.position.x = 0.0
			body_pivot.rotation.z = 0.0

	var player := CombatQuery.get_player(self)
	match _state:
		TrooperState.IDLE_PATROL:
			if arm_pivot:
				arm_pivot.rotation.z = lerpf(arm_pivot.rotation.z, 0.2, 8.0 * delta)
			_timer = maxf(0.0, _timer - delta)
			if player:
				var dx := player.global_position.x - global_position.x
				var abs_dx := absf(dx)
				if abs_dx > 0.25:
					_apply_facing(1 if dx > 0.0 else -1)
				if abs_dx <= attack_range and _timer <= 0.0:
					_start_next_telegraph()
				elif abs_dx > attack_range * 0.9 and abs_dx <= aggro_range:
					global_position.x = clampf(global_position.x + float(_facing) * move_speed * delta, -6.3, 6.3)

		TrooperState.TELEGRAPH_AMBER:
			if arm_pivot:
				arm_pivot.rotation.z = lerpf(arm_pivot.rotation.z, 1.35, 11.0 * delta)
			_timer -= delta
			if _timer <= 0.16 and attack_area:
				attack_area.set_deferred("monitorable", true)
			if _timer <= 0.0:
				_enter_strike(false)

		TrooperState.STRIKE_AMBER:
			if arm_pivot:
				arm_pivot.rotation.z = lerpf(arm_pivot.rotation.z, -1.15, 24.0 * delta)
			_check_attack_hit(false)
			_timer -= delta
			if _timer <= 0.0:
				_exit_strike()

		TrooperState.TELEGRAPH_CRIMSON:
			if arm_pivot:
				arm_pivot.rotation.z = lerpf(arm_pivot.rotation.z, 2.1, 10.0 * delta)
			if body_pivot:
				body_pivot.position.y = absf(sin(_pulse_time * 24.0)) * 0.04
			_timer -= delta
			if _timer <= 0.0:
				if body_pivot:
					body_pivot.position.y = 0.0
				_enter_strike(true)

		TrooperState.STRIKE_CRIMSON:
			if arm_pivot:
				arm_pivot.rotation.z = lerpf(arm_pivot.rotation.z, -1.35, 26.0 * delta)
			_check_attack_hit(true)
			_timer -= delta
			if _timer <= 0.0:
				_exit_strike()

		TrooperState.STAGGERED:
			if absf(_stagger_vel_x) > 0.05:
				global_position.x = clampf(global_position.x + _stagger_vel_x * delta, -6.3, 6.3)
				_stagger_vel_x = move_toward(_stagger_vel_x, 0.0, 15.0 * delta)
			if body_pivot:
				body_pivot.rotation.z = lerpf(body_pivot.rotation.z, -0.22 * float(_facing), 10.0 * delta)
			_timer -= delta
			if _timer <= 0.0:
				_stagger_vel_x = 0.0
				if body_pivot:
					body_pivot.rotation.z = 0.0
				_state = TrooperState.IDLE_PATROL
				_timer = 0.7

		TrooperState.POSTURE_BROKEN:
			if body_pivot:
				body_pivot.rotation.z = lerpf(body_pivot.rotation.z, -0.34 * float(_facing), 12.0 * delta)
				body_pivot.position.y = -0.18
			_timer -= delta
			if _timer <= 0.0:
				if body_pivot:
					body_pivot.rotation.z = 0.0
					body_pivot.position.y = 0.0
				if exec_ring:
					exec_ring.visible = false
				_state = TrooperState.IDLE_PATROL
				_timer = 0.65
				if hp_bars:
					hp_bars.refresh()

		TrooperState.DEAD:
			if corpse_slide and corpse_slide.active and body_pivot:
				body_pivot.rotation.z = lerpf(body_pivot.rotation.z, -1.48 * float(_exec_push_dir), 16.0 * delta)
				body_pivot.position.y = lerpf(body_pivot.position.y, 0.24, 16.0 * delta)


func is_current_attack_parryable() -> bool:
	return _state == TrooperState.TELEGRAPH_AMBER or _state == TrooperState.STRIKE_AMBER


func is_executable() -> bool:
	return _state == TrooperState.POSTURE_BROKEN and health != null and not health.is_dead


func on_parried_by(player: Node3D = null, p_facing: int = 1) -> void:
	if _state == TrooperState.DEAD:
		return
	_disable_attack_boxes()
	_set_baton_unshaded(false)
	if strike_flash:
		strike_flash.visible = false
	if health:
		health.current_posture += 25
		if health.current_posture >= health.max_posture:
			health.current_posture = 0
			_on_posture_broken()
			return
	var push_dir := (1 if global_position.x >= player.global_position.x else -1) if player != null else (1 if p_facing >= 0 else -1)
	_stagger_vel_x = float(push_dir) * 3.6
	_state = TrooperState.STAGGERED
	_timer = stagger_time
	if hp_bars:
		hp_bars.refresh()


func on_parried() -> void:
	on_parried_by(null, 1)


func on_execution_pierced(p_facing: int) -> void:
	if health == null or health.is_dead:
		return
	_disable_attack_boxes()
	if exec_ring:
		exec_ring.visible = false
	_set_signal_colors(true)
	if body_pivot:
		body_pivot.position.x = float(p_facing) * 0.12
		body_pivot.rotation.z = -0.18 * float(p_facing)


func on_execution_tremble(phase_t: float) -> void:
	if _state == TrooperState.DEAD:
		return
	if body_pivot:
		body_pivot.position.x = sin(phase_t * 95.0) * 0.045
	if _visor_mat:
		_visor_mat.albedo_color = Color("FFFDF5") if int(phase_t * 24.0) % 2 == 0 else Color("FF2A4B")


func on_executed(_mode: StringName, p_facing: int) -> void:
	if health == null or health.is_dead:
		return
	_was_executed = true
	_exec_push_dir = 1 if p_facing >= 0 else -1
	health.apply_damage(999, 0, Vector3(float(p_facing), 0.0, 0.0))


func reset_enemy() -> void:
	if corpse_slide:
		corpse_slide.stop()
	_was_executed = false
	global_position = _spawn_pos
	_swing_index = 0
	_stagger_vel_x = 0.0
	_hit_player_this_swing = false
	_disable_attack_boxes()
	if strike_flash:
		strike_flash.visible = false
	if exec_ring:
		exec_ring.visible = false
	if health:
		health.reset()
	if hurtbox:
		hurtbox.set_deferred("monitorable", true)
	if body_pivot:
		body_pivot.visible = true
		body_pivot.position = Vector3.ZERO
		body_pivot.rotation = Vector3.ZERO
	if hp_bars:
		hp_bars.visible = true
	_set_signal_colors(false)
	_set_baton_unshaded(false)
	_state = TrooperState.IDLE_PATROL
	_timer = 0.8
	_apply_facing(-1)


func _start_next_telegraph() -> void:
	var use_crimson := (_swing_index % 2 == 1)
	_swing_index += 1
	_hit_player_this_swing = false
	_set_baton_unshaded(true)
	if use_crimson:
		_state = TrooperState.TELEGRAPH_CRIMSON
		_timer = crimson_telegraph_time
		_set_signal_colors(true)
		if attack_area:
			attack_area.set_deferred("monitorable", false)
		CombatQuery.play_sfx(self, &"telegraph_crimson", -5.0, 0.03)
	else:
		_state = TrooperState.TELEGRAPH_AMBER
		_timer = amber_telegraph_time
		_set_signal_colors(false)
		if attack_area:
			attack_area.set_deferred("monitorable", false)
		CombatQuery.play_sfx(self, &"telegraph_amber", -4.0, 0.04)


func _enter_strike(crimson: bool) -> void:
	_state = TrooperState.STRIKE_CRIMSON if crimson else TrooperState.STRIKE_AMBER
	_set_baton_unshaded(true)
	_timer = strike_time
	_hit_player_this_swing = false
	if attack_area:
		attack_area.set_deferred("monitoring", true)
		attack_area.set_deferred("monitorable", not crimson)
	if strike_flash:
		strike_flash.visible = true
	CombatQuery.play_sfx(self, &"slash_heavy" if crimson else &"slash_light", -5.0)


func _exit_strike() -> void:
	_disable_attack_boxes()
	if strike_flash:
		strike_flash.visible = false
	_set_signal_colors(false)
	_set_baton_unshaded(false)
	_state = TrooperState.IDLE_PATROL
	_timer = 0.95


func _check_attack_hit(crimson: bool) -> void:
	if _hit_player_this_swing or attack_area == null or not attack_area.monitoring:
		return
	for area in attack_area.get_overlapping_areas():
		var owner_node := area.get_parent()
		if owner_node and owner_node.has_method("apply_enemy_hit"):
			if bool(owner_node.call("apply_enemy_hit", 1, crimson, Vector3(float(_facing), 0.0, 0.0))):
				_hit_player_this_swing = true
				return


func _disable_attack_boxes() -> void:
	if attack_area:
		attack_area.set_deferred("monitoring", false)
		attack_area.set_deferred("monitorable", false)


func _set_baton_unshaded(enabled: bool) -> void:
	if _baton_mat:
		_baton_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if enabled else BaseMaterial3D.SHADING_MODE_PER_PIXEL


func _set_signal_colors(crimson: bool) -> void:
	var col := Color("FF2A4B") if crimson else Color("F59E2D")
	if _baton_mat:
		_baton_mat.albedo_color = col
	if _strike_mat:
		_strike_mat.albedo_color = col
	if _visor_mat:
		_visor_mat.albedo_color = Color("FF2A4B") if crimson else Color("D4A24C")


func _apply_facing(dir: int) -> void:
	_facing = 1 if dir >= 0 else -1
	if body_pivot:
		body_pivot.scale.x = float(_facing)
	if attack_area:
		attack_area.position.x = 0.85 * float(_facing)


func _on_damaged(_amount: int, _posture_dmg: int, from_dir: Vector3) -> void:
	if _state == TrooperState.DEAD:
		return
	if absf(from_dir.x) > 0.01:
		_exec_push_dir = 1 if from_dir.x >= 0.0 else -1
	_hit_flash_timer = 0.10
	if body_pivot and _state != TrooperState.POSTURE_BROKEN:
		body_pivot.position.x = signf(from_dir.x) * 0.14
		body_pivot.rotation.z = -signf(from_dir.x) * 0.12
	if hp_bars:
		hp_bars.refresh()


func _on_posture_broken() -> void:
	if _state == TrooperState.DEAD:
		return
	_disable_attack_boxes()
	_set_baton_unshaded(false)
	if strike_flash:
		strike_flash.visible = false
	_state = TrooperState.POSTURE_BROKEN
	_timer = broken_time
	if exec_ring:
		exec_ring.visible = true
	if hp_bars:
		hp_bars.refresh()
	CombatQuery.play_sfx(self, &"posture_break", -2.0, 0.03)


func _on_died() -> void:
	_state = TrooperState.DEAD
	_disable_attack_boxes()
	if hurtbox:
		hurtbox.set_deferred("monitorable", false)
	if strike_flash:
		strike_flash.visible = false
	if exec_ring:
		exec_ring.visible = false
	if hp_bars:
		hp_bars.visible = false
	if _visor_mat:
		_visor_mat.albedo_color = Color(0.28, 0.05, 0.08, 1.0)
	if corpse_slide:
		corpse_slide.launch(float(_exec_push_dir) * (11.2 if _was_executed else 4.2))
	if body_pivot:
		body_pivot.visible = true
