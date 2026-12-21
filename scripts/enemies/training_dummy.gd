class_name TrainingDummy
extends Node3D

@export var swing_interval: float = 3.2
@export var telegraph_duration: float = 0.55
@export var strike_duration: float = 0.22
@export var stagger_duration: float = 1.4
@export var respawn_delay: float = 2.2

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var attack_area: Area3D = $AttackArea
@onready var body_pivot: Node3D = $BodyPivot
@onready var arm_pivot: Node3D = $BodyPivot/ArmPivot
@onready var hp_bars: EnemyBarsComponent = $HPBar
@onready var strike_flash: MeshInstance3D = $BodyPivot/ArmPivot/StrikeArc

enum DummyState { IDLE, TELEGRAPH, STRIKE, STAGGERED, DEAD }

var _state: DummyState = DummyState.IDLE
var _timer: float = 1.5
var _hit_flash_timer: float = 0.0


func _ready() -> void:
	if attack_area:
		attack_area.collision_layer = 8
		attack_area.collision_mask = 0
		attack_area.monitoring = false
		attack_area.set_deferred("monitorable", false)
	if strike_flash:
		strike_flash.visible = false
	if health:
		health.damaged.connect(_on_damaged)
		health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	if _hit_flash_timer > 0.0:
		_hit_flash_timer -= delta
		if _hit_flash_timer <= 0.0 and body_pivot:
			body_pivot.position.x = 0.0
			body_pivot.rotation.z = 0.0

	match _state:
		DummyState.IDLE:
			if arm_pivot:
				arm_pivot.rotation.z = lerpf(arm_pivot.rotation.z, 0.2, 8.0 * delta)
			_timer -= delta
			if _timer <= 0.0:
				_enter_telegraph()
		DummyState.TELEGRAPH:
			if arm_pivot:
				arm_pivot.rotation.z = lerpf(arm_pivot.rotation.z, -1.25, 10.0 * delta)
			_timer -= delta
			if _timer <= 0.16 and attack_area:
				attack_area.set_deferred("monitorable", true)
			if _timer <= 0.0:
				_enter_strike()
		DummyState.STRIKE:
			if arm_pivot:
				arm_pivot.rotation.z = lerpf(arm_pivot.rotation.z, 1.15, 24.0 * delta)
			_timer -= delta
			if _timer <= 0.0:
				_exit_strike()
		DummyState.STAGGERED:
			if body_pivot:
				body_pivot.rotation.z = lerpf(body_pivot.rotation.z, -0.22, 10.0 * delta)
			if arm_pivot:
				arm_pivot.rotation.z = lerpf(arm_pivot.rotation.z, -0.45, 8.0 * delta)
			_timer -= delta
			if _timer <= 0.0:
				if body_pivot:
					body_pivot.rotation.z = 0.0
				_state = DummyState.IDLE
				_timer = swing_interval
		DummyState.DEAD:
			_timer -= delta
			if _timer <= 0.0:
				_respawn()


func on_parried() -> void:
	if _state == DummyState.DEAD:
		return
	if attack_area:
		attack_area.set_deferred("monitorable", false)
	if strike_flash:
		strike_flash.visible = false
	_state = DummyState.STAGGERED
	_timer = stagger_duration


func _enter_telegraph() -> void:
	_state = DummyState.TELEGRAPH
	_timer = telegraph_duration
	if attack_area:
		attack_area.set_deferred("monitorable", false)


func _enter_strike() -> void:
	_state = DummyState.STRIKE
	_timer = strike_duration
	if attack_area:
		attack_area.set_deferred("monitorable", true)
	if strike_flash:
		strike_flash.visible = true


func _exit_strike() -> void:
	if attack_area:
		attack_area.set_deferred("monitorable", false)
	if strike_flash:
		strike_flash.visible = false
	_state = DummyState.IDLE
	_timer = swing_interval


func _on_damaged(_amount: int, _posture_dmg: int, from_dir: Vector3) -> void:
	_hit_flash_timer = 0.11
	if body_pivot:
		body_pivot.position.x = signf(from_dir.x) * 0.14
		body_pivot.rotation.z = -signf(from_dir.x) * 0.12


func _on_died() -> void:
	_state = DummyState.DEAD
	_timer = respawn_delay
	if attack_area:
		attack_area.set_deferred("monitorable", false)
	if hurtbox:
		hurtbox.set_deferred("monitorable", false)
	if strike_flash:
		strike_flash.visible = false
	if body_pivot:
		body_pivot.visible = false
	if hp_bars:
		hp_bars.visible = false


func _respawn() -> void:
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
	_state = DummyState.IDLE
	_timer = swing_interval
