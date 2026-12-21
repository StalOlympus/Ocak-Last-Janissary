class_name NizamDrone
extends Node3D

@export var aim_duration: float = 0.85
@export var fire_cooldown: float = 2.1
@export var aggro_range: float = 11.5

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var body_pivot: Node3D = $BodyPivot
@onready var laser_sight: MeshInstance3D = $LaserSight
@onready var hp_bars: EnemyBarsComponent = $HPBar

enum DroneState { HOVER, AIMING, COOLDOWN, DEAD }

var _state: DroneState = DroneState.HOVER
var _timer: float = 1.2
var _spawn_pos: Vector3 = Vector3.ZERO
var _hover_t: float = 0.0
var _aim_dir: Vector3 = Vector3.LEFT
var combat_active: bool = true


func _ready() -> void:
	add_to_group(&"enemies")
	_spawn_pos = global_position
	if laser_sight:
		laser_sight.visible = false
	if health:
		health.damaged.connect(_on_damaged)
		health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	_hover_t += delta
	if _state != DroneState.DEAD:
		global_position.y = _spawn_pos.y + sin(_hover_t * 2.5) * 0.14
	if not combat_active:
		return

	var player := CombatQuery.get_player(self)
	match _state:
		DroneState.HOVER:
			_timer -= delta
			if _timer <= 0.0 and player and absf(player.global_position.x - global_position.x) <= aggro_range:
				_state = DroneState.AIMING
				_timer = aim_duration
				if laser_sight:
					laser_sight.visible = true

		DroneState.AIMING:
			if player:
				var target := player.global_position + Vector3(0.0, 0.95, 0.0)
				var delta_v := target - global_position
				delta_v.z = 0.0
				var dist := maxf(0.5, delta_v.length())
				_aim_dir = delta_v / dist
				if laser_sight:
					laser_sight.position = _aim_dir * (dist * 0.5)
					laser_sight.rotation.z = atan2(_aim_dir.y, _aim_dir.x)
					laser_sight.scale.x = dist
			_timer -= delta
			if _timer <= 0.0:
				_fire_plasma()
				_state = DroneState.COOLDOWN
				_timer = fire_cooldown
				if laser_sight:
					laser_sight.visible = false

		DroneState.COOLDOWN:
			_timer -= delta
			if _timer <= 0.0:
				_state = DroneState.HOVER
				_timer = 0.45

		DroneState.DEAD:
			pass


func is_executable() -> bool:
	return false


func is_dead() -> bool:
	return _state == DroneState.DEAD


func set_arena_bounds(_p_min_x: float, _p_max_x: float) -> void:
	pass


func set_combat_active(active: bool) -> void:
	combat_active = active
	if not active:
		if laser_sight:
			laser_sight.visible = false
		if hp_bars:
			hp_bars.visible = false
	else:
		if hp_bars:
			hp_bars.visible = not is_dead()


func reset_enemy() -> void:
	global_position = _spawn_pos
	_state = DroneState.HOVER
	_timer = 1.2
	if laser_sight:
		laser_sight.visible = false
	if health:
		health.reset()
	if hurtbox:
		hurtbox.set_deferred("monitorable", true)
	if body_pivot:
		body_pivot.visible = true
	if hp_bars:
		hp_bars.visible = combat_active


func _fire_plasma() -> void:
	var proj := PlasmaProjectile.new()
	var host := get_parent() if get_parent() else get_tree().current_scene
	host.add_child(proj)
	proj.setup(global_position + _aim_dir * 0.45, _aim_dir, self, 9.2)
	CombatQuery.play_sfx(self, &"projectile_fire", -4.0, 0.05)


func _on_damaged(_amount: int, _posture_dmg: int, from_dir: Vector3) -> void:
	if body_pivot:
		body_pivot.position.x = signf(from_dir.x) * 0.12
		var tween := body_pivot.create_tween()
		tween.tween_property(body_pivot, "position:x", 0.0, 0.12)


func _on_died() -> void:
	_state = DroneState.DEAD
	if laser_sight:
		laser_sight.visible = false
	if hurtbox:
		hurtbox.set_deferred("monitorable", false)
	if body_pivot:
		body_pivot.visible = false
	if hp_bars:
		hp_bars.visible = false
	var host := get_parent() as Node3D
	if host == null:
		host = get_tree().current_scene as Node3D
	if host:
		var wreck := WreckageShatterBurst.new()
		host.add_child(wreck)
		wreck.setup(global_position, 1, 6, Color("18D6D0"))
	var pvfx := CombatQuery.get_player_vfx(self)
	if pvfx:
		pvfx.spawn_bouncing_sparks(global_position, Vector3.UP, 10, PI, 4.0, 9.0, [Color("FFFDF5"), Color("18D6D0"), Color("FFB224")], false)
	CombatQuery.play_sfx(self, &"scifi_energy_impact", -5.0, 0.06, 0.9)
