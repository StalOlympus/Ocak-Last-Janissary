class_name HealthComponent
extends Node

signal damaged(amount: int, posture_dmg: int, from_dir: Vector3)
signal posture_broken
signal died
signal health_changed(hp: int, max_hp: int)

@export var max_hp: int = 100
@export var max_posture: int = 60

var current_hp: int = 100
var current_posture: int = 0
var is_dead: bool = false


func _ready() -> void:
	reset()


func reset() -> void:
	current_hp = max_hp
	current_posture = 0
	is_dead = false
	health_changed.emit(current_hp, max_hp)


func apply_damage(amount: int, posture_dmg: int = 0, from_dir: Vector3 = Vector3.RIGHT) -> bool:
	if is_dead or amount <= 0:
		return false

	current_hp = maxi(0, current_hp - amount)
	health_changed.emit(current_hp, max_hp)
	damaged.emit(amount, posture_dmg, from_dir)

	if posture_dmg > 0 and max_posture > 0 and current_hp > 0:
		current_posture += posture_dmg
		if current_posture >= max_posture:
			current_posture = 0
			posture_broken.emit()

	if current_hp <= 0:
		is_dead = true
		died.emit()

	return true
