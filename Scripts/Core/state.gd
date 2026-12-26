@abstract
class_name State
extends Node
## One mode of a [StateMachine]. Override only what the state needs.

var machine: StateMachine


@warning_ignore("unused_parameter")
func enter(payload: Variant) -> void:
	pass


func exit() -> void:
	pass


@warning_ignore("unused_parameter")
func handle_input(event: InputEvent) -> void:
	pass


@warning_ignore("unused_parameter")
func update(delta: float) -> void:
	pass
