class_name EncounterZone
extends Node3D
## Locks room gates, wakes nested Wave 1/Wave 2 enemies, tracks clears, and updates camera bounds.

signal zone_entered(zone: EncounterZone)
signal wave_started(zone: EncounterZone, wave_num: int)
signal zone_cleared(zone: EncounterZone)

@export var zone_title: String = "ENCOUNTER"
@export var zone_subtitle: String = ""
@export var min_x: float = -6.3
@export var max_x: float = 6.3
@export var cam_min_x: float = -4.2
@export var cam_max_x: float = 4.2
@export var trigger_x: float = -5.5
@export var is_boss_zone: bool = false
@export var lock_left_gate_on_enter: bool = true
@export var lock_right_gate_on_enter: bool = true
@export var left_gate_path: NodePath
@export var right_gate_path: NodePath

var activated: bool = false
var cleared: bool = false

var _wave: int = 1
var _wave2_node: Node3D
var _wave1_enemies: Array[Node] = []
var _wave2_enemies: Array[Node] = []
var _enemies: Array[Node] = []
var _left_gate: EnergyBarrierGate
var _right_gate: EnergyBarrierGate


func _ready() -> void:
	if not left_gate_path.is_empty():
		_left_gate = get_node_or_null(left_gate_path) as EnergyBarrierGate
	if not right_gate_path.is_empty():
		_right_gate = get_node_or_null(right_gate_path) as EnergyBarrierGate
	_wave2_node = get_node_or_null("Wave2") as Node3D
	_collect_waves()
	for enemy in _enemies:
		if enemy.has_method("set_arena_bounds"):
			enemy.call("set_arena_bounds", min_x, max_x)
		if enemy.has_method("set_combat_active"):
			enemy.call("set_combat_active", false)
	_hide_wave2()


func _physics_process(_delta: float) -> void:
	if cleared:
		return
	if not activated:
		var player := CombatQuery.get_player(self)
		if player and player.global_position.x >= trigger_x:
			activate_zone()
	else:
		if _wave == 1 and _list_all_dead(_wave1_enemies):
			if not _wave2_enemies.is_empty():
				_spawn_wave2()
			else:
				_complete_zone()
		elif _wave == 2 and _list_all_dead(_wave2_enemies):
			_complete_zone()


func activate_zone() -> void:
	if activated or cleared:
		return
	activated = true
	_wave = 1
	if lock_left_gate_on_enter and _left_gate:
		_left_gate.lock(true)
	if lock_right_gate_on_enter and _right_gate:
		_right_gate.lock(true)
	for enemy in _wave1_enemies:
		if is_instance_valid(enemy) and enemy.has_method("set_combat_active"):
			enemy.call("set_combat_active", true)
	zone_entered.emit(self)


func reset_zone(force_reset_cleared: bool = false) -> void:
	if cleared and not force_reset_cleared:
		return
	activated = false
	cleared = false
	_wave = 1
	for enemy in _enemies:
		if not is_instance_valid(enemy):
			continue
		if enemy.has_method("set_combat_active"):
			enemy.call("set_combat_active", false)
		if enemy.has_method("reset_enemy"):
			enemy.call("reset_enemy")
		if enemy.has_method("set_arena_bounds"):
			enemy.call("set_arena_bounds", min_x, max_x)
	_hide_wave2()
	if force_reset_cleared:
		if _left_gate:
			_left_gate.reset_gate()
		if _right_gate:
			_right_gate.reset_gate()
	else:
		if _left_gate:
			_left_gate.unlock(false)
		if _right_gate:
			_right_gate.reset_gate()


func get_enemies() -> Array[Node]:
	return _enemies


func get_alive_count() -> int:
	var count := 0
	for enemy in _enemies:
		if is_instance_valid(enemy) and enemy.has_method("is_dead") and not bool(enemy.call("is_dead")):
			count += 1
	return count


func _spawn_wave2() -> void:
	_wave = 2
	if _wave2_node:
		_wave2_node.visible = true
	var pvfx := CombatQuery.get_player_vfx(self)
	for enemy in _wave2_enemies:
		if not is_instance_valid(enemy):
			continue
		var hb := enemy.get_node_or_null("HurtboxComponent") as Area3D
		if hb:
			hb.set_deferred("monitorable", true)
		if enemy.has_method("set_combat_active"):
			enemy.call("set_combat_active", true)
		if pvfx and enemy is Node3D:
			var ep := (enemy as Node3D).global_position
			pvfx.spawn_dust_puff(Vector3(ep.x, maxf(0.0, ep.y), 0.0), 0.0, 3)
			pvfx.spawn_bouncing_sparks(ep + Vector3(0.0, 1.0, 0.0), Vector3.UP, 6, PI * 0.7, 3.0, 7.0, [Color("FFFDF5"), Color("FF1E42")], false)
	CombatQuery.play_sfx(self, &"telegraph_crimson", -4.0, 0.02, 0.85)
	wave_started.emit(self, 2)


func _hide_wave2() -> void:
	if _wave2_node:
		_wave2_node.visible = false
	for enemy in _wave2_enemies:
		if not is_instance_valid(enemy):
			continue
		var hb := enemy.get_node_or_null("HurtboxComponent") as Area3D
		if hb:
			hb.set_deferred("monitorable", false)


func _complete_zone() -> void:
	cleared = true
	if _left_gate and _left_gate.is_locked():
		_left_gate.unlock(true)
	if _right_gate and _right_gate.is_locked():
		_right_gate.unlock(true)
	zone_cleared.emit(self)


func _list_all_dead(list: Array[Node]) -> bool:
	if list.is_empty():
		return true
	for enemy in list:
		if not is_instance_valid(enemy):
			continue
		if enemy.has_method("is_dead") and not bool(enemy.call("is_dead")):
			return false
	return true


func _collect_waves() -> void:
	_wave1_enemies.clear()
	_wave2_enemies.clear()
	_enemies.clear()
	for child in get_children():
		if _wave2_node != null and child == _wave2_node:
			_collect_into(child, _wave2_enemies)
		elif child.has_method("set_combat_active") and child.has_method("is_dead"):
			_wave1_enemies.append(child)
		else:
			_collect_into(child, _wave1_enemies)
	_enemies.append_array(_wave1_enemies)
	_enemies.append_array(_wave2_enemies)


func _collect_into(node: Node, out: Array[Node]) -> void:
	for child in node.get_children():
		if child.has_method("set_combat_active") and child.has_method("is_dead"):
			out.append(child)
		else:
			_collect_into(child, out)
