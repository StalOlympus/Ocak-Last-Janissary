class_name StateMachine
extends Node

signal state_changed(previous_state: StringName, new_state: StringName)

@export var initial_state: NodePath

var current_state: State
var current_state_name: StringName = &""
var _states: Dictionary = {}


func _ready() -> void:
	var owner_actor: Node = get_parent()
	for child in get_children():
		if child is State:
			var s: State = child
			s.state_machine = self
			s.actor = owner_actor
			_states[StringName(s.name)] = s

	call_deferred("_start_initial_state")


func _start_initial_state() -> void:
	if not initial_state.is_empty():
		var start_node := get_node_or_null(initial_state) as State
		if start_node:
			_enter_state(start_node, {})
			return

	for key in _states.keys():
		_enter_state(_states[key], {})
		break


func _physics_process(delta: float) -> void:
	if current_state:
		current_state.physics_update(delta)


func _process(delta: float) -> void:
	if current_state:
		current_state.update(delta)


func _unhandled_input(event: InputEvent) -> void:
	if current_state:
		current_state.handle_input(event)


func transition_to(target_state_name: StringName, msg: Dictionary = {}) -> void:
	var next_state := _states.get(target_state_name, null) as State
	if next_state == null:
		push_warning("StateMachine: missing state '%s'" % target_state_name)
		return
	var prev_name := current_state_name
	if current_state:
		current_state.exit()
	_enter_state(next_state, msg)
	state_changed.emit(prev_name, current_state_name)


func _enter_state(next_state: State, msg: Dictionary) -> void:
	current_state = next_state
	current_state_name = StringName(next_state.name)
	current_state.enter(msg)
