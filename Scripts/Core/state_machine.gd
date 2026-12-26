class_name StateMachine
extends Node
## Runs exactly one [State] at a time and forwards input and frames to it.
##
## States are children of the machine. They never talk to each other: a state asks its machine to
## [method go] somewhere, optionally with a payload, and the machine does the switching.

var current: State

var _is_switching: bool = false


func add(state_name: StringName, state: State) -> void:
	state.name = state_name
	state.machine = self
	add_child(state)


func go(state_name: StringName, payload: Variant = null) -> void:
	# A state may ask for the next one from inside its own enter(). Finish entering first.
	if _is_switching:
		go.call_deferred(state_name, payload)
		return
	var next: State = get_node(NodePath(state_name))
	_is_switching = true
	if current != null:
		current.exit()
	current = next
	next.enter(payload)
	_is_switching = false


func is_in(state_name: StringName) -> bool:
	return current != null and current.name == state_name


func _process(delta: float) -> void:
	if current != null:
		current.update(delta)


func _unhandled_input(event: InputEvent) -> void:
	if current != null:
		current.handle_input(event)
